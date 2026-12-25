# Implementation Plan: R03-G11-02 — Sinewave Sculptor: deterministic solver, proof and replay

**Branch**: `r03-g11-02-deterministic-solver-proof-and-repl` (spec directory only; work on `main`) | **Date**:
2026-12-25 | **Spec**: [spec.md](spec.md)

## Summary

Add the exact solver of Sinewave Sculptor to `SinewaveSculptorCore`. It enumerates the adjustable amplitudes and
phases in odometer order, asks the loop's prefix judgement (`firstViolation`) at every prefix, keeps the cheapest
solution by step count, lists the witness steps (phases by ring plans, amplitudes along their line), finds the contrast
with the shared `PuzzleContrast` and returns the shared refutation certificate. A replay file hashes play states
through `PuzzleReplay` and re-checks witnesses and certificates from the public rules only.

Reuse audit (owner ruling of 2026-12-03): the keeper and contrast search were lifted at R03-G07-02, the replay loop at
R03-G06-02, the search and certificate at R03-G03-02, the ring distance and plan at R03-G04-02, the ring cost rows and
steps at R03-G09-02 and their mixed ring-and-line forms at R03-G10-02. Seven committed solvers still compose the
search, the keeper, the cost rows and the step list by hand in the same 30-line body; Sinewave Sculptor would be the
eighth. This feature lifts that game-free composition into VisualCoreSimulation as `CheapestDialSearch` (clarify Q1,
research S1), uses it, and has Standing Wave Garden adopt it with every garden result unchanged. The other six solvers
adopt it at X-R03-G11. What remains per game is the mapping from the game's variables and actions to these pieces
(research S5).

## Technical Context

- **Language/Version:** Swift 6 (strict concurrency; pure value types, `Sendable`).
- **Dependencies:** R03-G11-01's Core (`SinewaveSculptorLevel`, `SinewaveSculptorLoop`, `SinewaveSculptorPlay`,
  `SinewaveSculptorPuzzle`); `ProductSearch`, `RefutationChecker`, `FingerprintChain`, `CheapestSolution`,
  `PuzzleContrast`, `PuzzleReplay`, `PuzzleValidator` (VisualCoreSimulation); `RingTurns` (VisualCoreMath).
  `SinewaveSculptorCore` already depends on both modules (`Packages/ExperiencesRound03/Package.swift`), and
  VisualCoreSimulation already depends on VisualCoreMath, so no manifest changes.
- **Storage:** none. Witnesses and certificates are values; R03-G11-03 stores them.
- **Host testing:** `swift test --package-path Packages/VisualCore --filter CheapestDialSearch`;
  `swift test --package-path Packages/ExperiencesRound03 --filter SinewaveSculptorCoreTests` and
  `--filter StandingWaveGardenCoreTests` (the adopter, unchanged).
- **Simulator testing:** `python3 scripts/xcodebuild_package.py --package Packages/ExperiencesRound03 --scheme
  ExperiencesRound03-Package --destination sim-27.2|sim-26.5 --action test --only-testing SinewaveSculptorCoreTests
  --only-testing StandingWaveGardenCoreTests`, and `Packages/VisualCore` (`VisualCore-Package`) with
  `--only-testing VisualCoreSimulationTests`.
- **XcodeGen target links:** none. The app links Sinewave Sculptor only at its integration gate X-R03-G11.
- **Target platforms:** iOS 26+, with a macOS 15 host.
- **Performance goals:** each test class under 30 s on the host (measured, not asserted on CI); work counted in nodes,
  never timed. A full search visits 1 + Σ_k Π_{i ≤ k} d_i nodes; every adjustable list holds at least 2 values and the
  product is at most `maxSettings` 1,000,000, so the sum is below 2,000,001 and the default budget of 4,000,000
  always decides a legal level. Each node is one `firstViolation`: 24 samples of at most 6 harmonics, an in-order
  match over at most 8 windows (24² · 8 steps) and 24 edges against at most 8 voids.
- **Memory budget:** one prefix (at most 12 Int: 6 amplitudes and 6 phases), the cheapest vector, the cost table (Σ
  list sizes: at most 6 · (9 + 24) entries, under 2 KiB) and the certificate: at most 65,536 entries of at most 12 Int
  (about 7 MiB in the worst case, a few KiB at fixture sizes).
- **Constraints:** deterministic, no clock, no random source; no existing behaviour or pin changes.
- **Scale/Scope:** 1 shared file with 1 test file and baseline lines, 1 adopter edit, 2 game source files, 1 additive
  puzzle edit, 2 game test files, 1 comment fix; README, the VisualCore README and the testing doc.

