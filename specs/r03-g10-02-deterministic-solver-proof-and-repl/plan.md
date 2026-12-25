# Implementation Plan: R03-G10-02 — Standing Wave Garden: deterministic solver, proof and replay

**Branch**: `r03-g10-02-deterministic-solver-proof-and-repl` (spec directory only; work on `main`) | **Date**:
2026-12-24 | **Spec**: [spec.md](spec.md)

## Summary

Add the exact solver of Standing Wave Garden to `StandingWaveGardenCore`. It enumerates the adjustable bed modes and
wall positions in odometer order through the shared `ProductSearch`, asks the field's prefix judgement
(`firstViolation`) at every prefix, keeps the cheapest solution by step count with the shared `CheapestSolution`,
lists the witness steps (modes by ring plans, walls along their line), finds the contrast with the shared
`PuzzleContrast` and returns the shared refutation certificate. A replay file hashes play states through
`PuzzleReplay` and re-checks witnesses and certificates from the public rules only.

Reuse audit (owner ruling of 2026-12-03): the keeper and contrast search were lifted at R03-G07-02, the replay loop at
R03-G06-02, the search and certificate at R03-G03-02, the ring distance and plan at R03-G04-02 and the ring cost rows
and step expansion at R03-G09-02. What no shared piece covers is a dial that stops at its ends: the walls. Its cost
(|i − start|) and steps (all +1 or all −1) are game-free, so this feature adds `wraps:` overloads of
`RingTurns.costRows` and `RingTurns.steps` (clarify session Q1, research W1) and uses them; the ring forms and every
earlier solver stay unchanged. What remains per game is the mapping from the game's own variables and actions to these
pieces (research W5).

## Technical Context

- **Language/Version:** Swift 6 (strict concurrency; pure value types, `Sendable`).
- **Dependencies:** R03-G10-01's Core (`StandingWaveGardenLevel`, `StandingWaveGardenField`, `StandingWaveGardenPlay`,
  `StandingWaveGardenPuzzle`); `ProductSearch`, `RefutationChecker`, `FingerprintChain`, `CheapestSolution`,
  `PuzzleContrast`, `PuzzleReplay`, `PuzzleValidator` (VisualCoreSimulation); `RingTurns` (VisualCoreMath).
  `StandingWaveGardenCore` already depends on both modules (`Packages/ExperiencesRound03/Package.swift`), so the
  manifest is unchanged.
- **Storage:** none. Witnesses and certificates are values; R03-G10-03 stores them.
- **Host testing:** `swift test --package-path Packages/ExperiencesRound03 --filter StandingWaveGardenCoreTests`;
  `swift test --package-path Packages/VisualCore --filter RingTurns`.
- **Simulator testing:** `python3 scripts/xcodebuild_package.py --package Packages/ExperiencesRound03 --scheme
  ExperiencesRound03-Package --destination sim-27.2|sim-26.5 --action test --only-testing
  StandingWaveGardenCoreTests`, and for `Packages/VisualCore` (`VisualCore-Package`) with `--only-testing
  VisualCoreMathTests/RingTurnsTests --only-testing VisualCoreMathTests/RingTurnsLinesTests`.
- **XcodeGen target links:** none. The app links Standing Wave Garden only at its integration gate X-R03-G10.
- **Target platforms:** iOS 26+, with a macOS 15 host.
- **Performance goals:** each test class under 30 s on the host (measured, not asserted on CI); work counted in nodes,
  never timed. A full search visits 1 + Σ_k Π_{i ≤ k} d_i nodes; every adjustable list holds at least 2 values
  (`isAdjustable`) and the product is at most `maxSettings` 1,000,000, so the sum is below 2,000,001 and the default
  budget of 4,000,000 always decides a legal level. Each node is one `firstViolation`: at most 12 seeds and 12 thorns
  over at most 5 beds.
- **Memory budget:** one prefix (at most 9 Int: 4 walls and 5 beds), the cheapest vector, the cost table (Σ list sizes:
  at most 5 · 6 modes plus the allowed wall positions, under 1 KiB) and the certificate: at most 65,536 entries of at
  most 9 Int (about 5 MiB in the worst case, a few KiB at fixture sizes).
- **Constraints:** deterministic, no clock, no random source; no existing behaviour or pin changes.
- **Scale/Scope:** 1 shared edit (2 overloads) with 1 new test file and baseline lines, 2 game source files, 1 additive
  puzzle edit, 2 game test files; README, the VisualCore README and the testing doc.

## Constitution Check

