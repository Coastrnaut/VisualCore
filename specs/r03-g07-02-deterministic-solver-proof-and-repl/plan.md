# Implementation Plan: R03-G07-02 — Bessel Fountain: deterministic solver, proof and replay

**Branch**: `r03-g07-02-deterministic-solver-proof-and-repl` (spec directory only; work on `main`) |
**Date**: 2026-12-06 | **Spec**: [spec.md](spec.md)

## Summary

This feature adds two shared, game-free pieces to VisualCoreSimulation and three game pieces to `BesselFountainCore`
(R03-G07-01). It reuses the shared search, certificate, chain, replay loop and ring arithmetic unchanged, and the
basin's own interval judgement (built at R03-G07-01 for exactly this search).

- **`CheapestSolution` (shared).** The keeper of the cheapest solution that five earlier solvers wrote privately as a
  `Tracker` (research §0). It takes the start value of each variable and a cost table (per variable, per value), and
  `record(_:)` keeps the least (Σ cost, changed variables); the first of a tie stays, which is the lexicographically
  least because `ProductSearch` reports solutions in odometer order. It also keeps the fewest changed variables over
  every recorded solution.
- **`PuzzleContrast` (shared).** The contrast search that five earlier solvers wrote privately: the first move of
  `rules.moves(in: target)` that `rules.apply` accepts and whose result a caller's `reason` closure judges failing
  (non-nil), with that reason; nil when every accepted move still solves.
- **Board rule (game).** `BesselFountainPuzzle.isBoard(_:)`: one term per slot, fixed slots at their term, amplitude
  slots at their mode, full slots' modes in their allowed list, levels within ±L and Σ |level| within the pump.
  Additive; no existing behaviour changes.
- **`BesselFountainSolver` (game).** Its variables are the adjustable slots in slot order, each valued by an index
  into `BesselFountainBasin.domain(level, slot:)`. Its dead ends come from `BesselFountainBasin.firstViolation` on
  `assigned(level, prefix:)`, through `ProductSearch`. Every solution is costed through `CheapestSolution` by the step
  count (mode-ring distance on the allowed list plus |Δlevel|). The solver then builds the witness in the pump-safe
  order (lowering phase, then raising phase), the contrast through `PuzzleContrast`, and the result.
- **`BesselFountainReplay` (game).** The replay digest over `PuzzleReplay.digest`, the witness-to-action conversion,
  a witness checker built on `PuzzleReplay.replayed` and the public play, a certificate checker judged by the basin's
  public `violates` and `firstViolation`, and the R03-F07 parts.

Audit: research.md §0.

## Technical Context

- **Language/Version:** Swift 6 (strict concurrency; pure value types, `Sendable`).
- **Dependencies:**
  - R03-G07-01's Core: `BesselFountainLevel`, `BesselFountainBasin`, `BesselFountainPlay`, `BesselFountainPuzzle`;
  - `ProductSearch`, `RefutationChecker`, `FingerprintChain`, `PuzzleRules`, `PuzzleValidator`, `PuzzleReplay` and the
    new `CheapestSolution` and `PuzzleContrast` (VisualCoreSimulation);
  - `RingTurns`, `DrumModes` (`DrumTerm`) and `StableHash` (VisualCoreMath).
  `BesselFountainCore` already depends on both modules, so `Package.swift` is unchanged.
- **Storage:** none. Witnesses and certificates are values, and R03-G07-03 stores them.
- **Host testing:**
  - `swift test --package-path Packages/VisualCore --filter 'CheapestSolutionTests|PuzzleContrastTests'`;
  - `swift test --package-path Packages/ExperiencesRound03 --filter BesselFountainCoreTests`.
- **Simulator testing:** `python3 scripts/xcodebuild_package.py --package Packages/ExperiencesRound03 --scheme
  ExperiencesRound03-Package --destination sim-27.2|sim-26.5 --action test --only-testing BesselFountainCoreTests`,
  and `--package Packages/VisualCore --scheme VisualCore-Package --only-testing
  VisualCoreSimulationTests/CheapestSolutionTests --only-testing VisualCoreSimulationTests/PuzzleContrastTests`.
