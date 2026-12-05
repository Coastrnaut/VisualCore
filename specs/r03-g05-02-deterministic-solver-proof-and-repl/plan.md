# Implementation Plan: R03-G05-02 — Color Alchemy Spires: deterministic solver, proof and replay

**Branch**: `r03-g05-02-deterministic-solver-proof-and-repl` (spec directory only; work on `main`) |
**Date**: 2026-12-04 | **Spec**: [spec.md](spec.md)

## Summary

This feature adds one shared, game-free piece to VisualCoreMath and three game pieces to `ColorAlchemySpiresCore`
(R03-G05-01), reusing the shared search, certificate and chain of R03-G03-02 unchanged.

- **`BoundedStacks` (shared).** The number of stacks of 0 … H symbols over an alphabet of k, the stack at a rank and
  the rank of a stack (shorter first, then lexicographic from the bottom), and the push/pop edit between two stacks
  (pop to the common bottom part, then push). The solver uses it for its values and its move plan (owner reuse ruling
  of 2026-12-03). `RingTurns` does not apply: a spire is not a ring.
- **Field evaluators (game).** `ColorAlchemySpiresField.trayHolds`, `beamHolds` and `pairHolds` evaluate one
  constraint through the judge's own code (`trayLeft`, `trace`, the private `disc`). The judge's behaviour and every
  R03-G05-01 pin stay.
- **`ColorAlchemySpiresSolver` (game).** Its variables are the plinths in row-major order, each valued by a rank of
  `BoundedStacks`. Its constraints are the tray kinds (checked at every depth from 1), then the beams, then the grid's
  neighbour pairs (each at its decision depth), through `ProductSearch`. Every solution is costed by move distance,
  then changed plinths, then lexicographic order. The solver then builds the witness (lifts, then places), the
  contrast and the result.
- **`ColorAlchemySpiresReplay` (game).** The replay digest over `FingerprintChain`, the witness-to-action conversion,
  a witness checker built on the public play and puzzle contract, a certificate checker with its own constraint and
  depth computation, and the R03-F07 parts.

Audit: research.md §0.

## Technical Context

- **Language/Version:** Swift 6 (strict concurrency; pure value types, `Sendable`).
- **Dependencies:**
  - R03-G05-01's Core: `ColorAlchemySpiresLevel`, `ColorAlchemySpiresField`, `ColorAlchemySpiresPlay` and
    `ColorAlchemySpiresPuzzle`;
  - `ProductSearch`, `RefutationChecker`, `FingerprintChain` and `PuzzleValidator` (VisualCoreSimulation);
  - `CellGrid`, `HueStep` and the new `BoundedStacks` (VisualCoreMath).
  `ColorAlchemySpiresCore` already depends on both modules, so `Package.swift` is unchanged.
- **Storage:** none. Witnesses and certificates are values, and R03-G05-03 stores them.
- **Host testing:**
  - `swift test --package-path Packages/VisualCore --filter VisualCoreMathTests`;
  - `swift test --package-path Packages/ExperiencesRound03 --filter ColorAlchemySpiresCoreTests`.
- **Simulator testing:** `python3 scripts/xcodebuild_package.py --package Packages/ExperiencesRound03 --scheme
  ExperiencesRound03-Package --destination sim-27.2|sim-26.5 --action test --only-testing ColorAlchemySpiresCoreTests`,
  and `--package Packages/VisualCore --scheme VisualCore-Package --only-testing VisualCoreMathTests`.
- **XcodeGen target links:** none. The app links Color Alchemy Spires only at its integration gate X-R03-G05.
- **Target platforms:** iOS 26+, with a macOS 15 host.
- **Performance goals:** each test class takes under 30 s on the host (measured, not asserted on CI). Work is counted
  in nodes and never timed. One full judgement costs a few hundred integer steps (12 beams × 6 cells + 60 pairs × 3
  heights).
- **Memory budget:** the search keeps one prefix (at most 36 Int), the best value vector and the certificate. The
  certificate holds at most 65,536 entries of at most 36 Int, under 19 MiB in the worst case and a few KiB at fixture
  sizes. The constraint table has at most 6 + 12 + 60 entries.
- **Constraints:** deterministic, with no clock and no random source. No existing behaviour or pin changes.
- **Scale/Scope:**
  - 1 shared source file and 1 shared test file;
  - 2 game source files and 3 game test files (constraints, solver, replay), plus 1 additive edit to the field;
  - the API baseline, the VisualCore README, the README and the testing doc.

## Constitution Check

| Principle | Check | Result |
|---|---|---|
| I Proven renderer only | No rendering. | PASS |
| II App-neutral public API | `BoundedStacks` names no game; baseline updated. | PASS |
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
VisualCoreMath (shared, game-free)
  BoundedStacks.count(alphabet:maxHeight:) -> Int?       1 + k + … + k^H, nil above 2⁶²
  BoundedStacks.stack(at:alphabet:maxHeight:) -> [Int]?  shorter first, then lexicographic from the bottom
  BoundedStacks.rank(of:alphabet:maxHeight:) -> Int?
  BoundedStacks.edit(from:to:) -> (pops, pushes)         pop to the common bottom part, then push the rest
  BoundedStacks.distance(from:to:) -> Int                pops + pushes.count