| Principle | Check | Result |
|---|---|---|
| I Proven renderer only | No rendering. | PASS |
| II App-neutral public API | Two game-free overloads in VisualCoreMath, documented, with baseline lines. | PASS |
| II-a Preserve the reference | Untouched; the reference regression runs in two chunks. | PASS |
| III GPU lifecycle and threads | Pure values; closures are non-escaping. | PASS |
| IV Host-testable, test-first | Overloads equal the ring forms and a line loop; brute force; tampered certificates. | PASS |
| V Implementation before devices | No device items. | PASS |
| VI Evidence over assertion | Witness replay, brute force, certificates, digest pinned on 3 platforms. | PASS |
| VII Native, accessible UI | No UI. | PASS |
| VIII Public APIs, privacy | Pure Swift. | PASS |
| IX Bounded untrusted input | Budget and start boards validated with typed errors; overloads return nil on bad shapes. | PASS |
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
  RingTurns.distance · plan · wrapped · stepped · costRows(from:sizes:) · steps(from:to:sizes:)   (unchanged)
  RingTurns.costRows(from:sizes:wraps:) · RingTurns.steps(from:to:sizes:wraps:)                    (new, research W1)

StandingWaveGardenCore
  StandingWaveGardenPuzzle.isBoard(setting)          (additive) = dialSteps(level, level.startSetting, setting) != nil
  StandingWaveGardenSolver.solve(level, start, budget)   validate → GardenSolverError r3-g10.solver (budget first)
    variables = StandingWaveGardenField.variables(level); sizes = domain(level, v).count
    wraps[v] = v is a bed mode; startIndex[v] = domain(level, v).firstIndex(of: value of v in start)
    violated(prefix) = StandingWaveGardenField.firstViolation(level, prefix: prefix)
    costs = RingTurns.costRows(from: startIndex, sizes:, wraps:); onSolution: CheapestSolution.record
    target = setting(level, values: best); moves = RingTurns.steps(from: startIndex, to: best, sizes:, wraps:)
    contrast = PuzzleContrast.first(Puzzle(level:), from: target) { physicalJudge ≠ solved ? it : nil }
    → trivial | solved(witness) | unsolvable(work, certificate) | undecided(work)
  StandingWaveGardenReplay
    digest(level, actions) = PuzzleReplay.digest(StandingWaveGardenPlay(level:), apply, play.fingerprint)
    actions(for:) · verify(level, witness) · verifyCertificate(level, certificate) · pipelineParts(witness)
