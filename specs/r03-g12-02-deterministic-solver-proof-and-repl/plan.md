# Implementation Plan: R03-G12-02 — Neon Mosaic Route: deterministic solver, proof and replay

**Branch**: `r03-g12-02-deterministic-solver-proof-and-repl` (spec directory only; work on `main`) | **Date**:
2026-12-25 | **Spec**: [spec.md](spec.md)

## Summary

Add the exact solver of Neon Mosaic Route to `NeonMosaicRouteCore`. It enumerates the movable squares' hues in
odometer order through the shared `ProductSearch`, asks the wave's prefix judgement (`firstViolation`) at every
prefix, and counts every solving arrangement with a refutation certificate as the proof. When solutions exist it
runs a breadth-first search over arrangements from the start (allowed swaps in `CellGrid.pairs` order, goal test on
discovery, the physical judgement as the goal) and returns the first shortest swap list, or `stranded` when no
solution is reachable. The contrast comes from the shared `PuzzleContrast`. A replay file hashes play states through
`PuzzleReplay` and re-checks witnesses and certificates from the public rules only.

Reuse audit (owner ruling of 2026-12-03): the search and certificate were lifted at R03-G03-02, the replay loop at
R03-G06-02, the contrast search at R03-G07-02. No shared breadth-first search returns a move list: `PuzzleValidator`
returns counts, `RouteSearch` needs an explicit graph, and Amethyst Escape (R02) keeps a private parent-pointer
search. This feature lifts the game-free step into VisualCoreSimulation as `PuzzleShortestPath` (clarify session,
research S1) and uses it; Amethyst Escape's sealed solver is not touched (its adoption is recorded for its next
convergence gate). What remains per game is the mapping from the wave's prefix form and swaps to these pieces and a
packed state code for memory (research S3).

## Technical Context

- **Language/Version:** Swift 6 (strict concurrency; pure value types, `Sendable`).
- **Dependencies:** R03-G12-01's Core (`NeonMosaicRouteLevel`, `NeonMosaicRouteWave`, `NeonMosaicRoutePlay`,
  `NeonMosaicRoutePuzzle`, `MosaicArrangement`, `MosaicJudgement`); `ProductSearch`, `RefutationChecker`,
  `FingerprintChain`, `PuzzleContrast`, `PuzzleReplay`, `PuzzleValidator`, `PuzzleRules` (VisualCoreSimulation);
  `CellGrid`, `CellPair` (VisualCoreMath). `NeonMosaicRouteCore` and its tests already depend on both modules
  (`Packages/ExperiencesRound03/Package.swift`), so no manifest changes.
- **Storage:** none. Witnesses and certificates are values; R03-G12-03 stores them.
- **Host testing:** `swift test --package-path Packages/VisualCore --filter PuzzleShortestPath`;
  `swift test --package-path Packages/ExperiencesRound03 --filter NeonMosaicRouteCoreTests` (59 committed tests plus
  the new ones).
- **Simulator testing:** `python3 scripts/xcodebuild_package.py --package Packages/ExperiencesRound03 --scheme
  ExperiencesRound03-Package --destination sim-27.2|sim-26.5 --action test --only-testing NeonMosaicRouteCoreTests`,
  and `Packages/VisualCore` (`VisualCore-Package`) with `--only-testing VisualCoreSimulationTests`.
- **XcodeGen target links:** none. The app links Neon Mosaic Route only at its integration gate X-R03-G12.
- **Target platforms:** iOS 26+, with a macOS 15 host.
- **Performance goals:** each test class under 30 s on the host (measured, not asserted on CI); work counted in nodes
  and states, never timed. Each search node is one `firstViolation` (a multiset count over at most 36 squares and a
  wave walk of at most 36 steps); each discovered state costs one swap list (at most 60 pairs) and one physical
  judgement.