## Constitution Check

| Principle | Check | Result |
|---|---|---|
| I Proven renderer only | No rendering. | PASS |
| II App-neutral public API | One game-free shared step in VisualCoreSimulation, documented, with baseline lines. | PASS |
| II-a Preserve the reference | Untouched; the reference regression runs in two chunks. | PASS |
| III GPU lifecycle and threads | Pure values; closures are non-escaping. | PASS |
| IV Host-testable, test-first | Shared step equals the hand composition; brute force; tampered certificates. | PASS |
| V Implementation before devices | No device items. | PASS |
| VI Evidence over assertion | Witness replay, brute force, certificates, digest pinned on 3 platforms. | PASS |
| VII Native, accessible UI | No UI. | PASS |
| VIII Public APIs, privacy | Pure Swift. | PASS |
| IX Bounded untrusted input | Budget and start boards validated with typed errors; the step returns nil on bad shapes. | PASS |
| X Licensing and provenance | Original; backtracking with refutation is textbook search. | PASS |
| XI One app | No target or scheme. | PASS |
| XII One purchase, no advertising | Unaffected. | PASS |
| XIII Code-driven visuals | No visuals. | PASS |

Post-design re-check: unchanged, every principle passes.

## Architecture and flow

```text
VisualCoreMath (unchanged)
  RingTurns.distance · plan · costRows(from:sizes:wraps:) · steps(from:to:sizes:wraps:)
VisualCoreSimulation
  ProductSearch.run · RefutationChecker.verify · CheapestSolution · PuzzleContrast.first
  PuzzleReplay · FingerprintChain                                                    (unchanged)
  CheapestDialSearch.run(sizes:start:wraps:budget:keepLimit:violated:)               (new, research S1)
    rows = RingTurns.costRows(from: start, sizes:, wraps:)  → nil on a bad shape (before any work)
    keeper = CheapestSolution(start:, costs: rows); search = ProductSearch.run(…, onSolution: keeper.record)
    steps = RingTurns.steps(from: start, to: keeper.best, sizes:, wraps:) when a best exists
    → CheapestDialOutcome(search, best, bestCost, bestChanged, steps)

SinewaveSculptorCore
  SinewaveSculptorPuzzle.isBoard(setting)  (additive) = dialSteps(level, level.startSetting, setting) != nil
  SinewaveSculptorSolver.solve(level, start, budget)  validate → SculptorSolverError r3-g11.solver (budget first)
    variables = SinewaveSculptorLoop.variables(level); sizes = domain(level, v).count
    wraps[v] = v is a phase; start[v] = domain(level, v).firstIndex(of: v's value in the start setting)
    violated(prefix) = SinewaveSculptorLoop.firstViolation(level, prefix: prefix)
    outcome = CheapestDialSearch.run(…); target = setting(level, values: best); moves from outcome.steps
    contrast = PuzzleContrast.first(Puzzle(level:), from: target) { physicalJudge ≠ solved ? it : nil }
    → trivial | solved(witness) | unsolvable(work, certificate) | undecided(work)
  SinewaveSculptorReplay
    digest(level, actions) = PuzzleReplay.digest(SinewaveSculptorPlay(level:), apply, play.fingerprint)
    actions(for:) · verify(level, witness) · verifyCertificate(level, certificate) · pipelineParts(witness)

StandingWaveGardenCore (adopter)
  StandingWaveGardenSolver.solve: the hand composition replaced by CheapestDialSearch.run; results unchanged
```

Package dependency graph unchanged: `SinewaveSculptorCore` and `StandingWaveGardenCore` → VisualCoreMath,
VisualCoreSimulation; `VisualCoreSimulation` → VisualCoreMath. No context lifecycle (no GL). CPU renderer isolation:
the solver reads integer settings and the loop's exact judgement only, never render state.

## Public API (contract)

See [contracts/sinewave-sculptor-solver.md](contracts/sinewave-sculptor-solver.md); the data is in
[data-model.md](data-model.md).

## Project Structure

