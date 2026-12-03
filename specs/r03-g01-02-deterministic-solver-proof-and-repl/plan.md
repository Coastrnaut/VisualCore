# Implementation Plan: R03-G01-02 — Harmonic Helix: deterministic solver, proof and replay

**Branch**: `r03-g01-02-deterministic-solver-proof-and-repl` (spec directory only; work on `main`) | **Date**: 2026-12-03 |
**Spec**: [spec.md](spec.md)

## Summary

This feature adds three pieces to `HarmonicHelixCore`:

- **`HarmonicHelixSolver`.** It searches each spiral separately and exactly, then combines the per-spiral solving sets
  into one minimal, lexicographically first witness. It also counts the solving settings, finds a contrasting ±1 turn,
  and stops at a work budget with `undecided`.
- **`HarmonicHelixReplay`.** It produces the replay digest and a witness checker that uses only the public play.
- **An internal per-spiral check in the field** (`spiralHolds`).

The R03-G01-01 rules keep their behaviour. Audit: research.md §0.

## Technical Context

- **Language/Version:** Swift 6.
- **Dependencies:** R03-G01-01's Core (Level, Field, Play, Puzzle), `StableHash`, and `PuzzleValidator` for the
  cross-check.
- **Storage:** none.
- **Host testing:** `swift test --package-path Packages/ExperiencesRound03 --filter HarmonicHelixCoreTests`.
- **Simulator testing:** `scripts/xcodebuild_package.py --package Packages/ExperiencesRound03 --scheme
  ExperiencesRound03 --destination sim-27.2|sim-26.5 --action test --only-testing HarmonicHelixCoreTests`.
- **Target platforms:** iOS 26+, macOS 15 host.
- **Performance goals:** each test class under 30 s on the host. Solver work is counted, not timed.
- **Constraints:** deterministic; no time budget; no change to existing behaviour.
- **Scale/Scope:** 2 new source files, 1 internal function added to Field, 2 test files.

## Constitution Check

| Principle | Check | Result |
|---|---|---|
| I Proven renderer only | No rendering. | PASS |
| II App-neutral public API | Game module. | PASS |
| II-a Preserve the reference | Untouched; regression run in two chunks. | PASS |
| III GPU lifecycle and threads | Pure values. | PASS |
| IV Host-testable, test-first | Brute-force references in tests. | PASS |
| V Implementation before devices | No device items. | PASS |
| VI Evidence over assertion | Witness replay, brute-force equality, pinned digest on 3 platforms. | PASS |
| VII Native, accessible UI | No UI. | PASS |
| VIII Public APIs, privacy | Pure Swift. | PASS |
| IX Bounded untrusted input | Work budget, validated request. | PASS |
| X Licensing and provenance | Original. | PASS |
| XI One app | No target. | PASS |
| XII One purchase, no advertising | Unaffected. | PASS |
| XIII Code-driven visuals | None. | PASS |

## Architecture

```text
HarmonicHelixSolver.solve(level, start, budget)
  for spiral in 0..<spirals: dials(spiral) → if Π steps > remaining → .undecided(work)
     enumerate settings lexicographically → spiralHolds(level, spiral, steps) (internal, Field) → solving set
     empty → .unsolvable(work)
  minimal per spiral (circular distance sum, lexicographic tie) → target; full judge re-check → witness turns
  contrast: dial order, +1 then −1 → first not solved → block reason (Play's rule)
HarmonicHelixReplay.digest(level, actions) → initial fp + fp after each action → SHA-256
HarmonicHelixReplay.verify(level, witness) → play turns, commit → solved?
```

## Project Structure

```text
Packages/ExperiencesRound03/HarmonicHelix/Core/HarmonicHelixField.swift              modify (lead): internal spiralHolds
Packages/ExperiencesRound03/HarmonicHelix/Core/HarmonicHelixSolver.swift             new  (agent A)
Packages/ExperiencesRound03/HarmonicHelix/Core/HarmonicHelixReplay.swift             new  (agent B)
Packages/ExperiencesRound03/HarmonicHelix/CoreTests/HarmonicHelixSolverTests.swift   new  (agent A)
Packages/ExperiencesRound03/HarmonicHelix/CoreTests/HarmonicHelixReplayTests.swift   new  (agent B)
```

Interfaces: [contracts/solver.md](contracts/solver.md). Data: [data-model.md](data-model.md).

## Fail-closed paths and numeric stability

- **Request validation:** an invalid request (budget ≤ 0, wrong start length, or a start step out of range) throws
  `HarmonicHelixSolverError` (`r3-g01.solver`).
- **Budget:** the product of a spiral's step counts is computed with overflow checks. If it overflows, the result is
  `undecided`.
- **Counts:** the solving-settings count saturates at 2⁶².
- **Witness re-check:** the witness is always re-checked with the full `judge`. If the re-check fails, that is a
  programming error, reported as `.undecided(work:)` rather than a wrong
  witness; the brute-force tests prove it never happens.

## Tests and commands

- **Run-checks:**
  - `host-core`: the host command, repeated as `-r2`, `-r3` per task.
  - `core-27` and `core-26`: the simulator command on each runtime.
  - `ci-local`, `reference-1`, `reference-2`, `script-tests`, `docs`.
- **References:** a brute force over all settings of small levels, written in the test.

## Rollback

Revert the commits. The change is additive, plus one internal function.

## Parallel work and ownership

- **The lead** adds `spiralHolds` to the Field first, because the solver depends on it.
- **Agent A** writes the solver and its tests.
- **Agent B** writes the replay and its tests, against the contract.

## Pre-mortem

| Risk | What catches it |
|---|---|
| A per-spiral search that misses cross-spiral effects | The full-judge re-check, and brute-force equality on two-spiral levels |
| Budgets that silently truncate | The `undecided` result |
| A replay digest that hides divergence | Rejected actions are included |

## Complexity Tracking

None.
