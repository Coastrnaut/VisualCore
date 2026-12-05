# Implementation Plan: R03-G06-02 — Gradient Locksmith: deterministic solver, proof and replay

**Branch**: `r03-g06-02-deterministic-solver-proof-and-repl` (spec directory only; work on `main`) |
**Date**: 2026-12-05 | **Spec**: [spec.md](spec.md)

## Summary

This feature adds one shared, game-free piece to VisualCoreSimulation and three game pieces to `GradientLocksmithCore`
(R03-G06-01). It reuses the shared search, certificate, chain and ring arithmetic unchanged, and the lock's own prefix
judgement (built at R03-G06-01 for exactly this search).

- **`PuzzleReplay` (shared).** Two pieces that every earlier round-three solver wrote privately:
  - `digest(from:actions:apply:fingerprint:)`: the `FingerprintChain` digest of a play's fingerprint before the first
    action and after each one;
  - `replayed(_:moves:from:)`: the state a `PuzzleRules` reaches by a list of moves, nil at the first move it does not
    list or does not accept.
  Gradient Locksmith uses it; the five earlier games keep their copies (owner reuse ruling of 2026-12-03, applied to
  new code; changing sealed games belongs to the next gate that touches each).
- **Board rule (game).** `GradientLocksmithPuzzle.isBoard(_:)`: the offsets a player can reach (fixed wheels at their
  start, geared wheels where their root puts them). Additive; no existing behaviour changes.
- **`GradientLocksmithSolver` (game).** Its variables are the free wheels in wheel order, each valued by its final
  offset 0 … S − 1. Its dead ends come from `GradientLocksmithLock.firstViolation` on `prefixOffsets`, through
  `ProductSearch`. Every solution is costed by the ring distance from the start (`RingTurns.distance`), then changed
  wheels, then lexicographic order. The solver then builds the witness (wheel by wheel, the shorter way round by
  `RingTurns.plan`), the contrast and the result.
- **`GradientLocksmithReplay` (game).** The replay digest over `PuzzleReplay.digest`, the witness-to-action
  conversion, a witness checker built on `PuzzleReplay.replayed` and the public play, a certificate checker with its
  own depth computation judged by `GradientLocksmithLock.judge`, and the R03-F07 parts.

Audit: research.md §0.

## Technical Context

- **Language/Version:** Swift 6 (strict concurrency; pure value types, `Sendable`).
- **Dependencies:**
  - R03-G06-01's Core: `GradientLocksmithLevel`, `GradientLocksmithLock`, `GradientLocksmithPlay` and
    `GradientLocksmithPuzzle`;
  - `ProductSearch`, `RefutationChecker`, `FingerprintChain`, `PuzzleRules`, `PuzzleValidator` and the new
    `PuzzleReplay` (VisualCoreSimulation);
  - `RingTurns`, `DriveTree` and `StableHash` (VisualCoreMath).
  `GradientLocksmithCore` already depends on both modules, so `Package.swift` is unchanged.
- **Storage:** none. Witnesses and certificates are values, and R03-G06-03 stores them.
- **Host testing:**
  - `swift test --package-path Packages/VisualCore --filter PuzzleReplayTests`;
  - `swift test --package-path Packages/ExperiencesRound03 --filter GradientLocksmithCoreTests`.
- **Simulator testing:** `python3 scripts/xcodebuild_package.py --package Packages/ExperiencesRound03 --scheme
  ExperiencesRound03-Package --destination sim-27.2|sim-26.5 --action test --only-testing GradientLocksmithCoreTests`,
  and `--package Packages/VisualCore --scheme VisualCore-Package --only-testing VisualCoreSimulationTests/
  PuzzleReplayTests`.
- **XcodeGen target links:** none. The app links Gradient Locksmith only at its integration gate X-R03-G06.
- **Target platforms:** iOS 26+, with a macOS 15 host.
- **Performance goals:** each test class takes under 30 s on the host (measured, not asserted on CI). Work is counted
  in nodes and never timed. A full search visits at most 1 + 12 + … + 12⁵ = 271,453 nodes, each one prefix judgement
  of O(pins + W · S) ≤ 60 + 72 integer steps.
- **Memory budget:** the search keeps one prefix (at most 5 Int), the best value vector and the certificate. The
  certificate holds at most 65,536 entries of at most 5 Int, about 3 MiB in the worst case and a few KiB at fixture
  sizes. The decision-depth table has at most 60 + 5 · 12 = 120 entries.
