# Tasks: R03-G12-02 — Neon Mosaic Route: deterministic solver, proof and replay

**Input**: [spec.md](spec.md), [plan.md](plan.md), [research.md](research.md), [data-model.md](data-model.md),
[contracts/neon-mosaic-route-solver.md](contracts/neon-mosaic-route-solver.md),
[contracts/puzzle-shortest-path.md](contracts/puzzle-shortest-path.md), [quickstart.md](quickstart.md)

- **Evidence:** `python3 scripts/migration_ledger.py run-check --gate R03-G12-02 --name <check> -- <command>`, with
  relative paths only and a new name for every run.
- **Commits:** commit after each task, with explicit paths and no trailers. Push in batches after
  `python3 scripts/prepush_scan.py` passes; the API baseline goes with the source.
- **Order:** write the tests before the code they prove.
- **Ownership** (plan §Parallel work and ownership; one writer per file, drafts in scratchpad copies, no builds, no
  commits):
  - Agent A: the new `PuzzleShortestPath.swift` and `PuzzleShortestPathTests.swift`.
  - Agent B: the additive `NeonMosaicRoutePuzzle.swift` edit and `NeonMosaicRouteSolver.swift`.
  - Agent C: `NeonMosaicRouteReplay.swift` and `NeonMosaicRouteReplayTests.swift`.
  - Agent D: `NeonMosaicRouteSolverTests.swift`, which also holds the one shared brute force (all arrangements, all
    reachable arrangements, all shortest swap lists), the small-level fixtures and the counterexample levels that the
    replay tests use (no second copy in `NeonMosaicRouteReplayTests.swift`).
  - Model agent (scratchpad only): the small `sx-*` levels with their predicted values (T-002).
  - The lead owns the API baseline, the memory measurement, the READMEs and the documents, plus installation, every
    run, every pin, every tick and every commit.
- **Fixtures:** the R03-G12-01 fixtures (`MosaicFixtures` in `NeonMosaicRouteTestFixtures.swift`: `fxSmall()`,
  `cxParity()`, `cxFork()`, `cxRevisit()` and the six `nm-*` levels; internal and read-only), the four spec levels
  `r03-g12-cx-two-orders`, `-cx-hamming`, `-cx-route-forks`, `-cx-pinned-dead` (spec §Counterexamples), and at least
  20 small levels `sx-01 …` (each at most 4,096 arrangements, transcribed into Swift by agent D from the model's
  `g1202/model/solver_fixtures.json`).
  - There is no random source: every level is a fixed literal; the shared step's graph sweep uses a fixed integer
    generator with a literal seed.
  - Expected values come from the independent model (spec §Model predictions); values the model does not give (the
    replay digest) are pinned by the RECORD rule: printed, then pinned by the lead after two agreeing host runs.
  - No placeholder levels, and no generation runs. `nm-tall` (900,900 arrangements) runs only in the solver's verdict
    test (unsolvable after 14,629 nodes) and in the opt-in memory measurement.

## Phase 1: Setup

