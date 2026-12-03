# Implementation Plan: R03-G02-02 — Ripple Clockwork: deterministic solver, proof and replay

**Branch**: `r03-g02-02-deterministic-solver-proof-and-repl` (spec directory only; work on `main`) |
**Date**: 2026-12-03 | **Spec**: [spec.md](spec.md)

## Summary

This feature adds two pieces to `RippleClockworkCore` (R03-G02-01):

- **`RippleClockworkSolver`.** A depth-first search over gears in level order that assigns each gear's controls, drops
  a partial assignment only by the sound reach bound of clarification 1, judges each surviving complete setting with
  the R03-G02-01 `judge`, and keeps the cheapest, lexicographically first solving setting, the solving count and the
  work. It builds the witness moves, finds the contrasting move, and stops at a work budget with `undecided`.
- **`RippleClockworkReplay`.** The replay digest, the witness-to-actions conversion and a checker that uses only the
  public play.

The R03-G02-01 rules, their pinned fingerprints and trace hashes keep their behaviour (no edit to existing files).
Audit: research.md §0.

## Technical Context

- **Language/Version:** Swift 6 (strict concurrency; pure value types, `Sendable`).
- **Dependencies:** R03-G02-01's Core (`RippleClockworkLevel`, `RippleClockworkField`, `RippleClockworkPlay`,
  `RippleClockworkPuzzle`), `StableHash` (VisualCoreMath), `PuzzleValidator` (VisualCoreSimulation) for the cross-check.
  No new package dependency; `Package.swift` is unchanged.
- **Storage:** none (witnesses are values; R03-G02-03 stores them).
- **Host testing:** `swift test --package-path Packages/ExperiencesRound03 --filter RippleClockworkCoreTests`.
- **Simulator testing:** `scripts/xcodebuild_package.py --package Packages/ExperiencesRound03 --scheme
  ExperiencesRound03-Package --destination sim-27.2|sim-26.5 --action test --only-testing RippleClockworkCoreTests`.
- **XcodeGen target links:** none; the app does not link `RippleClockworkCore` before R03-G02-10.
- **Target platforms:** iOS 26+, macOS 15 host.
- **Performance goals:** each test class under 30 s on the host (measured, not asserted on CI). Solver work is counted
  in search nodes, never timed.
- **Memory budget:** the search keeps one partial position array per depth (at most 8 gears × 512 ticks of 3 Int) and
  the best setting found; O(gears × 512) integers, under 100 KiB per solve.
- **Constraints:** deterministic; no clock, no random source; no change to existing behaviour.
- **Scale/Scope:** 2 new source files, 2 new test files.

## Constitution Check

| Principle | Check | Result |
|---|---|---|
| I One app | Game core module inside the shared package; no target, bundle id or scheme. | PASS |
| II Launch scope, no placeholders | A real solver, proven against a brute force. | PASS |
| III Money | Unaffected; no store code. | PASS |
| IV Visuals are code | No rendering in this feature. | PASS |
| V Implementation before devices | No device items. | PASS |
| VI Owner-only actions | None. | PASS |
| IX Evidence | Witness replay, brute-force equality, pruned = unpruned, digest pinned on 3 platforms. | PASS |
| X Completed work stays | R03-G02-01 files untouched; their pins rerun. | PASS |
| XII Boundaries | No ProjectM type; public Apple APIs only. | PASS |
| XIII Reuse | Pure logic in the game core over shared `StableHash` and `PuzzleValidator`; no VisualCore change. | PASS |

Post-design re-check: unchanged (pass).

## Architecture and flow

```text
RippleClockworkSolver.solve(level, start, budget)            (validate → ClockSolverError "r3-g02.solver")
  depth-first over gears 0 … n−1 (clarification 2)
    gear g: for each dial step (0 … steps−1) × each selector index (0 … count−1) of gear g   [one node each]
      partial[t] = position(assigned gears) for the ticks of every node's hold window
      prune if ∃ node, t ∈ window: |partial[t] − centre|² > (radius + R_g)²                 [clarification 1]
    complete setting → RippleClockworkField.judge → solved? → cost (circular dial + linear ratio distance)
      keep min (cost, control vector); count solving (saturating 2⁶²)
    nodes > budget → .undecided(work: budget)
  none solving → .unsolvable(work); start solves → .trivial(witness, moves 0); else .solved(witness)
  witness moves: dials then selectors, shorter direction, ±1 each                       [clarification 3]
  contrast: RippleClockworkPuzzle.moves(target) order, apply ≠ nil, judge not solved → Play.block  [clarification 4]
RippleClockworkReplay.actions(witness) → [turn/shift at ticks 0, 1, …] + commit
RippleClockworkReplay.verify(level, witness) → play actions, commit → solved ∧ moves == witness.moves
RippleClockworkReplay.digest(level, actions) → SHA-256(fp₀ LF fp₁ LF …)                  [clarification 5]
```