- **Constraints:** deterministic, with no clock and no random source. No existing behaviour or pin changes.
- **Scale/Scope:**
  - 1 shared source file and 1 shared test file;
  - 2 game source files, 1 additive edit to the puzzle, and 2 game test files (solver, replay);
  - the API baseline, the VisualCore README, the README and the testing doc.

## Constitution Check

| Principle | Check | Result |
|---|---|---|
| I Proven renderer only | No rendering. | PASS |
| II App-neutral public API | `PuzzleReplay` names no game; baseline updated. | PASS |
| II-a Preserve the reference | Untouched; the reference regression runs in two chunks. | PASS |
| III GPU lifecycle and threads | Pure values; closures are non-escaping. | PASS |
| IV Host-testable, test-first | Brute force, decomposition = judge, tampered certificates written first. | PASS |
| V Implementation before devices | No device items. | PASS |
| VI Evidence over assertion | Witness replay, brute force, certificates, digest pinned on 3 platforms. | PASS |
| VII Native, accessible UI | No UI. | PASS |
| VIII Public APIs, privacy | Pure Swift. | PASS |
| IX Bounded untrusted input | Budget and start boards validated with typed errors before work. | PASS |
| X Licensing and provenance | Original; backtracking with refutation is textbook search. | PASS |
| XI One app | No target or scheme. | PASS |
| XII One purchase, no advertising | Unaffected. | PASS |
| XIII Code-driven visuals | No visuals. | PASS |

The post-design re-check is unchanged: every principle passes.

## Architecture and flow

```text
VisualCoreSimulation (shared, game-free)
  PuzzleReplay.digest(from:actions:apply:fingerprint:) -> String   FingerprintChain over start + each action
  PuzzleReplay.replayed(_:moves:from:) -> State?                    listed by moves(in:) and accepted by apply
  ProductSearch.run · RefutationChecker.verify · FingerprintChain   (R03-G03-02, unchanged)

VisualCoreMath (unchanged)
  RingTurns.distance(from:to:count:) · RingTurns.plan(from:to:count:)

GradientLocksmithCore
  GradientLocksmithPuzzle.isBoard(offsets)       (additive edit)   == prefixOffsets(level, free: its free offsets)
  GradientLocksmithSolver.solve(level, start, budget)  validate → LockSolverError r3-g06.solver
    variables = level.freeWheels in wheel order, domain S each                         [clarification 1]
    constraints = pins 0 … P−1, seam places P + s·S + p                                [clarification 2]
    depth(seam s) = |{free wheels ≤ s + 1}|
    violated(prefix) = firstViolation(prefixOffsets(prefix), throughWheel: k)?.constraint   [second pass 1]
    onSolution: (Σ RingTurns.distance, changed, values) → keep the minimum
    witness turns: free wheel by free wheel, RingTurns.plan's delta, count times
    → trivial | solved(witness, contrast, counts, certificate) | unsolvable | undecided
  GradientLocksmithReplay
    digest(level, actions) = PuzzleReplay.digest(GradientLocksmithPlay(level), apply, state.fingerprint)
    actions(for:) · verify(level, witness)
    verifyCertificate(level, certificate) (own depth computation, judge-based) · pipelineParts(witness)
```

The package dependency graph is unchanged: `GradientLocksmithCore` → VisualCoreMath, VisualCoreSimulation;
`VisualCoreSimulation` → VisualCoreMath. There is no context lifecycle, because nothing uses GL. CPU renderer
isolation: the solver reads only integer offsets, never render state.

## Public API (contract)

See [contracts/gradient-locksmith-solver.md](contracts/gradient-locksmith-solver.md); the data is in
[data-model.md](data-model.md).

## Project Structure

```text
Packages/VisualCore/Sources/VisualCoreSimulation/PuzzleReplay.swift                               new (agent A)
Packages/VisualCore/Tests/VisualCoreSimulationTests/PuzzleReplayTests.swift                       new (agent A)
Packages/ExperiencesRound03/GradientLocksmith/Core/GradientLocksmithPuzzle.swift                  edit (agent B)
Packages/ExperiencesRound03/GradientLocksmith/Core/GradientLocksmithSolver.swift                  new (agent B)
Packages/ExperiencesRound03/GradientLocksmith/Core/GradientLocksmithReplay.swift                  new (agent C)
Packages/ExperiencesRound03/GradientLocksmith/CoreTests/GradientLocksmithReplayTests.swift        new (agent C)
Packages/ExperiencesRound03/GradientLocksmith/CoreTests/GradientLocksmithSolverTests.swift        new (agent D)
docs/api/visualcore-public-api.txt, Packages/VisualCore/README.md, README.md, docs/automatedtesting.md   lead
```

