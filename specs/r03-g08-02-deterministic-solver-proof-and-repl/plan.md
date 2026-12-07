# Implementation Plan: R03-G08-02 — Phase Prism: deterministic solver, proof and replay

**Branch**: `r03-g08-02-deterministic-solver-proof-and-repl` (spec directory only; work on `main`) | **Date**:
2026-12-06 | **Spec**: [spec.md](spec.md)

## Summary

Add the exact solver of Phase Prism to `PhasePrismCore`. It enumerates the adjustable harmonics and chamber phases in
odometer order through the shared `ProductSearch`, asks the crystal's light-cone judgement (`firstViolation`) at every
prefix, keeps the cheapest solution by turn count with the shared `CheapestSolution`, lists the witness turns from
`RingTurns.plan`, finds the contrast with the shared `PuzzleContrast` and returns the shared refutation certificate. A
replay file hashes play states through `PuzzleReplay` and re-checks witnesses and certificates from the public rules
only. Everything the solver needs already exists in VisualCore and in R03-G08-01, so this feature adds two game files
and one additive puzzle function, and no shared code.

Reuse audit (owner ruling of 2026-12-03): the earlier round-three solvers (Harmonic Helix, Ripple Clockwork, Prism
Symphony, Harmonic Archipelago, Color Alchemy Spires, Gradient Locksmith, Bessel Fountain) were read for loops this
solver would copy. The cheapest-solution keeper and the contrast search were lifted at R03-G07-02; the replay digest
loop at R03-G06-02; the search and certificate at R03-G03-02; the ring distance at R03-G04-02 and its wrap and step at
R03-G08-01. What remains per game is the mapping from the game's own variables and actions to these pieces (research
P5), which no second game can share.

## Technical Context

- **Language/Version:** Swift 6 (strict concurrency; pure value types, `Sendable`).
- **Dependencies:** R03-G08-01's Core (`PhasePrismLevel`, `PhasePrismCrystal`, `PhasePrismPlay`, `PhasePrismPuzzle`);
  `ProductSearch`, `RefutationChecker`, `FingerprintChain`, `CheapestSolution`, `PuzzleContrast`, `PuzzleReplay`,
  `PuzzleValidator` (VisualCoreSimulation); `RingTurns` (VisualCoreMath). `PhasePrismCore` already depends on both
  modules, so `Package.swift` is unchanged.
- **Storage:** none. Witnesses and certificates are values; R03-G08-03 stores them.
- **Host testing:** `swift test --package-path Packages/ExperiencesRound03 --filter PhasePrismCoreTests`.
- **Simulator testing:** `python3 scripts/xcodebuild_package.py --package Packages/ExperiencesRound03 --scheme
  ExperiencesRound03-Package --destination sim-27.2|sim-26.5 --action test --only-testing PhasePrismCoreTests`.
- **XcodeGen target links:** none. The app links Phase Prism only at its integration gate X-R03-G08.
- **Target platforms:** iOS 26+, with a macOS 15 host.
- **Performance goals:** each test class under 30 s on the host (measured, not asserted on CI); work counted in nodes,
  never timed. A full search visits 1 + Σ_k Π_{i ≤ k} d_i nodes; every domain holds at least 2 values and the product
  is at most 1,000,000, so the sum is below 1 + 1,000,000 · (1 + 1/2 + 1/4 + …) = 2,000,001, and the default budget
  of 4,000,000 always decides a legal level. Each node is one `firstViolation`: at most 3 packets · 8 layers ·
  (6 lanes + 24 chambers) coupler steps plus 8 beads and 12 traps per packet.
- **Memory budget:** one prefix (at most 11 Int), the cheapest vector, the cost table (at most 11 · 4 = 44 Int) and the
  certificate: at most 65,536 entries of at most 11 Int (about 6 MiB in the worst case, a few KiB at fixture sizes).
- **Constraints:** deterministic, no clock, no random source; no existing behaviour or pin changes.
- **Scale/Scope:** 2 game source files, 1 additive puzzle edit, 2 game test files; README and testing doc.