```

Package dependency graph unchanged: `StandingWaveGardenCore` → VisualCoreMath, VisualCoreSimulation;
`VisualCoreSimulation` → VisualCoreMath. No context lifecycle (no GL). CPU renderer isolation: the solver reads
integer settings and the field's exact judgement only, never render state.

## Public API (contract)

See [contracts/standing-wave-garden-solver.md](contracts/standing-wave-garden-solver.md); the data is in
[data-model.md](data-model.md).

## Project Structure

```text
Packages/VisualCore/Sources/VisualCoreMath/RingTurns.swift                                edit (agent D)
Packages/VisualCore/Tests/VisualCoreMathTests/RingTurnsLinesTests.swift                   new (agent D)
Packages/ExperiencesRound03/StandingWaveGarden/Core/StandingWaveGardenPuzzle.swift        edit (agent A)
Packages/ExperiencesRound03/StandingWaveGarden/Core/StandingWaveGardenSolver.swift        new (agent A)
Packages/ExperiencesRound03/StandingWaveGarden/Core/StandingWaveGardenReplay.swift        new (agent B)
Packages/ExperiencesRound03/StandingWaveGarden/CoreTests/StandingWaveGardenReplayTests.swift  new (agent B)
Packages/ExperiencesRound03/StandingWaveGarden/CoreTests/StandingWaveGardenSolverTests.swift  new (agent C)
docs/api/visualcore-public-api.txt, Packages/VisualCore/README.md                         lead
README.md, docs/automatedtesting.md                                                       lead
```

The committed R03-G10-01 test files and their pins are not touched; `isBoard` is tested in the solver tests. The
existing `RingTurnsTests.swift` is not touched; the overloads are tested in their own new file.

## Fail-closed paths and numeric stability

- **Request validation:** a budget outside 1 … 100,000,000 → `GardenSolverError.budget` (`r3-g10.solver`) before any
  work; then a start that is not a board (`StandingWaveGardenPuzzle.isBoard`) → `.start("board")`.
- **Shared overloads:** return nil when the lists differ in length, a size is below 1 or an index lies outside
  0 ..< size; they never trap. The solver passes only board indices, so nil never reaches it (if it did, the result
  is `undecided(work: 0)`, never a trap).
- **Shared validation:** `ProductSearchError` and `RefutationError` keep their `vc.search.*` and `vc.refutation.*`
  codes. A level has at most 9 variables (below the 64-variable limit). A refusal of `ProductSearch.run` other than
  its budget refusal maps to `.undecided(work: 0)` (the R03-G09-02 convergence amendment); a budget refusal throws
  `GardenSolverError.budget(budget)`.
- **Budget:** counted per node; past it the outcome is unfinished and the game reports `undecided(work:)`.
- **Integers:** heights lie in −64 … 64 (amplitude ≤ 4 · table scale 16); step counts at most 5 · 3 plus the wall list
  lengths; counts at most 1,000,000, never saturating. `PuzzleReplay.digest` hashes 64-character fingerprints only.
- **Witness re-check:** the target is re-judged by `firstViolation` of the full setting and by `physicalJudge`; a
  contradiction would be reported as `undecided`, never as a wrong witness, and the brute-force and
  pruning-equals-plain tests prove it never happens.

## Compile and test plan

1. VisualCore host: `RingTurns` filter → `host-ring`; the full VisualCore host baseline `baseline-host`; `api` (the
   public API check after `--update`); `math-27` and `math-26` on the simulators.
2. Game host: `StandingWaveGardenCoreTests` → `host-core` (then `-2` …).
3. Game simulators: `core-27` and `core-26`, run as a parallel runtime pair.
4. `documented-api` for the new and edited files.
5. CI mirror: the round-three host-test half that holds Standing Wave Garden (as R03-G10-01).
6. The reference regression in two chunks, the script tests on their own, `docs`, and the catalog check last.

Deterministic fixture format: small levels built in Swift inside the tests from the R03-G10-01 fixtures
(`GardenFixtures`: `r03-g10-fx-small`, `r03-g10-cx-one-mode`, `-tuned`, `r03-g10-cx-thorn` and the six `swg-*`
levels) and from `StandingWaveGardenLevel`'s initializer, at most 4,096 settings each (`swg-four`, 118,098 settings,
runs only in the solver's own budget and verdict tests). The brute force runs over every domain index vector through
`setting(_:values:)` with `physicalJudge` only. Values are pinned by the RECORD rule: predicted (the independent model
of 2026-12-24), two agreeing host runs, then pinned.

Device automation prepared but disabled: none, since this is pure logic.

## Parallel work and ownership

| Agent | Files | Hands over |
|---|---|---|
| D | `RingTurns.swift` (additive), `RingTurnsLinesTests.swift` (new) | the two `wraps:` overloads |
| A | `StandingWaveGardenPuzzle.swift` (additive edit), `StandingWaveGardenSolver.swift` | board rule and solver |
| B | `StandingWaveGardenReplay.swift`, `StandingWaveGardenReplayTests.swift` | replay, checkers, certify agreement |
| C | `StandingWaveGardenSolverTests.swift` | brute force, pruning = plain, budget, counterexamples |

One writer per file. Agents draft in scratchpad copies and never build or commit; A, B and C write against the
contract (A uses D's signatures). The lead installs, builds, pins, ticks and commits, and writes the documents.

## Pre-mortem: wave mathematics visual complexity

*Failure imagined:* the curriculum ships a garden presented as having one solving setting that has two, a garden
marked impossible that a player solves, or a witness that a player cannot finish because a wall would have to step
past its end.

*Causes guarded against:*

- Walls counted as rings (counterexample 2): wall costs come from the line form, are compared with `dialSteps` and
  with `PuzzleValidator`'s breadth-first shortest path, and the both-ends start must give 6 steps, not 5.
- Mode steps without wrap (mode 3 → 1 on the list 1, 2, 3 counted as 2): mode costs come from the ring form and the
  fx-small witness's `bed0.mode −1` step is pinned.
- Final heights taken for the swept rise (counterexample 3): the judgement uses the swept interval, and
  `r03-g10-cx-thorn` must be `unsolvable`.
- A careless prefix judgement or a budget cut taken as proof: pruning equals plain enumeration on every small level;
  `undecided` is distinct; the checker refuses a gap.
- A solver and checker sharing a bug: the checker judges dead ends with `violates` per named constraint, not with
  `firstViolation`'s first index, and the brute force uses only `physicalJudge`.
- Visual complexity in later gates (rippling membrane meshes, crest lines, emissive colour): the truth is integer
  heights from a 48-entry sine table; the renderer of R03-G10-04 only portrays them, and no mesh resolution, shading
  or animation can change a verdict.

*Residual risk:* a level whose certificate exceeds 65,536 entries carries no proof, so R03-G10-03 must keep curriculum
levels under the limit.

## Rollback

Revert the commits. The puzzle edit and the overloads only add functions, so the field's bytes (the R03-G10-01
judgement digest and readout hash) and every earlier game are unchanged.

## Complexity Tracking

None.