- **XcodeGen target links:** none. The app links Bessel Fountain only at its integration gate X-R03-G07.
- **Target platforms:** iOS 26+, with a macOS 15 host.
- **Performance goals:** each test class takes under 30 s on the host (measured, not asserted on CI). Work is counted
  in nodes and never timed.
  - A full search of the largest legal level visits 1 + Σ_k Π_{i ≤ k} d_i nodes. Every domain holds at least 2L + 1
    ≥ 3 values and the product is at most 1,000,000, so the sum is below 1,000,000 · (1 + 1/3 + 1/9 + …) + 1 =
    1,500,001. The default budget of 2,000,000 therefore always decides a legal level.
  - Each node is one `firstViolation`: O(slots · modes · R + crowns + lids · R) ≤ 4 · 5 · 16 + 16 + 8 · 16 integer
    steps.
- **Memory budget:** the search keeps one prefix (at most 4 Int), the cheapest vector, the cost table (at most
  4 · 5 · 7 = 140 Int) and the certificate. The certificate holds at most 65,536 entries of at most 4 Int, about
  3 MiB in the worst case and a few KiB at fixture sizes.
- **Constraints:** deterministic, with no clock and no random source. No existing behaviour or pin changes.
- **Scale/Scope:**
  - 2 shared source files and 2 shared test files;
  - 2 game source files, 1 additive edit to the puzzle, and 2 game test files (solver, replay);
  - the API baseline, the VisualCore README, the README and the testing doc.

## Constitution Check

| Principle | Check | Result |
|---|---|---|
| I Proven renderer only | No rendering. | PASS |
| II App-neutral public API | `CheapestSolution` and `PuzzleContrast` name no game; baseline updated. | PASS |
| II-a Preserve the reference | Untouched; the reference regression runs in two chunks. | PASS |
| III GPU lifecycle and threads | Pure values; closures are non-escaping. | PASS |
| IV Host-testable, test-first | Brute force, pruning = plain, tampered certificates written first. | PASS |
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
  CheapestSolution(start:costs:).record(values)        least (Σ costs[p][v_p], changed); first of a tie kept
  PuzzleContrast.first(rules, from:target, reason:)     first accepted move whose result reason(...) judges failing
  ProductSearch.run · RefutationChecker.verify · FingerprintChain · PuzzleReplay   (unchanged)

VisualCoreMath (unchanged)
  RingTurns.distance(from:to:count:) · RingTurns.plan(from:to:count:) · DrumTerm

BesselFountainCore
  BesselFountainPuzzle.isBoard(setting)                (additive edit)   clarification 8
  BesselFountainSolver.solve(level, start, budget)     validate → FountainSolverError r3-g07.solver
    variables = level.adjustableSlots, domain(level, slot:) each               [clarification 1]
    violated(prefix) = firstViolation(level, assigned(level, prefix))?.constraint   [second session 1]
    costs[p][i] = RingTurns.distance(startModeIndex, modeIndex(i), |modes|) + |level(i) − startLevel|
    onSolution: CheapestSolution.record
    witness steps: phase 1 per slot (mode steps, lowering steps), phase 2 per slot (raising steps)
    contrast: PuzzleContrast.first(BesselFountainPuzzle(level), from: target) { judge(...).reason }
    → trivial | solved(witness) | unsolvable(work, certificate) | undecided(work)
  BesselFountainReplay
    digest(level, actions) = PuzzleReplay.digest(BesselFountainPlay(level), apply, state.fingerprint)
    actions(for:) · verify(level, witness)
    verifyCertificate(level, certificate) (Basin.violates / full firstViolation) · pipelineParts(witness)