## Constitution Check

| Principle | Check | Result |
|---|---|---|
| I Proven renderer only | No rendering. | PASS |
| II App-neutral public API | No shared change; game API only. | PASS |
| II-a Preserve the reference | Untouched; the reference regression runs in two chunks. | PASS |
| III GPU lifecycle and threads | Pure values; closures are non-escaping. | PASS |
| IV Host-testable, test-first | Brute force, pruning = plain and tampered certificates written first. | PASS |
| V Implementation before devices | No device items. | PASS |
| VI Evidence over assertion | Witness replay, brute force, certificates, digest pinned on 3 platforms. | PASS |
| VII Native, accessible UI | No UI. | PASS |
| VIII Public APIs, privacy | Pure Swift. | PASS |
| IX Bounded untrusted input | Budget and start boards validated with typed errors before work. | PASS |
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
VisualCoreMath (unchanged)
  RingTurns.distance · RingTurns.plan

PhasePrismCore
  PhasePrismPuzzle.isBoard(setting)                    (additive edit)   clarification 8
  PhasePrismSolver.solve(level, start, budget)         validate → PrismSolverError r3-g08.solver (budget first)
    variables = PhasePrismCrystal.variables(level); sizes = domain(level, v).count
    violated(prefix) = PhasePrismCrystal.firstViolation(level, prefix: prefix)          [clarify session 2, Q1]
    costs[p][v] = RingTurns.distance(from: startIndex[p], to: v, count: sizes[p])        [Q2]
    onSolution: CheapestSolution.record
    target = setting(level, values: best); moves = per variable RingTurns.plan (+1 tie)  [clarification 4]
    contrast = PuzzleContrast.first(PhasePrismPuzzle(level:), from: target) { physicalJudge ≠ solved ? it : nil }
    → trivial | solved(witness) | unsolvable(work, certificate) | undecided(work)
  PhasePrismReplay
    digest(level, actions) = PuzzleReplay.digest(PhasePrismPlay(level:), apply, state.fingerprint)
    actions(for:) · verify(level, witness) · verifyCertificate(level, certificate) · pipelineParts(witness)
