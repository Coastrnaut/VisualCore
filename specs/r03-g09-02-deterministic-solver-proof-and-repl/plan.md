# Implementation Plan: R03-G09-02 — Polar Waveglass: deterministic solver, proof and replay

**Branch**: `r03-g09-02-deterministic-solver-proof-and-repl` (spec directory only; work on `main`) | **Date**:
2026-12-11 | **Spec**: [spec.md](spec.md)

## Summary

Add the exact solver of Polar Waveglass to `PolarWaveglassCore`. It enumerates the adjustable petal counts, amplitudes
and twists in odometer order through the shared `ProductSearch`, asks the rim's prefix judgement (`firstViolation`)
at every prefix, keeps the cheapest solution by step count with the shared `CheapestSolution`, lists the witness steps
by ring plans, finds the contrast with the shared `PuzzleContrast` and returns the shared refutation certificate. A
replay file hashes play states through `PuzzleReplay` and re-checks witnesses and certificates from the public rules
only.

Reuse audit (owner ruling of 2026-12-03): the earlier round-three solvers were read for loops this solver would copy.
The keeper and contrast search were lifted at R03-G07-02, the replay loop at R03-G06-02, the search and certificate at
R03-G03-02 and the ring distance and plan at R03-G04-02. Two game-free loops are still written by hand in
`PhasePrismSolver`, `HarmonicArchipelagoSolver` and `GradientLocksmithSolver`: the cost rows (the ring distance from
each start index to every domain index) and the expansion of start and target index vectors into ±1 steps (clarify
session Q1). This feature lifts both into `RingTurns` (research W1) and uses them; the earlier solvers stay unchanged.
What remains per game is the mapping from the game's own variables and actions to these pieces (research W5).

## Technical Context

- **Language/Version:** Swift 6 (strict concurrency; pure value types, `Sendable`).
- **Dependencies:** R03-G09-01's Core (`PolarWaveglassLevel`, `PolarWaveglassRim`, `PolarWaveglassPlay`,
  `PolarWaveglassPuzzle`); `ProductSearch`, `RefutationChecker`, `FingerprintChain`, `CheapestSolution`,
  `PuzzleContrast`, `PuzzleReplay`, `PuzzleValidator` (VisualCoreSimulation); `RingTurns` (VisualCoreMath).
  `PolarWaveglassCore` already depends on both modules, so `Package.swift` is unchanged.
- **Storage:** none. Witnesses and certificates are values; R03-G09-03 stores them.
- **Host testing:** `swift test --package-path Packages/ExperiencesRound03 --filter PolarWaveglassCoreTests`;
  `swift test --package-path Packages/VisualCore --filter RingTurnsTests`.
- **Simulator testing:** `python3 scripts/xcodebuild_package.py --package Packages/ExperiencesRound03 --scheme
  ExperiencesRound03-Package --destination sim-27.2|sim-26.5 --action test --only-testing PolarWaveglassCoreTests`,
  and the same for `Packages/VisualCore` with `--only-testing VisualCoreMathTests/RingTurnsTests`.
- **XcodeGen target links:** none. The app links Polar Waveglass only at its integration gate X-R03-G09.
- **Target platforms:** iOS 26+, with a macOS 15 host.
- **Performance goals:** each test class under 30 s on the host (measured, not asserted on CI); work counted in nodes,
  never timed. A full search visits 1 + Σ_k Π_{i ≤ k} d_i nodes; every domain holds at least 2 values and the product
  is at most 1,000,000, so the sum is below 2,000,001 and the default budget of 4,000,000 always decides a legal
  level. Each node is one `firstViolation`: at most 4 lenses · 24 spokes for the radii (or their bounds), 12 gates and
  24 shards.
- **Memory budget:** one prefix (at most 12 Int: 4 lenses × 3 dials), the cheapest vector, the cost table (at most
  4 · (6 + 4 + 24) = 136 Int) and the certificate: at most 65,536 entries of at most 12 Int (about 6 MiB in the worst
  case, a few KiB at fixture sizes).
- **Constraints:** deterministic, no clock, no random source; no existing behaviour or pin changes.
- **Scale/Scope:** 1 shared edit (2 functions) with tests and baseline lines, 2 game source files, 1 additive puzzle
  edit, 2 game test files; README, the VisualCore README and the testing doc.

## Constitution Check