- **Memory budget:** the backtracking search holds one prefix (at most 35 Int) and the certificate (at most 65,536
  entries of at most 35 Int, about 18 MiB in the worst case, kilobytes at fixture sizes). The breadth-first step holds
  per discovered state the 24-byte packed code once, its 8-byte hash, two to four 4-byte slots of an open-addressing
  table of indexes into the state list, an `Int32` parent and an `Int32` move index (amended at convergence: the
  first draft's `[State: Int]` dictionary measured +233 MB). Measured once on the host over `nm-tall`'s 900,900
  reachable states: +87.5 MB, about 97 MB at the legal limit of 1,000,000, below 128 MB (research S4, §Tuning).
- **Constraints:** deterministic, no clock, no random source; no existing behaviour or pin changes.
- **Scale/Scope:** 1 shared file with 1 test file and baseline lines, 2 game source files, 1 additive puzzle edit,
  2 game test files; README, the VisualCore README and the testing doc.

## Constitution Check

| Principle | Check | Result |
|---|---|---|
| I Proven renderer only | No rendering. | PASS |
| II App-neutral public API | One game-free shared step in VisualCoreSimulation, documented, with baseline lines. | PASS |
| II-a Preserve the reference | Untouched; the reference regression runs in two chunks. | PASS |
| III GPU lifecycle and threads | Pure values; closures are non-escaping. | PASS |
| IV Host-testable, test-first | Shared step equals a hand-written search; brute force; tampered certificates. | PASS |
| V Implementation before devices | No device items. | PASS |
| VI Evidence over assertion | Witness replay, brute force, certificates, digest pinned on 3 platforms. | PASS |
| VII Native, accessible UI | No UI. | PASS |
| VIII Public APIs, privacy | Pure Swift. | PASS |
| IX Bounded untrusted input | Budget and start boards validated with typed errors; memory bounded by the level rule. | PASS |
| X Licensing and provenance | Original; backtracking with refutation and breadth-first search are textbook. | PASS |
| XI One app | No target or scheme. | PASS |
| XII One purchase, no advertising | Unaffected. | PASS |
| XIII Code-driven visuals | No visuals. | PASS |

Post-design re-check: unchanged, every principle passes.

## Architecture and flow

```text
VisualCoreMath (unchanged)
  CellGrid.pairs · CellPair
VisualCoreSimulation
  ProductSearch.run · RefutationChecker.verify · PuzzleContrast.first · PuzzleReplay · FingerprintChain
  PuzzleValidator.certify                                                            (unchanged)
  PuzzleShortestPath.search(rules, from:, budget:, isGoal:)                          (new, research S1)
    start discovered and tested; FIFO over discovered states; moves in rules.moves(in:) order;
    apply → nil or known: skip; new: record parent + move, test isGoal at once
    → found(moves:target:explored:) | exhausted(explored:) | unfinished(explored:); budget < 1 → .budget

NeonMosaicRouteCore
  NeonMosaicRoutePuzzle.isBoard(arrangement)  (additive; through variables, domain, arrangement(_:values:))
  NeonMosaicRouteSolver.solve(level, start, budget)  validate → MosaicSolverError r3-g12.solver (budget first)
    sizes = [domain(level).count] × variables(level).count
    search = ProductSearch.run(sizes, budget, keepLimit 65,536, violated: firstViolation(level, prefix:))
    search unfinished → undecided(work) · solutionCount 0 → unsolvable(work, certificate)
    bfs = PuzzleShortestPath.search(PackedMosaicPuzzle(level), from: code(start), budget: budget − search.work,
                                    isGoal: physicalJudge(level, decode(code)) == .solved)
    found 0 moves → trivial · found → solved · exhausted → stranded(count, reachable, work, certificate)
    unfinished → undecided(work: search.work + explored)
    contrast = PuzzleContrast.first(NeonMosaicRoutePuzzle(level:), from: target) { physicalJudge ≠ solved ? it : nil }
  NeonMosaicRouteReplay
    digest(level, actions) = PuzzleReplay.digest(NeonMosaicRoutePlay(level:), apply, play.fingerprint)
    actions(for:) · verify(level, witness) · verifyCertificate(level, certificate) · pipelineParts(witness)
```

`PackedMosaicPuzzle` (internal to the solver file) is a `PuzzleRules` whose state is the packed code of an
arrangement; `moves(in:)` and `apply` decode, call `NeonMosaicRouteWave.swaps` and `swapped`, and encode; its moves
are the same `CellPair`s in the same order, so the witness swaps are the puzzle's own moves.

Package dependency graph unchanged: `NeonMosaicRouteCore` → VisualCoreMath, VisualCoreSimulation;
`VisualCoreSimulation` → VisualCoreMath. No context lifecycle (no GL). CPU renderer isolation: the solver reads hue
arrangements and the wave's exact judgement only, never render state.

## Public API (contract)

See [contracts/neon-mosaic-route-solver.md](contracts/neon-mosaic-route-solver.md) and
[contracts/puzzle-shortest-path.md](contracts/puzzle-shortest-path.md); the data is in [data-model.md](data-model.md).

## Project Structure

```text
Packages/VisualCore/Sources/VisualCoreSimulation/PuzzleShortestPath.swift                  new (agent A)
Packages/VisualCore/Tests/VisualCoreSimulationTests/PuzzleShortestPathTests.swift          new (agent A)
Packages/ExperiencesRound03/NeonMosaicRoute/Core/NeonMosaicRoutePuzzle.swift               edit (agent B)
Packages/ExperiencesRound03/NeonMosaicRoute/Core/NeonMosaicRouteSolver.swift               new (agent B)
Packages/ExperiencesRound03/NeonMosaicRoute/Core/NeonMosaicRouteReplay.swift               new (agent C)
Packages/ExperiencesRound03/NeonMosaicRoute/CoreTests/NeonMosaicRouteReplayTests.swift     new (agent C)
Packages/ExperiencesRound03/NeonMosaicRoute/CoreTests/NeonMosaicRouteSolverTests.swift     new (agent D)
docs/api/visualcore-public-api.txt, Packages/VisualCore/README.md                          lead
README.md, docs/automatedtesting.md                                                        lead
```

The committed R03-G12-01 test files and their pins are not touched; the new tests reuse `MosaicFixtures` from
`NeonMosaicRouteTestFixtures.swift`. `isBoard` is tested in the solver tests.

## Fail-closed paths and numeric stability

- **Request validation:** a budget outside 1 … 100,000,000 → `MosaicSolverError.budget` (`r3-g12.solver`) before any
  work; then a start that is not a board (`NeonMosaicRoutePuzzle.isBoard`) → `.start("board")`.
- **Shared step:** a budget below 1 throws `ShortestPathError.budget(n)` (`vc.shortest.budget`) before any work; a
  move whose `apply` is nil is skipped; the step never traps. The solver never passes 0: when the first search
  finishes with its work equal to the budget, the result is `undecided(work: budget)` without calling the step.
- **Shared validation:** `ProductSearchError` and `RefutationError` keep their codes. A level has at most 35
  variables (below the 64-variable limit). A refusal of the search other than its budget refusal maps to
  `.undecided(work: 0)`; a budget refusal throws `MosaicSolverError.budget(budget)` (the R03-G09-02 convergence
  amendment).
- **Budget:** counted per node and per discovered state; past it the result is `undecided(work:)`.
- **Integers:** hues 0 … 11 in 4 bits, at most 36 squares in three `UInt64` words (9 bits spare); counts at most
  1,000,000, never saturating. `PuzzleReplay.digest` hashes 64-character fingerprints only.
- **Witness re-check:** the target is re-judged by `firstViolation` of its value vector and by `physicalJudge`, and the
  swaps are replayed by `PuzzleReplay.replayed` on `NeonMosaicRoutePuzzle`; a disagreement would be reported as
  `undecided`, never as a wrong witness, and the brute-force tests prove it never happens.

## Compile and test plan

1. VisualCore host: `PuzzleShortestPath` filter → `host-shortest`; the full VisualCore host baseline
   `baseline-host`; `api` (the public API check after `--update`); `sim-27` and `sim-26` (VisualCoreSimulationTests).
2. Game host: `NeonMosaicRouteCoreTests` → `host-core` (then `-r2`); the 59 committed tests and their pins unchanged.
3. Game simulators: `core-27` and `core-26`, run as a parallel runtime pair.
4. `documented-api` for the new and edited files.
5. Memory measurement (research S4): one local host run of the shared step over `nm-tall`'s reachable set with the
   peak resident size recorded in research.md (an opt-in test, skipped unless `VC_MEASURE_MEMORY=1`).
6. CI mirror: the round-three host-test group c (it filters NeonMosaicRoute).
7. The reference regression in two chunks, the script tests on their own, `docs`, and the catalog check last.

Deterministic fixture format: levels built in Swift inside the tests through `NeonMosaicRouteLevel`'s initializer:
R03-G12-01's ten fixtures from `MosaicFixtures`, the four counterexample levels of the spec, and at least 20 small
`sx-*` levels (each at most 4,096 arrangements) proposed by the independent model, covering solved, trivial,
stranded and unsolvable, equal hues, walls, several shortest orders and a root refutation. The brute force
enumerates every distinct arrangement (own multiset-permutation loop) judged by `physicalJudge` only, and every
reachable arrangement by its own breadth-first loop over `NeonMosaicRouteWave.swaps`. Values are pinned by the RECORD
rule: predicted by the model, two agreeing host runs, then pinned.

The pinned 20-action replay list on `r03-g12-fx-small` (budget 8, start 0 5 3 / 1 8 4 / 10 6 11, pinned r0c0, r0c1,
r1c1):

| # | Action | Expected |
|---|---|---|
| 1 | swap r0c0–r0c1, tick 1 | refused `pinnedTile` |
| 2 | swap r0c2–r2c2, tick 2 | refused `notAdjacent` |
| 3 | swap r9c9–r0c2, tick 3 | refused `unknownSquare` |
| 4 | swap r2c0–r2c1, tick 4 | accepted, 1 move |
| 5 | swap r2c1–r2c2, tick 4 | refused `staleTick` |
| 6 | undo, tick 5 | accepted |
| 7 | redo, tick 6 | accepted |
| 8 | commit, tick 7 | failed commit, play open |
| 9 | restart, tick 8 | accepted, 0 moves |
| 10 | swap r1c0–r2c0, tick 9 | accepted |
| 11 | undo, tick 10 | accepted (back to the start) |
| 12 | swap r2c0–r2c1, tick 11 | accepted |
| 13 | swap r2c1–r2c2, tick 12 | accepted |
| 14 | swap r1c2–r2c2, tick 13 | accepted |
| 15 | swap r0c2–r1c2, tick 14 | accepted |
| 16 | undo, tick 15 | accepted |
| 17 | redo, tick 16 | accepted |
| 18 | commit, tick 17 | solved |
| 19 | swap r2c0–r2c1, tick 18 | refused `levelEnded` |
| 20 | undo, tick 19 | refused `levelEnded` |

Device automation prepared but disabled: none, since this is pure logic.

## Parallel work and ownership

| Agent | Files | Hands over |
|---|---|---|
| A | `PuzzleShortestPath.swift`, `PuzzleShortestPathTests.swift` | the shared step |
| B | `NeonMosaicRoutePuzzle.swift` (additive edit), `NeonMosaicRouteSolver.swift` | board rule and solver |
| C | `NeonMosaicRouteReplay.swift`, `NeonMosaicRouteReplayTests.swift` | replay, checkers, certify agreement |
| D | `NeonMosaicRouteSolverTests.swift` | brute force, pruning = plain, budget, counterexamples |

One writer per file. Agents draft in scratchpad copies and never build or commit; B, C and D write against the
contracts (B uses A's signature). The lead installs, builds, pins, ticks, commits, measures the memory and writes the
documents.

## Pre-mortem: Chromatic logic

*Failure imagined:* the curriculum ships a mosaic presented as having one solving arrangement that has two, a level
marked impossible that a player solves, a witness a player cannot follow, or a level that looks solvable but whose
only solution no swap reaches.

*Causes guarded against:*

- Tile permutations counted instead of arrangements (counterexample 1): the search enumerates hue vectors, and
  `r03-g12-cx-two-orders` must report 1 solution, not 4.
- Swap distance guessed from misplaced tiles (counterexample 2): the witness comes from the breadth-first search
  only, and `r03-g12-cx-hamming` must give 3 swaps to 8 10 0 / 6 4 2, not 5 to the nearer-looking arrangement.
- Reachability confused with solvability: `nm-snake` must be `stranded`, and `r03-g12-cx-route-forks` must be
  `unsolvable` by certificate although its swaps reach only 3 of 12 arrangements.
- A hue sequence taken for a route (counterexample 3): the judgement is the wave's own walk, which forks; the brute
  force uses only `physicalJudge`.
- The flag hiding a solution: the goal and the search use the physical judgement, never `judge` or
  `NeonMosaicRoutePuzzle.isSolved`, so a flagged level with a reachable solution reports `contradictsFlag`.
- A careless prefix judgement or a budget cut taken as proof: pruning equals plain enumeration on every small level;
  `undecided` is distinct; the checker refuses a gap.
- Chromatic presentation in later gates (glass tiles, glyphs, light tubes): the truth is a vector of hue indices in
  Z_12 and the integer wave over it; the renderer of R03-G12-04 only portrays it, and no colour space, glow or glyph
  can change a verdict.

*Residual risk:* a level whose certificate exceeds 65,536 entries carries no proof (none of the fixtures does; the
largest is 17,517), so R03-G12-03 must keep curriculum levels under the limit.

## Rollback

Revert the commits. The puzzle edit and the shared step only add declarations, so the wave's bytes (the R03-G12-01
judgement digest and readout hash) and every earlier game are unchanged.

## Complexity Tracking

None.