```

Package dependency graph unchanged: `PhasePrismCore` → VisualCoreMath, VisualCoreSimulation; `VisualCoreSimulation` →
VisualCoreMath. No context lifecycle (no GL). CPU renderer isolation: the solver reads integer settings and the
crystal's exact judgement only, never render state.

## Public API (contract)

See [contracts/phase-prism-solver.md](contracts/phase-prism-solver.md); the data is in [data-model.md](data-model.md).

## Project Structure

```text
Packages/ExperiencesRound03/PhasePrism/Core/PhasePrismPuzzle.swift                    edit (agent A)
Packages/ExperiencesRound03/PhasePrism/Core/PhasePrismSolver.swift                    new (agent A)
Packages/ExperiencesRound03/PhasePrism/Core/PhasePrismReplay.swift                    new (agent B)
Packages/ExperiencesRound03/PhasePrism/CoreTests/PhasePrismReplayTests.swift          new (agent B)
Packages/ExperiencesRound03/PhasePrism/CoreTests/PhasePrismSolverTests.swift          new (agent C)
README.md, docs/automatedtesting.md                                                   lead
```

The committed `PhasePrismPuzzleTests.swift` and its pins are not touched; `isBoard` is tested in the solver tests.

## Fail-closed paths and numeric stability

- **Request validation:** a budget outside 1 … 100,000,000 → `PrismSolverError.budget` (`r3-g08.solver`) before any
  work; then a start that is not a board (`PhasePrismPuzzle.isBoard`) → `.start("board")`.
- **Shared validation:** `ProductSearchError` and `RefutationError` keep their `vc.search.*` and `vc.refutation.*`
  codes. A level has at most 11 variables (8 adjustable chambers, 3 packets), below the 64-variable limit, and a
  domain has at most 4 values. `CheapestSolution.record` refuses a malformed vector with a false result; the game never
  passes one.
- **Budget:** counted per node; past it the outcome is unfinished and the game reports `undecided(work:)`.
- **Integers:** intensities are numerators over 4^layer ≤ 65,536 (R03-G08-01); turn counts are at most 8 · 2 + 3 · 2
  = 22; costs per value at most 2; counts at most 1,000,000, never saturating. `PuzzleReplay.digest` hashes
  64-character fingerprints only.
- **Witness re-check:** the target is re-judged by `firstViolation` of the full setting and by `physicalJudge`; a
  contradiction with the search would be reported as `undecided`, never as a wrong witness, and the brute-force and
  pruning-equals-plain tests prove it never happens.

## Compile and test plan

1. Host: `PhasePrismCoreTests` → `host-core` (then `-r2` …).
2. Simulators: `core-27` and `core-26`, run as a parallel runtime pair.
3. The VisualCore host baseline (`baseline-host`, sources unchanged: the R03-G08-01 run on this commit's VisualCore
   tree is reused if the tree is unchanged) and `documented-api` for the game files.
4. CI mirror: half b of the round-three host tests (`ci-mirror`).
5. The reference regression in two chunks, the script tests on their own, `docs`, and the catalog check last.

Deterministic fixture format: small levels built in Swift inside the tests from the R03-G08-01 fixtures and
counterexample levels (`r03-g08-fx-small`, `r03-g08-cx-one-harmonic`, its `-b` variant, `r03-g08-cx-recombine`) and
from `PhasePrismLevel`'s initializer, at most 4,096 settings each. The brute force runs over every domain index vector
through `setting(_:values:)` with `physicalJudge` only. Values are pinned by the RECORD rule: predicted, two agreeing
host runs, then pinned.

Device automation prepared but disabled: none, since this is pure logic.

## Parallel work and ownership

| Agent | Files | Hands over |
|---|---|---|
| A | `PhasePrismPuzzle.swift` (additive edit), `PhasePrismSolver.swift` | board rule and solver |
| B | `PhasePrismReplay.swift`, `PhasePrismReplayTests.swift` | replay, checkers, certify agreement |
| C | `PhasePrismSolverTests.swift` | brute force, pruning = plain, budget, counterexamples |

One writer per file. Agents draft in scratchpad copies and never build or commit; B and C write against the contract.
The lead installs, builds, pins, ticks and commits, and writes the documents.

## Pre-mortem: wave mathematics visual complexity

*Failure imagined:* the curriculum ships a crystal presented as having one solving setting that has two, a crystal
marked impossible that a player solves, or a witness that a player cannot finish within the move budget.

*Causes guarded against:*

- Turn counts without wrap (a phase 3 → 0 counted as 3 turns): costs come from `RingTurns.distance`, are compared
  with `dialSteps` and with `PuzzleValidator`'s breadth-first shortest path on at least 5 levels.
- Traps forgotten (counterexample 2): the brute force uses `physicalJudge`, which checks traps, and
  `r03-g08-cx-recombine` must not be `trivial`.
- Half intensity taken as delivery (counterexample 3): the judgement is exact (numerator equals denominator).
- A careless cone bound or a budget cut taken as proof: pruning equals plain enumeration on every small level;
  `undecided` is distinct; the checker refuses a gap.
- A solver and checker sharing a bug: the checker judges dead ends with `violates` per named packet, not with
  `firstViolation`'s first index, and the brute force uses only `physicalJudge`.
- Visual complexity in later gates (interference heightfields, Fourier meshes, emissive glow): the truth is integer
  phases and exact intensity numerators; the renderer of R03-G08-04 only portrays them, and no shading, mesh
  resolution or animation phase can change a verdict.

*Residual risk:* a level whose certificate exceeds 65,536 entries carries no proof, so R03-G08-03 must keep curriculum
levels under the limit.

## Rollback

Revert the commits. The puzzle edit only adds a function, so the crystal's bytes (the R03-G08-01 judgement digest and
readout hash) are unchanged.

## Complexity Tracking

None.