The committed `GradientLocksmithPuzzleTests.swift` and its pins are not touched; `isBoard` is tested in the solver
tests. Gradient Locksmith has no package manifest yet, so none is rewritten.

## Fail-closed paths and numeric stability

- **Request validation:** a budget outside 1 … 100,000,000 is refused with `LockSolverError.budget` (`r3-g06.solver`)
  before any work, then a start that is not a board of the level (`GradientLocksmithPuzzle.isBoard`) with
  `start("board")`.
- **Shared validation:** `ProductSearchError` and `RefutationError` keep their `vc.search.*` and `vc.refutation.*`
  codes. A level never has more than 5 variables, far below the 64-variable limit, and a domain never exceeds 12.
- **Budget:** counted per node. Past it the outcome is unfinished, and the game reports `undecided(work:)`.
- **Integers:** offsets stay in 0 … S − 1 (`RingTurns` and `DriveTree.turned` reduce them); turn counts are at most
  5 · 6 = 30; counts are at most 12⁵ and never saturate. `PuzzleReplay.digest` hashes 64-character fingerprints only.
- **Witness re-check:** the target is re-judged by `GradientLocksmithPuzzle.isSolved`. A contradiction with the
  search would be reported as `undecided`, never as a wrong witness, and the decomposition-equals-judge tests prove
  that this never happens.

## Compile and test plan

1. Host:
   - `PuzzleReplayTests` → `host-sim`;
   - GradientLocksmithCoreTests → `host-core` (then `-r2` …).
2. Simulators: `core-27` and `core-26` (GradientLocksmithCoreTests) and `sim-27` and `sim-26` (PuzzleReplayTests),
   run as parallel runtime pairs.
3. The API baseline (`api`), the documented-API check (`documented-api`) and the VisualCore host baseline
   (`baseline-host`).
4. CI: `round03-host-tests` runs the whole package and the VisualCore job runs its package (`ci-local`).
5. The reference regression in two chunks, the script tests on their own, `docs`, and the catalog check last.

Deterministic fixture format: small levels built in Swift inside the tests, from the R03-G06-01 fixtures and
counterexample levels and `GradientLocksmithLevel`'s initializer, at most 4,096 settings each. A brute force runs
over all settings (every free-wheel value vector through `prefixOffsets`) with the public judge. Values are pinned by
the RECORD rule: two agreeing host runs, then pinned.

Device automation prepared but disabled: none, since this is pure logic.

## Parallel work and ownership

| Agent | Files | Hands over |
|---|---|---|
| A | `PuzzleReplay.swift` and its tests | the shared replay piece, checked on a toy play and toy rules |
| B | `GradientLocksmithPuzzle.swift` (additive edit), `GradientLocksmithSolver.swift` | board rule and solver |
| C | `GradientLocksmithReplay.swift`, `GradientLocksmithReplayTests.swift` | replay, checkers, certify |
| D | `GradientLocksmithSolverTests.swift` | decomposition, brute force, counterexamples |

One writer per file. Agents draft in scratchpad copies and never build or commit. B, C and D write against the
contract. The lead installs, builds, pins, ticks and commits, and writes the API baseline and the documents.

## Pre-mortem: chromatic logic complexity

*Failure imagined:* the curriculum ships a lock presented as having "one opening setting" that has two, or a lock
judged impossible that a player opens by turning a wheel the solver thought was geared.

*Causes guarded against:*

- Geared followers searched as free, or left at their start (counterexample 1). Brute force over reachable settings
  only, through `prefixOffsets`, and the witness is replayed through the puzzle contract.
- A seam judged before its outer wheel is set (counterexample 3). Early deciding equals plain enumeration on small
  levels, including gl-08-long-chain, whose outer wheels all follow wheel 1.
- The long way round (counterexample 2). The turn count equals `PuzzleValidator`'s breadth-first shortest path.
- A budget cut taken as proof, caught by `undecided` and the tiling check.
- A solver and checker sharing a bug. The checker computes the depths itself and judges with `judge`, not
  `firstViolation`; the brute force uses only the public puzzle contract.
- Hue confusion in the art (later gates): the solver's truth is integer offsets and hue indices; the renderer of
  R03-G06-04 only portrays them, and a palette or glyph error cannot change a verdict.

*Residual risk:* a level whose certificate exceeds 65,536 entries carries no proof, so R03-G06-03 must keep
curriculum levels under the limit.

## Rollback

Revert the commits. `PuzzleReplay` is additive, and the puzzle edit only adds a function, so the lock's bytes (the
R03-G06-01 judgement digest and readout hash) are unchanged.

## Complexity Tracking

None.