- [X] T-R03G1202-001 Baseline (lead): record from `git log` that `Packages/VisualCore` last changed at 629c659bf
  (R03-G11-03's `CurriculumIdeas`) and `Packages/ExperiencesRound03/NeonMosaicRoute` at 289a3186d (R03-G12-01), and
  which attestations ran on those trees (R03-G11-03's `baseline-host`; R03-G12-01's host and simulator runs). This
  feature adds a VisualCoreSimulation file, so `baseline-host` is rerun (T-014); no other rerun on an unchanged tree. — Verified 2026-12-25: git log shows Packages/VisualCore last changed at 629c659bf and NeonMosaicRoute at 289a3186d; R03-G11-03 baseline-host and R03-G12-01 host/simulator runs cover those trees; baseline-host reruns at T-014
- [X] T-R03G1202-002 [P] Model (scratchpad only): extend the independent model of 2026-12-25 with at least 20 small
  levels `sx-01 …` (each valid under R03-G12-01, at most 4,096 arrangements) covering solved, trivial (including one
  whose target allows no swap), stranded and unsolvable, equal hues, walls, several shortest orders and a root
  refutation; write `g1202/model/solver_fixtures.json` with each level's fields and its predicted verdict, swaps,
  solution count, reachable count, search work, certificate entries, states and contrast. — Verified 2026-12-25: model solver_fixtures.json with 24 levels sx-01 … sx-24 (every category, asserts in sx_build.py); the Swift solver reproduces every prediction in host-core-r5 (smallLevelsMatchTheModelNotes passed)

## Phase 2: Foundational — the shared step and the board rule (block every story)

- [X] T-R03G1202-003 [P] Write the tests first (agent A) in the new
  `Packages/VisualCore/Tests/VisualCoreSimulationTests/PuzzleShortestPathTests.swift` (SC-R03G1202-009): a test
  `PuzzleRules` over explicit small directed graphs (node states, edge-index moves, some moves refused by `apply`);
  on 200 graphs from a fixed linear congruential generator (literal seed, 1 … 30 nodes, 0 … 4 moves each, random goal
  sets) `PuzzleShortestPath.search` equals a hand-written breadth-first search (found moves, target and explored;
  exhausted and its explored; unfinished at budgets 1 … 8); a start goal gives `found([], start, 1)`; an isolated
  start gives `exhausted(1)`; budget 1 on a non-goal start with moves gives `unfinished(1)`; budget 0 throws
  `.budget(0)` with reason code `vc.shortest.budget`; the found list is the first in move order among all shortest
  lists (checked by enumerating every list up to the shortest length on the small graphs). — Verified 2026-12-25: PuzzleShortestPathTests (8 tests: 200 LCG graphs vs a layer-by-layer reference at budget 1,000 and 1 … 8, first-in-move-order enumeration, fixed and edge cases, budget refusals) pass in host-shortest exit 0
- [X] T-R03G1202-004 Write `Packages/VisualCore/Sources/VisualCoreSimulation/PuzzleShortestPath.swift` (agent A) per
  contracts/puzzle-shortest-path.md and research S1: `ShortestPathError` (`ReasonCodedError`), `ShortestPathOutcome`,
  `PuzzleShortestPath.search(_:from:budget:isGoal:)`, non-escaping closure, `///` docs (range, cost, determinism), no
  rule of its own. Lead: `python3 scripts/check_public_api.py --update`, the VisualCore README's VisualCoreSimulation
  list extended. Evidence: `--name host-shortest -- swift test --package-path Packages/VisualCore --filter
  PuzzleShortestPath`; `--name api -- python3 scripts/check_public_api.py`. — Verified 2026-12-25: PuzzleShortestPath.swift installed; host-shortest exit 0; API baseline +4 lines; api exit 0; VisualCore README extended
- [X] T-R03G1202-005 Add `isBoard(_:)` to
  `Packages/ExperiencesRound03/NeonMosaicRoute/Core/NeonMosaicRoutePuzzle.swift` (agent B), additively in an
  extension, per the contract and spec clarification 10: one hue per open square, every pinned square at its level
  hue, and the movable hues (in `variables` order) all in `domain(level)` and giving back the same arrangement
  through `NeonMosaicRouteWave.arrangement(level, values:)`. The puzzle body, the wave and every R03-G12-01 pin stay
  unchanged (FR-R03G1202-007). — Verified 2026-12-25: isBoard (and internal boardValues) appended to NeonMosaicRoutePuzzle.swift, diff additive; the board-rule tests pass; host-core-r5 exit 0 with every R03-G12-01 pin (59 kernel tests)

## Phase 3: User Stories 1 and 2 — minimal witness, pruning and budget (P1) 🎯

**Goal**: every solvable level has a minimal, checkable witness; the search prunes soundly and fails closed.
**Independent test**: `NeonMosaicRouteSolverTests` against the brute force and the model's predictions.

- [X] T-R03G1202-006 [P] [US1] [US2] Write the tests first (agent D) in
  `Packages/ExperiencesRound03/NeonMosaicRoute/CoreTests/NeonMosaicRouteSolverTests.swift`, with one internal
  `MosaicSolverFixtures` (the `sx-*` and counterexample levels; brute force `allArrangements(_:)` by its own
  multiset-permutation loop judged with `physicalJudge == .solved` only, `reachable(_:from:)` by its own breadth-first
  loop over `NeonMosaicRouteWave.swaps`/`swapped`, and `shortestLists(_:from:)` enumerating every shortest swap list
  on levels with at most 720 reachable arrangements) that the replay tests reuse:
  - `isBoard` accepts every start and every brute-force arrangement, and refuses a moved pinned tile, a hue outside the
    movable multiset, a wrong length and a wall given a hue;
  - on every R03-G12-01 fixture and every `sx-*` and counterexample level, the result kind, target, swap count,
    solution count and reachable count equal the brute force (FR-001 … 003, SC-001); the §Model predictions table
    (verdict, swaps, solutions, search work, certificate entries, states) holds for all 10 fixed levels, `nm-tall`
    included;
  - every witness is the first in move order among `shortestLists` (SC-007), and its swaps are accepted one by one by
    `NeonMosaicRoutePuzzle.apply` from the start and end at the target (FR-004);
  - acceptance scenarios: `r03-g12-fx-small` gives r2c0–r2c1, r2c1–r2c2, r1c2–r2c2, r0c2–r1c2 with count 1 and work
    313 + 93; `nm-triad` gives r1c0–r1c1, r1c1–r1c2, r1c0–r1c1 with count 2, not unique; `nm-snake` gives `stranded`
    with count 1 and reachable 16;
  - counterexamples (SC-008): `cx-two-orders` count 1 (not 4), witness r0c0–r1c0, r0c1–r0c2, work 19 + 5, 10 entries;
    `cx-hamming` 3 swaps to 8 10 0 / 6 4 2 (not the 5-swap 8 6 4 / 10 0 2), work 165 + 13, 124 entries;
    `cx-route-forks` `unsolvable`, work 22, 15 entries, although only 3 of 12 arrangements are reachable;
    `cx-pinned-dead` `unsolvable` after 1 node with 1 entry;
  - pruning equals plain enumeration (`checkAtFullDepth: true`) on every small level (SC-002);
  - budget cases (SC-003): fx-small gives `undecided` for budgets 1, 2, 100, 312 (first search unfinished) and 313,
    350, 405 (second search unfinished; work equals the budget), and its result at 406 and at the default; budgets 0
    and 100,000,001 are refused;
  - at least 4 refusals carry `r3-g12.solver` (FR-011): budget 0, budget 100,000,001, a start of the wrong length and
    a start that moves a pinned tile (budget checked first when both are wrong);
  - `contradictsFlag` is true for a solved witness of a level that is flagged `certifiedImpossible` although a
    reachable arrangement solves (an `sx-*` level), and false otherwise;
  - an opt-in memory test (`VC_MEASURE_MEMORY=1`, skipped otherwise) runs `PuzzleShortestPath.search` over the packed
    puzzle of `nm-tall` with a goal that never holds and prints the explored count (900,900) and the peak resident size. — Verified 2026-12-25: NeonMosaicRouteSolverTests (25 tests, MosaicSolverFixtures with 24 sx levels, 4 counterexamples and the brute force) pass; host-core-r5 exit 0
- [X] T-R03G1202-007 [US1] [US2] Write
  `Packages/ExperiencesRound03/NeonMosaicRoute/Core/NeonMosaicRouteSolver.swift` (agent B) per
  contracts/neon-mosaic-route-solver.md and research S2 … S5, S8:
  - `ProductSearch.run` over `variables(level)` with domain size `domain(level).count`, `violated` =
    `firstViolation(level, prefix:)` at every depth (nil below full depth with `checkAtFullDepth`), keep limit 65,536;
  - internal `PackedMosaicPuzzle` (`PuzzleRules`, state three `UInt64` words, 4 bits per open square; moves and apply
    delegated to `NeonMosaicRouteWave.swaps`/`swapped` on the decoded arrangement; `rulesID`
    "neon-mosaic-route-packed") and `PuzzleShortestPath.search` with `budget − searchWork` and the physical goal;
  - the result order of the contract; default budget 4,000,000, maximum 100,000,000; the target re-judged by the full
    `firstViolation` and `physicalJudge`; a disagreement reports `undecided`; a non-budget refusal of the search maps
    to `.undecided(work: 0)`;
  - the contrast per S8; `MosaicWitness` and `MosaicContrast` with public memberwise initializers (contract).
    Evidence: `--name host-core -- swift test --package-path Packages/ExperiencesRound03 --filter
    NeonMosaicRouteCoreTests`; the R03-G12-01 pins hold in the same run. — Verified 2026-12-25: NeonMosaicRouteSolver.swift over ProductSearch and PuzzleShortestPath meets every solver test with the model's work, entries and states; host-core-r5 exit 0

## Phase 4: User Stories 3 and 4 — proof and rejection case (P1)

**Goal**: uniqueness and impossibility are proven by a checkable certificate; each solvable level has a contrast.
**Independent test**: `NeonMosaicRouteReplayTests` certificate, tampering and contrast tests.

- [X] T-R03G1202-008 [P] [US3] [US4] Write the tests first (agent C) in
  `Packages/ExperiencesRound03/NeonMosaicRoute/CoreTests/NeonMosaicRouteReplayTests.swift`, using
  `MosaicSolverFixtures` (no own brute force):
  - every certificate of the small levels (and of `r03-g12-cx-parity`, `nm-cross` and `cx-route-forks`) is accepted by
    `verifyCertificate`, which returns the brute-force count; a unique level and a level with several solutions
    (`nm-triad`, count 2) are proven (SC-004);
  - tampered certificates are refused (at least 3): a dead end that some completion solves, a gap, a listed solution
    that does not solve, and wrong domain sizes;
  - every contrast is listed by `moves(in:)` of the target, accepted by `apply`, is not solved, and its judgement
    equals `physicalJudge` of its arrangement; where witness swaps + 1 ≤ budget and the level is not
    `certifiedImpossible`, the witness actions, the contrast as one action and a commit give exactly a failed commit
    with that judgement (SC-005); on fx-small the contrast is r0c2–r1c2 with `stalled(at: 1, covered: 2)`; the
    no-swap `sx-*` level reports none;
  - `verify` is true for every witness within budget, and false for a dropped swap, a target off by one swap, a witness
    needing more swaps than the budget, and a `certifiedImpossible` level (FR-009). — Verified 2026-12-25: NeonMosaicRouteReplayTests certificate, tampering, contrast (fx-small r0c2-r1c2 stalled 1 2; contrast branch corrected at install) and verify tests pass; host-core-r5 exit 0
- [X] T-R03G1202-009 [US3] [US4] Write
  `Packages/ExperiencesRound03/NeonMosaicRoute/Core/NeonMosaicRouteReplay.swift` (agent C) per the contract and
  research S6, S7: `actions(for:level:)` (ticks 1 … n, commit n + 1; square ids from `squareID`), `verify` (board,
  puzzle replay, physical judgement and play replay) and `verifyCertificate` through `RefutationChecker.verify` with
  `NeonMosaicRouteWave.violates` per named constraint and the full `firstViolation`, never the solver. Evidence:
  `--name host-core-r2`. — Verified 2026-12-25: NeonMosaicRouteReplay.swift (actions, verify, verifyCertificate) passes its tests; host-core-r5 exit 0

## Phase 5: User Story 5 — replay digest and pipeline (P2)

**Goal**: replays hash identically across launches and platforms.
**Independent test**: the pinned digest of the plan's 20-action list.

- [X] T-R03G1202-010 [US5] Add the replay-digest and pipeline tests to `NeonMosaicRouteReplayTests.swift` (agent C),
  and `digest` and `pipelineParts` to `NeonMosaicRouteReplay.swift`:
  - the digest of the plan's 20-action list on `r03-g12-fx-small` is pinned by the RECORD rule, and each action's
    accept or refusal kind equals the plan's table (FR-010);
  - one changed action changes the digest;
  - the digest equals `FingerprintChain` over the fingerprints collected by hand;
  - `PuzzleValidator.certify` (a `FairnessBudget` with `maxLength` = the level budget), given the start and the
    witness swaps, reports `valid` with shortest equal to the swap
    count on every small unflagged level with a unique shortest list it reaches within its budget, at least 5
    (SC-007, FR-012);
  - `pipelineParts` gives (swaps, swapCount, work). Evidence: `--name host-core-r3`. — Verified 2026-12-25: the 20-action list behaves as the plan table; digest 8f7d0737...06c9 printed identically by host-core, -r2, -r3, pinned; host-core-r4 and -r5 exit 0

## Phase 6: Platforms, CI, regression and close

- [X] T-R03G1202-011 Lead: run the opt-in memory measurement once on the host (`VC_MEASURE_MEMORY=1`; env only, not in
  the evidence argv beyond the variable name) and record the explored count and peak resident size in research.md
  §Tuning and measurements; the figure must be under 128 MB (clarify Q2). — Verified 2026-12-25: memory exit 0 showed +233 MB with the first step draft; the step was compacted; memory-r2 exit 0: 900,900 states +87.5 MB (about 97 MB at 1,000,000, under 128 MB), recorded in research.md
- [X] T-R03G1202-012 Simulators, as a parallel pair (SC-006): `--name core-27` and `core-26`, each `python3
  scripts/xcodebuild_package.py --package Packages/ExperiencesRound03 --scheme ExperiencesRound03-Package
  --destination sim-27.2|sim-26.5 --action test --only-testing NeonMosaicRouteCoreTests`; the digest pin holds on both.
  Then `sim-27` and `sim-26` for `Packages/VisualCore` (`VisualCore-Package`) with `--only-testing
  VisualCoreSimulationTests`. — Verified 2026-12-25: core-27 and core-26 exit 0 (NeonMosaicRouteCoreTests 106 tests in 7 suites with the digest pin, each runtime); sim-27 and sim-26 exit 0 (VisualCoreSimulationTests 681 tests in 73 suites)
- [X] T-R03G1202-013 (lead) Run `--name documented-api -- python3 scripts/check_documented_api.py --sources
  Packages/ExperiencesRound03/NeonMosaicRoute/Core` (and for `Packages/VisualCore/Sources/VisualCoreSimulation`),
  confirm CI group c's filter already names `NeonMosaicRoute`, run the CI mirror of group c (`--name ci-mirror-c`). — Verified 2026-12-25: documented-api-mosaic and documented-api-sim exit 0; CI group c filter names NeonMosaicRoute; ci-mirror-c exit 0
- [X] T-R03G1202-014 (lead) Run the VisualCore host baseline (`--name baseline-host -- swift test --package-path
  Packages/VisualCore`), never while another host chunk runs. — Verified 2026-12-25: baseline-host exit 0 (swift test --package-path Packages/VisualCore, run alone)
- [X] T-R03G1202-015 Run the reference regression in two chunks (`reference-1`, `reference-2`) and the script tests on
  their own in three parts (`script-tests-a/b/c`). — Verified 2026-12-25: reference-1 and reference-2 exit 0; script-tests-a, -b, -c exit 0 (each run alone)
- [X] T-R03G1202-016 Docs: the Neon Mosaic Route solver and the lifted step's lessons and commands in
  `docs/automatedtesting.md`, the step in `Packages/VisualCore/README.md`, and the R03-G12 row of `README.md`; then
  `--name docs -- python3 scripts/validate_docs.py`. — Verified 2026-12-25: docs/automatedtesting.md R03-G12-02 entry and Last updated line, Packages/VisualCore/README.md PuzzleShortestPath, README R03-G12 row; docs exit 0
- [X] T-R03G1202-017 Run `/speckit-converge` and `/speckit-implement` until nothing is appended; then
  `build_catalog.py --check` last (`--name catalog`), seal and record. — Verified 2026-12-25: converge round 1 appended T-018 (done), round 2 found nothing; catalog exit 0 last

No `[device]` or `[owner]` task applies, because this feature is pure logic. No device assertion exists before
ImplementationLock-100; device evidence for R03-G12 is scheduled in the D1 → D3 campaign after the round lock.

## Analyze amendments

- 2026-12-25 analyze round 1 (lead, owner delegation): U1 — `squareID` returns an optional; the contract now says a
  witness swap's ids always exist and a nil id makes `verify` false. U2 — T-010's validator agreement uses
  `maxLength` = the level budget (the model's fx-small run: explored 461, shortest 4). I1 and A1 needed no change.
  Stale assumptions to verify before execution: the model's state counts include the start; its certificate entry
  counts equal the kept `ProductRefutation`; an unflagged level with one movable tile and no swap passes R03-G12-01's
  level rule. No blocker remains.

## Dependencies and parallel work

001 → {002 (model); 003 → 004 (A); 005 (B)} → {006 → 007 (D, B); 008 → 009 → 010 (C)} → 011 … 017.

Agents A, B, C, D and the model agent draft in parallel against the contracts, because each depends only on the
contracts' signatures; D's `sx-*` transcription waits for T-002's file. The lead installs in order: A, B, D, C. No
agent builds or commits, and no two agents share a file. The MVP is the shared step and the board rule with User
Stories 1 and 2.

Coverage:

| Requirements | Tasks |
|---|---|
| FR-R03G1202-001, 002, 003, 004, 005, 006 | 006, 007 |
| FR-R03G1202-007 | 005, 006 |
| FR-R03G1202-008 | 007, 008 |
| FR-R03G1202-009 | 008, 009 |
| FR-R03G1202-010, 012 | 010 |
| FR-R03G1202-011 | 006, 007 |
| FR-R03G1202-013 | 003, 004, 006, 011 |
| SC-R03G1202-001 … 003, 007, 008 | 002, 006, 007 |
| SC-R03G1202-004, 005 | 008, 009 |
| SC-R03G1202-006 | 010, 012 |
| SC-R03G1202-009 | 003, 004 |

## Phase 7: Convergence

- [X] T-R03G1202-018 Amend plan.md §Technical context "Memory budget" to the built step (an `Int32` open-addressing
  table of indexes into the state list with the stored hashes, `Int32` parents and move indexes; measured +87.5 MB
  at 900,900 states, research §Tuning) per plan: memory budget (contradicts) — Verified 2026-12-25: plan.md Memory budget bullet now describes the built table and the measured +87.5 MB (memory-r2)