```text
Packages/VisualCore/Sources/VisualCoreSimulation/CheapestDialSearch.swift                 new (agent A)
Packages/VisualCore/Tests/VisualCoreSimulationTests/CheapestDialSearchTests.swift         new (agent A)
Packages/ExperiencesRound03/StandingWaveGarden/Core/StandingWaveGardenSolver.swift        edit (agent E, after A)
Packages/ExperiencesRound03/SinewaveSculptor/Core/SinewaveSculptorPuzzle.swift            edit (agent B)
Packages/ExperiencesRound03/SinewaveSculptor/Core/SinewaveSculptorSolver.swift            new (agent B)
Packages/ExperiencesRound03/SinewaveSculptor/Core/SinewaveSculptorReplay.swift            new (agent C)
Packages/ExperiencesRound03/SinewaveSculptor/CoreTests/SinewaveSculptorReplayTests.swift  new (agent C)
Packages/ExperiencesRound03/SinewaveSculptor/CoreTests/SinewaveSculptorSolverTests.swift  new (agent D)
Packages/ExperiencesRound03/SinewaveSculptor/CoreTests/SinewaveSculptorLevelTests.swift   comment fix (lead)
docs/api/visualcore-public-api.txt, Packages/VisualCore/README.md                         lead
README.md, docs/automatedtesting.md                                                       lead
```

The committed R03-G11-01 test files and their pins are not touched, except the one stale `ss-six` comment (no
assertion). `isBoard` is tested in the solver tests. The garden's test files are not touched: they are the adoption
proof.

## Fail-closed paths and numeric stability

- **Request validation:** a budget outside 1 … 100,000,000 → `SculptorSolverError.budget` (`r3-g11.solver`) before
  any work; then a start that is not a board (`SinewaveSculptorPuzzle.isBoard`) → `.start("board")`.
- **Shared step:** returns nil, before any search, when the three lists differ in length, a size is below 1 or a start
  index lies outside 0 ..< size (exactly where `RingTurns.costRows(from:sizes:wraps:)` is nil); it rethrows
  `ProductSearchError` unchanged (`vc.search.*`). The solver passes only board indices, so nil never reaches it; if it
  did, the solver throws `.start("board")`, as the garden does today.
- **Shared validation:** `ProductSearchError` and `RefutationError` keep their codes. A level has at most 12 variables
  (below the 64-variable limit). A refusal of the search other than its budget refusal maps to `.undecided(work: 0)`;
  a budget refusal throws `SculptorSolverError.budget(budget)` (the R03-G09-02 convergence amendment).
- **Budget:** counted per node; past it the outcome is unfinished and the game reports `undecided(work:)`.
- **Integers:** coordinates lie in −512 … 512 (reach ≤ 16 · table scale 32); step counts at most 6 · (8 + 12); counts
  at most 1,000,000, never saturating. `PuzzleReplay.digest` hashes 64-character fingerprints only.
- **Witness re-check:** the target is re-judged by `firstViolation` of the full setting and by `physicalJudge`; a
  contradiction would be reported as `undecided`, never as a wrong witness, and the brute-force and
  pruning-equals-plain tests prove it never happens.

## Compile and test plan

1. VisualCore host: `CheapestDialSearch` filter → `host-search`; the full VisualCore host baseline `baseline-host`;
   `api` (the public API check after `--update`); `sim-27` and `sim-26` (VisualCoreSimulationTests).