```

The package dependency graph is unchanged: `BesselFountainCore` → VisualCoreMath, VisualCoreSimulation;
`VisualCoreSimulation` → VisualCoreMath. There is no context lifecycle, because nothing uses GL. CPU renderer
isolation: the solver reads only integer terms and heights, never render state.

## Public API (contract)

See [contracts/bessel-fountain-solver.md](contracts/bessel-fountain-solver.md); the data is in
[data-model.md](data-model.md).

## Project Structure

```text
Packages/VisualCore/Sources/VisualCoreSimulation/CheapestSolution.swift                          new (agent A)
Packages/VisualCore/Sources/VisualCoreSimulation/PuzzleContrast.swift                            new (agent A)
Packages/VisualCore/Tests/VisualCoreSimulationTests/CheapestSolutionTests.swift                  new (agent A)
Packages/VisualCore/Tests/VisualCoreSimulationTests/PuzzleContrastTests.swift                    new (agent A)
Packages/ExperiencesRound03/BesselFountain/Core/BesselFountainPuzzle.swift                       edit (agent B)
Packages/ExperiencesRound03/BesselFountain/Core/BesselFountainSolver.swift                       new (agent B)
Packages/ExperiencesRound03/BesselFountain/Core/BesselFountainReplay.swift                       new (agent C)
Packages/ExperiencesRound03/BesselFountain/CoreTests/BesselFountainReplayTests.swift             new (agent C)
Packages/ExperiencesRound03/BesselFountain/CoreTests/BesselFountainSolverTests.swift             new (agent D)
docs/api/visualcore-public-api.txt, Packages/VisualCore/README.md, README.md, docs/automatedtesting.md   lead
```

The committed `BesselFountainPuzzleTests.swift` and its pins are not touched; `isBoard` is tested in the solver tests.
Bessel Fountain has no package manifest yet (analysis A1). Earlier solvers adopt the shared pieces only in
convergence, with their suites unchanged (research D12).

## Fail-closed paths and numeric stability

- **Request validation:** a budget outside 1 … 100,000,000 is refused with `FountainSolverError.budget`
  (`r3-g07.solver`) before any work, then a start that is not a board of the level (`BesselFountainPuzzle.isBoard`)
  with `start("board")`.
- **Shared validation:** `ProductSearchError` and `RefutationError` keep their `vc.search.*` and `vc.refutation.*`
  codes. A level never has more than 4 variables, far below the 64-variable limit, and a domain never exceeds
  5 · 7 = 35. `CheapestSolution.record` ignores a vector whose length differs from the start's or whose value lies
  outside its cost row, and reports it with a false result; the game never passes one.
- **Budget:** counted per node. Past it the outcome is unfinished, and the game reports `undecided(work:)`.
- **Integers:** heights stay within ±12,288 (R03-G07-01's bound); step counts are at most 4 · (2 + 6) = 32; costs per
  value are at most 8; counts are at most 1,000,000 and never saturate. `PuzzleReplay.digest` hashes 64-character
  fingerprints only.
- **Witness re-check:** the target is re-judged by `BesselFountainBasin.firstViolation` of the full setting. A
  contradiction with the search would be reported as `undecided`, never as a wrong witness, and the pruning-equals-
  plain and brute-force tests prove that this never happens.

## Compile and test plan

1. Host:
   - `CheapestSolutionTests` and `PuzzleContrastTests` → `host-sim`;
   - BesselFountainCoreTests → `host-core` (then `-r2` …).
2. Simulators: `core-27` and `core-26` (BesselFountainCoreTests) and `sim-27` and `sim-26` (the two shared test
   classes), run as parallel runtime pairs.
3. The API baseline (`api`), the documented-API check (`documented-api`) and the VisualCore host baseline
   (`baseline-host`).
4. CI: `round03-host-tests` runs the whole package and the VisualCore job runs its package (`ci-local`, in halves a/b
   for ExperiencesRound03).
5. The reference regression in two chunks, the script tests on their own, `docs`, and the catalog check last.

Deterministic fixture format: small levels built in Swift inside the tests, from the R03-G07-01 fixtures and
counterexample levels (including `r03-g07-cx-pump`), the new `r03-g07-cx-pump-forgotten`, and `BesselFountainLevel`'s
initializer, at most 4,096 settings each. A brute force runs over every setting (every domain index vector through
`assigned`) with the public judge and the pump. Values are pinned by the RECORD rule: two agreeing host runs, then
pinned.

Device automation prepared but disabled: none, since this is pure logic.

## Parallel work and ownership

| Agent | Files | Hands over |
|---|---|---|
| A | `CheapestSolution.swift`, `PuzzleContrast.swift`, their tests | the shared pieces, checked on toy data and rules |
| B | `BesselFountainPuzzle.swift` (additive edit), `BesselFountainSolver.swift` | board rule and solver |
| C | `BesselFountainReplay.swift`, `BesselFountainReplayTests.swift` | replay, checkers, certify |
| D | `BesselFountainSolverTests.swift` | brute force, pruning = plain, counterexamples |

One writer per file. Agents draft in scratchpad copies and never build or commit. B, C and D write against the
contract. The lead installs, builds, pins, ticks and commits, and writes the API baseline and the documents.

## Pre-mortem: wave mathematics visual complexity

*Failure imagined:* the curriculum ships a fountain presented as having "one raising setting" that has two, a fountain
judged impossible that a player raises, or a witness the player cannot play because a step overruns the pump.

*Causes guarded against:*

- The mode dial counted without wrap (counterexample 1). The step count is compared with `PuzzleValidator`'s
  breadth-first shortest path on at least 5 levels, including `r03-g07-fx-small`.
- The pump forgotten (counterexample 2). The brute force counts only settings within the pump, the certificate
  checker's `solves` includes the pump, and `r03-g07-cx-pump-forgotten` must be `unsolvable`.
- A witness order that raises before it lowers and is refused by the pump mid-way. Every witness is replayed through
  the puzzle contract and the play.
- A careless prefix bound or a budget cut taken as proof (counterexample 3). Pruning equals plain enumeration on every
  small level, including `r03-g07-cx-greedy`; `undecided` is distinct; the checker refuses a gap in the tiling.
- A solver and checker sharing a bug. The checker judges dead ends with `violates` per named constraint, not with
  `firstViolation`'s first index, and the brute force uses only `judge` and the pump sum.
- Visual complexity in later gates (interference heightfields, Fourier meshes, emissive glow): the solver's truth is
  integer terms and integer heights from the pinned drum-mode table; the renderer of R03-G07-04 only portrays them,
  and no shading, mesh resolution or animation phase can change a verdict.

*Residual risk:* a level whose certificate exceeds 65,536 entries carries no proof, so R03-G07-03 must keep
curriculum levels under the limit.

## Rollback

Revert the commits. The shared pieces are additive, and the puzzle edit only adds a function, so the basin's bytes
(the R03-G07-01 judgement digest and readout hash) are unchanged.

## Complexity Tracking

None.

## Analysis amendments (`/speckit-analyze`, 2026-12-06)

- **A1 (MEDIUM, T-R03G0702-013, plan §Project Structure).** Bessel Fountain has no package manifest yet:
  `docs/apps/` holds no `bessel-fountain` directory and `check_package_manifest.py` lists experiences up to R03-G05
  in its usage (the R03-G06 manifest was added later). Its manifest belongs to the integration gate. Resolution: T-013
  drops the Bessel Fountain manifest step; a manifest is rewritten (`--write`) only for an earlier game whose
  packaged file changes when it adopts a shared piece in convergence (research D12).
- **A2 (LOW, T-R03G0702-011, research D9).** `PuzzleValidator.certify(_:rules:)` takes a `PuzzleLevel<R>` with a
  `FairnessBudget`, whose `maxLength` must be at least the witness step count (≤ 32) and `maxBranching` at least the
  moves per board (≤ 16, under the default 64). The certify levels use a step count ≥ 1 (`minLength` 1; trivial starts
  are not certified).
- **A3 (LOW, SC-R03G0702-008).** `check_public_api.py` skips the `Experiences*` packages. The game's new public names
  are outside the baseline, which changes only by `CheapestSolution` and `PuzzleContrast`; they are covered by
  `check_documented_api.py` (T-014) and the `///` rule.