| Principle | Check | Result |
|---|---|---|
| I Proven renderer only | No rendering. | PASS |
| II App-neutral public API | Two game-free ring helpers in VisualCoreMath, documented, with baseline lines. | PASS |
| II-a Preserve the reference | Untouched; the reference regression runs in two chunks. | PASS |
| III GPU lifecycle and threads | Pure values; closures are non-escaping. | PASS |
| IV Host-testable, test-first | Helper equals the hand-written loops; brute force; tampered certificates first. | PASS |
| V Implementation before devices | No device items. | PASS |
| VI Evidence over assertion | Witness replay, brute force, certificates, digest pinned on 3 platforms. | PASS |
| VII Native, accessible UI | No UI. | PASS |
| VIII Public APIs, privacy | Pure Swift. | PASS |
| IX Bounded untrusted input | Budget and start boards validated with typed errors; helpers return nil on bad shapes. | PASS |
| X Licensing and provenance | Original; backtracking with refutation is textbook search. | PASS |
| XI One app | No target or scheme. | PASS |
| XII One purchase, no advertising | Unaffected. | PASS |
| XIII Code-driven visuals | No visuals. | PASS |

Post-design re-check: unchanged, every principle passes.

## Architecture and flow

```text
VisualCoreSimulation (shared, unchanged)
  ProductSearch.run · RefutationChecker.verify · CheapestSolution · PuzzleContrast.first
  PuzzleReplay · FingerprintChain
VisualCoreMath
  RingTurns.distance · plan · wrapped · stepped                       (unchanged)
  RingTurns.costRows(from:sizes:) · RingTurns.steps(from:to:sizes:)   (new, research W1)

PolarWaveglassCore
  PolarWaveglassPuzzle.isBoard(setting)                 (additive edit) = dialSteps(level, start, setting) != nil
  PolarWaveglassSolver.solve(level, start, budget)      validate → PolarSolverError r3-g09.solver (budget first)
    variables = PolarWaveglassRim.variables(level); sizes = domain(level, v).count
    startIndex[v] = domain(level, v).firstIndex(of: value of v in start)
    violated(prefix) = PolarWaveglassRim.firstViolation(level, prefix: prefix)
    costs = RingTurns.costRows(from: startIndex, sizes: sizes); onSolution: CheapestSolution.record
    target = setting(level, values: best); moves = RingTurns.steps(from: startIndex, to: best, sizes:) as Moves
    contrast = PuzzleContrast.first(PolarWaveglassPuzzle(level:), from: target) { physicalJudge ≠ solved ? it : nil }
    → trivial | solved(witness) | unsolvable(work, certificate) | undecided(work)
  PolarWaveglassReplay
    digest(level, actions) = PuzzleReplay.digest(PolarWaveglassPlay(level:), apply, play.fingerprint)
    actions(for:) · verify(level, witness) · verifyCertificate(level, certificate) · pipelineParts(witness)
```

Package dependency graph unchanged: `PolarWaveglassCore` → VisualCoreMath, VisualCoreSimulation;
`VisualCoreSimulation` → VisualCoreMath. No context lifecycle (no GL). CPU renderer isolation: the solver reads
integer settings and the rim's exact judgement only, never render state.

## Public API (contract)

See [contracts/polar-waveglass-solver.md](contracts/polar-waveglass-solver.md); the data is in
[data-model.md](data-model.md).

## Project Structure

```text
Packages/VisualCore/Sources/VisualCoreMath/RingTurns.swift                            edit (agent D)
Packages/VisualCore/Tests/VisualCoreMathTests/RingTurnsTests.swift                    edit (agent D)
Packages/ExperiencesRound03/PolarWaveglass/Core/PolarWaveglassPuzzle.swift            edit (agent A)
Packages/ExperiencesRound03/PolarWaveglass/Core/PolarWaveglassSolver.swift            new (agent A)
Packages/ExperiencesRound03/PolarWaveglass/Core/PolarWaveglassReplay.swift            new (agent B)
Packages/ExperiencesRound03/PolarWaveglass/CoreTests/PolarWaveglassReplayTests.swift  new (agent B)
Packages/ExperiencesRound03/PolarWaveglass/CoreTests/PolarWaveglassSolverTests.swift  new (agent C)
docs/api/visualcore-public-api.txt, Packages/VisualCore/README.md                     lead
README.md, docs/automatedtesting.md                                                   lead
```

The committed `PolarWaveglassPuzzleTests.swift` and its pins are not touched; `isBoard` is tested in the solver tests.
`RingTurnsTests.swift` only gains tests; its existing ones stay.

## Fail-closed paths and numeric stability

- **Request validation:** a budget outside 1 … 100,000,000 → `PolarSolverError.budget` (`r3-g09.solver`) before any
  work; then a start that is not a board (`PolarWaveglassPuzzle.isBoard`) → `.start("board")`.
- **Shared helpers:** `costRows` and `steps` return nil when the lists differ in length, a size is below 1 or an index
  lies outside 0 ..< size; they never trap. The solver passes only board indices, so nil never reaches it.