VisualCoreSimulation (R03-G03-02, unchanged)
  ProductSearch.run · RefutationChecker.verify · FingerprintChain

ColorAlchemySpiresCore
  ColorAlchemySpiresField (additive edit)
    trayHolds(level, kind:, stacks:)    trayLeft[kind] ≥ 0
    beamHolds(level, beam:, stacks:)    trace(...).last == target (the judge's arrival)
    pairHolds(level, pair:, stacks:)    no height where both cells hold the same kind (the judge's conflict test)
  ColorAlchemySpiresSolver.solve(level, start, budget)  validate → SpireSolverError r3-g05.solver
    variables = plinths in row-major order, domain BoundedStacks.count(kinds, heights)      [clarification 1]
    constraints = tray kinds 0 … K−1, beams, grid pairs                                     [clarification 2]
    depth(beam/pair) = 1 + last plinth variable it reads, or 0; tray: every depth ≥ 1
    violated(prefix) = first failing c on the prefix board (unassigned plinths empty)       [second pass 1]
    onSolution: (move distance, changed, values) → keep the minimum
    witness moves: every lift (plinth order, top down), then every place (plinth order, bottom up)
    → trivial | solved(witness, contrast, counts, certificate) | unsolvable | undecided
  ColorAlchemySpiresReplay
    digest(level, actions) · actions(for:) · verify(level, witness)
    verifyCertificate(level, certificate) (own constraint and depth computation) · pipelineParts(witness)
```

The package dependency graph is unchanged: `ColorAlchemySpiresCore` → VisualCoreMath, VisualCoreSimulation. There is
no context lifecycle, because nothing uses GL. CPU renderer isolation: the solver reads only the integer field, never
render state.

## Public API (contract)

See [contracts/color-alchemy-spires-solver.md](contracts/color-alchemy-spires-solver.md); the data is in
[data-model.md](data-model.md).

## Project Structure

```text
Packages/VisualCore/Sources/VisualCoreMath/BoundedStacks.swift                                     new (agent A)
Packages/VisualCore/Tests/VisualCoreMathTests/BoundedStacksTests.swift                             new (agent A)
Packages/ExperiencesRound03/ColorAlchemySpires/Core/ColorAlchemySpiresField.swift                  edit (agent B)
Packages/ExperiencesRound03/ColorAlchemySpires/Core/ColorAlchemySpiresSolver.swift                 new (agent B)
Packages/ExperiencesRound03/ColorAlchemySpires/Core/ColorAlchemySpiresReplay.swift                 new (agent C)
Packages/ExperiencesRound03/ColorAlchemySpires/CoreTests/ColorAlchemySpiresReplayTests.swift       new (agent C)
Packages/ExperiencesRound03/ColorAlchemySpires/CoreTests/ColorAlchemySpiresConstraintTests.swift   new (agent D)
Packages/ExperiencesRound03/ColorAlchemySpires/CoreTests/ColorAlchemySpiresSolverTests.swift       new (agent D)
docs/api/visualcore-public-api.txt, Packages/VisualCore/README.md, README.md, docs/automatedtesting.md   lead
```

The constraint tests live in a new file, so the committed `ColorAlchemySpiresFieldTests.swift` and its pins are not
touched. Color Alchemy Spires has no package manifest yet (its packaging gate comes later), so none is rewritten.

## Fail-closed paths and numeric stability

- **Request validation:** a budget outside 1 … 100,000,000 is refused with `SpireSolverError.budget`
  (`r3-g05.solver`) before any work, then a start that is not a board of the level (`ColorAlchemySpiresPuzzle.isBoard`)
  with `start("board")`.
- **Shared validation:** `ProductSearchError` and `RefutationError` keep their `vc.search.*` and `vc.refutation.*`
  codes. A level never has more than 36 variables, below the 64-variable limit, and a domain never exceeds 259.
- **Budget:** counted per node. Past it the outcome is unfinished, and the game reports `undecided(work:)`.
- **Integers:** hues are `HueStep` (mod 12); move distances are at most 36 × 6; counts saturate at 2⁶², and the
  certificate tiling check forms no product of domain sizes. `BoundedStacks.count` refuses an alphabet and height whose
  count would pass 2⁶², so no rank overflows.
- **Witness re-check:** the target is re-judged by `ColorAlchemySpiresPuzzle.isSolved`. A contradiction with the
  decomposition would be reported as `undecided`, never as a wrong witness, and the decomposition-equals-judge tests
  prove that this never happens.

## Compile and test plan

1. Host:
   - VisualCoreMathTests with `BoundedStacksTests` → `host-math`;
   - ColorAlchemySpiresCoreTests → `host-core` (then `-r2` …).
2. Simulators: `core-27` and `core-26` (ColorAlchemySpiresCoreTests) and `math-27` and `math-26`
   (VisualCoreMathTests), run as parallel runtime pairs.
3. The API baseline (`api`), the documented-API check (`documented-api`) and the VisualCore host baseline
   (`baseline-host`).
4. CI: `round03-host-tests` runs the whole package and the VisualCore job runs its package (`ci-local`).
5. The reference regression in two chunks, the script tests on their own, `docs`, and the catalog check last.

Deterministic fixture format: small levels built in Swift inside the tests, from the R03-G05-01 fixtures and
`ColorAlchemySpiresLevel`'s initializer, at most 4,096 stackings each. A brute force runs over all stackings with the
public `isBoard` and judge. Values are pinned by the RECORD rule: two agreeing host runs, then pinned.

Device automation prepared but disabled: none, since this is pure logic.

## Parallel work and ownership

| Agent | Files | Hands over |
|---|---|---|
| A | `BoundedStacks.swift` and its tests | the bounded-stack piece, brute-force-checked |
| B | `ColorAlchemySpiresField.swift` (additive edit), `ColorAlchemySpiresSolver.swift` | evaluators and solver |
| C | `ColorAlchemySpiresReplay.swift`, `ColorAlchemySpiresReplayTests.swift` | replay, checkers, certify |
| D | `ColorAlchemySpiresConstraintTests.swift`, `ColorAlchemySpiresSolverTests.swift` | decomposition, brute force |

One writer per file. Agents draft in scratchpad copies and never build or commit. B, C and D write against the
contract. The lead installs, builds, pins, ticks and commits, and writes the API baseline and the documents.

## Pre-mortem: chromatic constraint complexity

*Failure imagined:* the curriculum ships a level presented as having "one unique stacking" that has two, or a level
judged impossible that a player solves by borrowing a disc from another spire.

*Causes guarded against:*

- A tray checked plinth by plinth rather than summed (counterexample 1). Decomposition equals `isBoard` + judge on
  every stacking, and the witness is replayed through the puzzle contract.
- A beam or pair checked before its last plinth is set (counterexample 2). Early deciding equals plain enumeration on
  small levels, including a level whose deciding plinth comes last.
- A witness order that needs a disc still on another plinth. Lifts first, and the puzzle replay refuses an illegal
  move.
- A budget cut taken as proof, caught by `undecided` and the tiling check.
- A solver and checker sharing a bug. The checker computes the constraints and depths itself, and the brute force uses
  only the public puzzle contract.

*Residual risk:* a level whose certificate exceeds 65,536 entries carries no proof, so R03-G05-03 must keep
curriculum levels under the limit.

## Rollback

Revert the commits. `BoundedStacks` is additive, and the field edit only adds functions, so the judge's bytes (the
R03-G05-01 judgement digest and trace hash) are unchanged.

## Complexity Tracking

None.

## Analysis amendments (`/speckit-analyze`, 2026-12-04)

- **A1 (LOW, SC-R03G0502-008).** `check_public_api.py` skips the `Experiences*` packages. The game's new public names
  (evaluators, solver, replay) are therefore outside the baseline, and the baseline changes only by `BoundedStacks`, as
  SC-008 says. They are covered by `check_documented_api.py` (T-014) and the `///` rule instead.
- **A2 (MEDIUM, T-R03G0502-011, research D10).** `PuzzleValidator.certify` refuses a level whose moves per board
  exceed `FairnessBudget.maxBranching` (default 64), and a Color Alchemy board lists plinths · (kinds + 1) moves. The
  certify levels therefore use `FairnessBudget(maxLength: ≥ the move count, maxBranching: plinths · (kinds + 1),
  nodeBudget: ≤ 1,000,000)`, and each has a move count ≥ 1 (`minLength` 1; trivial starts are not certified).
- **A3 and A4 (LOW).** "Every stacking" in T-005 means every plinth's rank, overdrawn stackings included, which agrees
  with `isBoard`; the "dead end before its depth" tamper is `notViolated`. No change.
- No CRITICAL or HIGH finding. All 12 requirements and all 8 success criteria have tasks, and every task maps to a
  story or a requirement. The CI job `ExperiencesRound03 host tests` runs the whole package unfiltered, so the new
  test files join it without a filter change.
- Not applicable: bundles, schemes, the GLES shader version, texture and mesh memory, thread affinity and device
  identity (pure values with non-escaping closures). The shader signature belongs to the renderer feature R03-G05-04.

Stale assumptions to verify before execution:

- no `BoundedStacks` exists in `Packages` (checked 2026-12-04);
- `ProductSearch.run` and `RefutationChecker.verify` keep the signatures quoted in research §0;
- `ColorAlchemySpiresField.judge` still reads beams through `trace` and conflicts through the private `disc`;
- `PuzzleValidator.certify(_:rules:)` keeps its signature.