- **A4 (LOW, research D4).** An amplitude slot's allowed list has one mode, so `RingTurns.distance` with count 1 is 0
  and its cost is |Δlevel| alone; the cost table needs no special case.
- No CRITICAL or HIGH finding. All 12 requirements and all 8 success criteria have tasks, and every task maps to a
  story or a requirement. The CI job `ExperiencesRound03 host tests` runs the whole package unfiltered (in halves
  locally), so the new test files join it without a filter change.
- Not applicable: bundles, schemes, the GLES shader version, texture and mesh memory, thread affinity and device
  identity (pure values with non-escaping closures). The unique mechanic (radial drum modes raising a fountain through
  crowns and under lids within a shared pump) is R03-G07-01's; the shader signature belongs to the renderer feature
  R03-G07-04.

Stale assumptions to verify before execution:

- no `CheapestSolution` or `PuzzleContrast` exists in `Packages` (checked 2026-12-06);
- `ProductSearch.run(domainSizes:budget:keepLimit:violated:onSolution:)`, `RefutationChecker.verify(_:violates:solves:)`
  and `PuzzleValidator.certify(_:rules:)` keep their signatures (read 2026-12-06);
- `BesselFountainBasin.assigned(_:prefix:)`, `firstViolation(_:assigned:)`, `violates(_:assigned:constraint:)` and
  `domain(_:slot:)` keep their signatures;
- `BesselFountainAction` keeps its cases `step`, `undo`, `redo`, `restart` and `commit`, and `BesselFountainPlay.apply`
  returns `Result<BesselFountainState, ActionRejected>`.