2. Garden adoption: `StandingWaveGardenCoreTests` → `garden-unchanged` (162 tests, digest `1f954616…`, PROBE lines
   equal to R03-G10-03's); the package manifest of a packaged game is not involved (the garden is not packaged).
3. Game host: `SinewaveSculptorCoreTests` → `host-core` (then `-r2`).
4. Game simulators: `core-27` and `core-26`, both suites, run as a parallel runtime pair.
5. `documented-api` for the new and edited files.
6. CI mirror: the round-three host-test group c (it filters both games).
7. The reference regression in two chunks, the script tests on their own, `docs`, and the catalog check last.

Deterministic fixture format: small levels built in Swift inside the tests from R03-G11-01's fixtures
(`r03-g11-fx-small`, `-cx-order`, `-cx-order-own`, `-cx-extra-windows`, the six `ss-*` levels), the three new
counterexample levels and the model's 19 `sf-*` fixtures (2 … 216 settings), each through `SinewaveSculptorLevel`'s
initializer. `ss-six` (15,552 settings) runs only in the solver's verdict test. The brute force runs over every domain
index vector through `setting(_:values:)` with `physicalJudge` only. Values are pinned by the RECORD rule: predicted
(the independent model of 2026-12-25), two agreeing host runs, then pinned.

The pinned 20-action replay list on `r03-g11-fx-small` (budget 6, start amplitudes 6, 0, 0, phases 0, 0, 0):

| # | Action | Expected |
|---|---|---|
| 1 | step harmonic1.amplitude −1, tick 1 | refused `amplitudeStop` |
| 2 | step harmonic0.amplitude +1, tick 2 | refused `fixedDial` |
| 3 | step harmonic9.phase +1, tick 3 | refused `unknownControl` |
| 4 | step harmonic1.amplitude +1, tick 4 | accepted, 1 move |
| 5 | step harmonic1.phase +1, tick 4 | refused `staleTick` |
| 6 | step harmonic1.phase +1, tick 5 | accepted, 2 moves |
| 7 | undo, tick 6 | accepted |
| 8 | redo, tick 7 | accepted |
| 9 | commit, tick 8 | failed commit, play open |
| 10 | restart, tick 9 | accepted, 0 moves |
| 11 | step harmonic1.amplitude +1, tick 10 | accepted |
| 12 | step harmonic2.amplitude +1, tick 11 | accepted |
| 13 | step harmonic2.phase −1, tick 12 | accepted |
| 14 | step harmonic2.phase −1, tick 13 | accepted, 4 moves |
| 15 | undo, tick 14 | accepted |
| 16 | redo, tick 15 | accepted |
| 17 | commit, tick 16 | solved |
| 18 | step harmonic1.amplitude +1, tick 17 | refused `levelEnded` |
| 19 | undo, tick 18 | refused `levelEnded` |
| 20 | commit, tick 19 | refused `levelEnded` |

Device automation prepared but disabled: none, since this is pure logic.

## Parallel work and ownership

| Agent | Files | Hands over |
|---|---|---|
| A | `CheapestDialSearch.swift`, `CheapestDialSearchTests.swift` | the shared step |
| E | `StandingWaveGardenSolver.swift` (after A is installed) | the adoption, garden tests untouched |
| B | `SinewaveSculptorPuzzle.swift` (additive edit), `SinewaveSculptorSolver.swift` | board rule and solver |
| C | `SinewaveSculptorReplay.swift`, `SinewaveSculptorReplayTests.swift` | replay, checkers, certify agreement |
| D | `SinewaveSculptorSolverTests.swift` | brute force, pruning = plain, budget, counterexamples |

One writer per file. Agents draft in scratchpad copies and never build or commit; B, C and D write against the
contract (B uses A's signature). The lead installs, builds, pins, ticks and commits, fixes the `ss-six` comment and
writes the documents.

## Pre-mortem: wave mathematics visual complexity

*Failure imagined:* the curriculum ships a loop puzzle presented as having one solving setting that has two, a level
marked impossible that a player solves, or a witness that a player cannot finish because an amplitude would have to
step past its end.

*Causes guarded against:*

- Amplitudes counted as rings (counterexample 2): amplitude costs come from the line form, are compared with
  `dialSteps` and with `PuzzleValidator`'s breadth-first shortest path, and `r03-g11-cx-nowrap` must give 2 steps,
  not 1.
- Phases without wrap: phase costs come from the ring form, and fx-small's two `harmonic2.phase −1` steps (index 0 to
  4 of 6, backwards) are pinned.
- Samples taken for the swept edges (counterexample 3): the judgement tests each edge's segment, and
  `r03-g11-cx-edge-cut`'s amplitude-1 setting must be refused with `voidTouched(void: 0, edge: 0)`.
- A careless prefix judgement or a budget cut taken as proof: pruning equals plain enumeration on every small level;
  `undecided` is distinct; the checker refuses a gap.
- A solver and checker sharing a bug: the checker judges dead ends with `violates` per named constraint, and the brute
  force uses only `physicalJudge`.
- The lift changing an adopter: the garden's 162 tests, its digest and its probe lines must be unchanged after the
  adoption, and the shared step's own tests compare it with the hand composition.
- Visual complexity in later gates (molten Fourier curves, emissive crest lines): the truth is 24 integer samples from
  a 24-entry cosine table; the renderer of R03-G11-04 only portrays them, and no mesh resolution, shading or animation
  can change a verdict.

*Residual risk:* a level whose certificate exceeds 65,536 entries carries no proof, so R03-G11-03 must keep curriculum
levels under the limit.

## Rollback

Revert the commits. The puzzle edit and the shared step only add declarations, and the garden adoption is a pure
refactor proven by its unchanged tests, so the loop's bytes (the R03-G11-01 judgement digest and readout hash) and
every earlier game are unchanged.

## Complexity Tracking

None.