Package dependency graph (unchanged): `RippleClockworkCore` → VisualCoreMath, VisualCoreSimulation;
`RippleClockworkCoreTests` → `RippleClockworkCore`, VisualCoreMath, VisualCoreSimulation.

Context lifecycle: none (no GL); every call is a pure function. CPU renderer isolation: the solver reads only
`RippleClockworkField`, never pixels or render snapshots; later renderer features portray its results.

## Public API (contract)

See [contracts/ripple-clockwork-solver.md](contracts/ripple-clockwork-solver.md); data in
[data-model.md](data-model.md).

## Project Structure

```text
Packages/ExperiencesRound03/RippleClockwork/Core/RippleClockworkSolver.swift             new (agent A)
Packages/ExperiencesRound03/RippleClockwork/Core/RippleClockworkReplay.swift             new (agent B)
Packages/ExperiencesRound03/RippleClockwork/CoreTests/RippleClockworkSolverTests.swift   new (agent A)
Packages/ExperiencesRound03/RippleClockwork/CoreTests/RippleClockworkReplayTests.swift   new (agent B)
README.md, docs/automatedtesting.md                                                       lead
```

## Fail-closed paths and numeric stability

- **Request validation:** budget outside 1 … 100,000,000; start with the wrong number of dial steps or ratio indices;
  a dial step outside 0 … steps − 1 or a ratio index outside the allowed list → `ClockSolverError`
  (`r3-g02.solver`), before any work.
- **Budget:** counted per node; reaching it gives `undecided(work: budget)` and never a verdict or a witness.
- **Integers:** positions are within ±262,144 per coordinate, so squared distances fit `Int64` (< 2.1 · 10¹¹); the reach
  bound sums at most 8 × (32,768 + 32,768 + 1) + 2 + 262,144. Counts saturate at 2⁶².
- **Witness re-check:** the chosen target is judged by the full `judge` (it was, as a complete setting); the
  conversion to moves is checked against `RippleClockworkPuzzle.apply` in tests. A failure would be a programming
  error and is reported as `undecided`, never as a wrong witness; brute-force tests prove it never happens.

## Compile and test plan

1. Host: `swift build --package-path Packages/ExperiencesRound03 --target RippleClockworkCoreTests`, then the host
   test command (run-checks `host-core`, `-r2`, `-r3`, `-r4` per task).
2. Simulators: `core-27` and `core-26` in parallel (same pinned digest on both).
3. CI: the `round03-host-tests` job already runs the whole package (`ci-local` mirror).
4. Reference regression in two chunks; script tests alone; `docs`.

Simulator matrix: iOS 27.2 (`sim-27.2`) and iOS 26.5 (`sim-26.5`), package tests only.

Deterministic fixture format: small levels built in Swift in the tests (no random source, no JSON resource); a brute
force over all settings judged with the public `judge`; the replay digest pinned as a constant with the "RECORD"
rule (pinned after two agreeing host runs).

Device automation prepared but disabled: none for this feature (pure logic); the device rows come with R03-G02-10.

## Parallel work and ownership

| Agent | Files | Hands over |
|---|---|---|
| A | `RippleClockworkSolver.swift`, `RippleClockworkSolverTests.swift` | the solver, brute-force and pruning tests |
| B | `RippleClockworkReplay.swift`, `RippleClockworkReplayTests.swift` | replay, checker and certify tests, against the contract |

One writer per file; agents draft in scratchpad copies, never build or commit. The lead installs, builds, pins, ticks
and commits.

## Pre-mortem: wave-mathematics visual complexity

*Failure imagined:* the curriculum (R03-G02-03) ships levels whose solutions look right on screen but are judged
otherwise, or a level with many gears is proven by a search that silently gave up. *Causes guarded against:* pruning
that forgets rounding or lift (pruned = unpruned on small levels, plus a level solved only at a node's exact radius); a
budget cut taken as proof (`undecided`); a render-side path differing from the rule path (the solver reads only the
integer field the renderer will portray). *Residual risk:* large levels near the budget, which R03-G02-03 must keep
inside the default budget.

## Rollback

Revert the commits; the change is additive.

## Complexity Tracking

None.