- **Shared validation:** `ProductSearchError` and `RefutationError` keep their `vc.search.*` and `vc.refutation.*`
  codes. A level has at most 12 variables (below the 64-variable limit) and a domain at most 24 values.
- **Budget:** counted per node; past it the outcome is unfinished and the game reports `undecided(work:)`.
- **Integers:** radii are at most 511 (R03-G09-01); step counts at most 4 · (3 + 2 + 12) = 68; counts at most
  1,000,000, never saturating. `PuzzleReplay.digest` hashes 64-character fingerprints only.
- **Witness re-check:** the target is re-judged by `firstViolation` of the full setting and by `physicalJudge`; a
  contradiction would be reported as `undecided`, never as a wrong witness, and the brute-force and
  pruning-equals-plain tests prove it never happens.

## Compile and test plan

1. VisualCore host: `RingTurnsTests` → `host-ring`; the full VisualCore host baseline `baseline-host`; `api` (the
   public API check after `--update`); `math-27` and `math-26` on the simulators.
2. Game host: `PolarWaveglassCoreTests` → `host-core` (then `-r2` …).
3. Game simulators: `core-27` and `core-26`, run as a parallel runtime pair.
4. `documented-api` for the new and edited files.
5. CI mirror: half b of the round-three host tests in two parts (`ci-mirror-b1`, `ci-mirror-b2`, as R03-G09-01).
6. The reference regression in two chunks, the script tests on their own, `docs`, and the catalog check last.

Deterministic fixture format: small levels built in Swift inside the tests from the R03-G09-01 fixtures and
counterexample levels (`r03-g09-fx-small`, `r03-g09-cx-single-lens`, `r03-g09-cx-two-modes`, `r03-g09-cx-long-petal`,
`r03-g09-cx-swept-shard`) and from `PolarWaveglassLevel`'s initializer, at most 4,096 settings each. The brute force
runs over every domain index vector through `setting(_:values:)` with `physicalJudge` only. Values are pinned by the
RECORD rule: predicted, two agreeing host runs, then pinned.

Device automation prepared but disabled: none, since this is pure logic.

## Parallel work and ownership

| Agent | Files | Hands over |
|---|---|---|
| D | `RingTurns.swift` (additive), `RingTurnsTests.swift` (additive) | the two lifted helpers |
| A | `PolarWaveglassPuzzle.swift` (additive edit), `PolarWaveglassSolver.swift` | board rule and solver |
| B | `PolarWaveglassReplay.swift`, `PolarWaveglassReplayTests.swift` | replay, checkers, certify agreement |
| C | `PolarWaveglassSolverTests.swift` | brute force, pruning = plain, budget, counterexamples |

One writer per file. Agents draft in scratchpad copies and never build or commit; A, B and C write against the
contract (A uses D's signatures). The lead installs, builds, pins, ticks and commits, and writes the documents.

## Pre-mortem: wave mathematics visual complexity

*Failure imagined:* the curriculum ships an iris presented as having one solving setting that has two, a disk marked
impossible that a player solves, or a witness that a player cannot finish within the move budget.

*Causes guarded against:*

- Step counts without wrap (a twist 23 → 0 counted as 23 steps): costs come from `RingTurns.distance`, are compared
  with `dialSteps` and with `PuzzleValidator`'s breadth-first shortest path on at least 5 levels.
- Crest positions taken for crest radii (counterexample 2): the brute force uses `physicalJudge`, which checks the
  windows, and the board of `r03-g09-cx-long-petal` must not be `trivial`.
- Spoke radii taken for the swept segment (counterexample 3): the judgement uses the swept interval, and
  `r03-g09-cx-swept-shard` must be `unsolvable`.
- A careless window bound or a budget cut taken as proof: pruning equals plain enumeration on every small level;
  `undecided` is distinct; the checker refuses a gap.
- A solver and checker sharing a bug: the checker judges dead ends with `violates` per named constraint, not with
  `firstViolation`'s first index, and the brute force uses only `physicalJudge`.
- Visual complexity in later gates (interference heightfields, Fourier curve meshes, emissive glass): the truth is
  integer radii on 24 spokes; the renderer of R03-G09-04 only portrays them, and no shading, mesh resolution or bloom
  animation can change a verdict.

*Residual risk:* a level whose certificate exceeds 65,536 entries carries no proof, so R03-G09-03 must keep curriculum
levels under the limit.

## Rollback

Revert the commits. The puzzle edit and the ring helpers only add functions, so the rim's bytes (the R03-G09-01
judgement digest and readout hash) and every earlier game are unchanged.

## Complexity Tracking

None.
