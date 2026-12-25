# Implementation Plan: R03-G16-02 — Color Vaults: deterministic solver, proof and replay

**Branch**: `r03-g16-02-deterministic-solver-proof-and-repl` (spec directory only; work on `main`) | **Date**:
2026-12-25 | **Spec**: [spec.md](spec.md)

## Summary

Add the exact solver of Color Vaults to `ColorVaultsCore`. It searches the shift (a ring of 12) of every turnable gate
in odometer order through the shared `CheapestDialSearch.run`, ends a branch where the field's prefix-sound
`firstViolation` reports a decided failure (the source's constraint propagation + backtracking), keeps the cheapest
solution by move count, lists the witness turns gate by gate, finds the contrast with the shared `PuzzleContrast` and
returns the shared refutation certificate. A replay file hashes play states through `PuzzleReplay` and re-checks
witnesses and certificates from the public rules only.

Reuse audit (owner ruling of 2026-12-03): the search-and-keep body was lifted at R03-G11-02 (`CheapestDialSearch`,
which takes a `wraps` flag per entry), the keeper and contrast search at R03-G07-02, the replay loop at R03-G06-02,
the search and certificate at R03-G03-02, and the ring cost rows and steps at R03-G09-02 and R03-G11-02. Spectrum
Garden (R03-G13-02) already calls the same step with rings of 12 and a prefix-sound judgement; this game supplies only
the mapping from its gates and actions to these pieces (research S2). No shared code changes; the API baseline is
untouched.

## Technical Context

- **Language/Version:** Swift 6 (strict concurrency; pure value types, `Sendable`).
- **Dependencies:** R03-G16-01's Core (`ColorVaultsLevel`, `VaultSetting`, `ColorVaultsField`, `ColorVaultsPlay`,
  `ColorVaultsPuzzle`); `CheapestDialSearch`, `ProductSearch`, `RefutationChecker`, `FingerprintChain`,
  `PuzzleContrast`, `PuzzleReplay`, `PuzzleValidator` (VisualCoreSimulation); `DialTurn` (VisualCoreMath).
  `ColorVaultsCore` already depends on both modules (`Packages/ExperiencesRound03/Package.swift`), so no manifest
  change.
- **Storage:** none. Witnesses and certificates are values; R03-G16-03 stores them.
- **Host testing:** `swift test --package-path Packages/ExperiencesRound03 --filter ColorVaultsCoreTests`.
- **Simulator testing:** `python3 scripts/xcodebuild_package.py --package Packages/ExperiencesRound03 --scheme
  ExperiencesRound03-Package --destination sim-27.2|sim-26.5 --action test --only-testing ColorVaultsCoreTests`.
- **XcodeGen target links:** none. The app links Color Vaults only at its integration gate X-R03-G16.
- **Target platforms:** iOS 26+, with a macOS 15 host.
- **Performance goals:** each test class under 30 s on the host (measured, not asserted on CI); work counted in nodes,
  never timed. A legal level has at most 4 turnable gates, so the search visits at most 1 + 12 + 144 + 1,728 + 20,736 =
  22,621 nodes, each one `firstViolation` call (O(chambers²) with at most 12 chambers and 21 walls). The pruning
  usually cuts far more: `r03-g16-quad` (4 gates) takes 193 nodes, `r03-g16-fx-small` (3 gates) 37. The default budget
  of 4,000,000 always decides a legal level.
- **Memory budget (arithmetic):** one prefix (at most 4 Int), the cost table (at most 4 · 12 entries), the cheapest
  vector and the certificate. The certificate holds at most one entry per leaf: at most 12⁴ = 20,736 entries, each a
  `RefutationEntry` (an inline stride of about 24 bytes) holding a heap array of at most 4 Int (a 32-byte header plus
  32 bytes, rounded to 64 by the allocator), so at most about 20,736 · 88 B ≈ 1.8 MB, within the limit of 32,768
  entries (≈ 2.9 MB). The plan measures nothing on CI.
- **Constraints:** deterministic, no clock, no random source; no existing behaviour or pin changes.
- **Scale/Scope:** 2 game source files, 1 additive puzzle edit, 2 game test files; README and the testing doc.

## Constitution Check

| Principle | Check | Result |
|---|---|---|
| I Proven renderer only | No rendering. | PASS |
| II App-neutral public API | No shared change; game types stay in the game module. | PASS |
| II-a Preserve the reference | Untouched; the reference regression runs in two chunks. | PASS |
| III GPU lifecycle and threads | Pure values; closures are non-escaping. | PASS |
| IV Host-testable, test-first | Brute force, breadth-first counts, tampered certificates, predictions from a model. | PASS |
| V Implementation before devices | No device items. | PASS |
| VI Evidence over assertion | Witness replay, brute force, certificates, digest pinned on 3 platforms. | PASS |
| VII Native, accessible UI | No UI. | PASS |
| VIII Public APIs, privacy | Pure Swift. | PASS |
| IX Bounded untrusted input | Budget and start boards validated with typed errors before work. | PASS |
| X Licensing and provenance | Original; backtracking with a refutation is textbook search. | PASS |
| XI One app | No target or scheme. | PASS |
| XII One purchase, no advertising | Unaffected. | PASS |
| XIII Code-driven visuals | No visuals. | PASS |

Post-design re-check: unchanged, every principle passes.

## Architecture and flow

```text
VisualCoreMath / VisualCoreSimulation (unchanged)
  RingTurns · DialTurn · CheapestDialSearch.run · ProductSearch · RefutationChecker.verify
  PuzzleContrast.first · PuzzleReplay · FingerprintChain · PuzzleValidator

ColorVaultsCore
  ColorVaultsPuzzle.isBoard(setting)  (additive): one shift 0 … 11 per chamber, shift 0 for the outer vault, pins at
                                       level values
  ColorVaultsSolver.solve(level, start, budget)  validate → VaultSolverError r3-g16.solver (budget first)
    gates = ColorVaultsField.variables(level)                 (turnable gates ascending, 1 … 4)
    sizes = [12] per gate; wraps = [true] per gate; start = start.shifts[gate] per gate
    violated(prefix) = ColorVaultsField.firstViolation(level, prefix: prefix)   (every prefix, the root included)
    outcome = CheapestDialSearch.run(…, keepLimit: 32,768); target = setting(level, values: best)
    re-check target (firstViolation of the full vector, physicalJudge) else undecided
    moves = outcome.steps → DialTurn(control: gates[index], direction: delta)
    contrast = PuzzleContrast.first(Puzzle(level:), from: target) { physicalJudge ≠ solved ? it : nil }
    → trivial | solved(witness) | unsolvable(work, certificate) | undecided(work)
  ColorVaultsReplay
    digest(level, actions) = PuzzleReplay.digest(ColorVaultsPlay(level:), apply, play.fingerprint)
    actions(for:in:) · verify(level, witness) · verifyCertificate(level, certificate) · pipelineParts(witness)
```

Package dependency graph unchanged: `ColorVaultsCore` → VisualCoreMath, VisualCoreSimulation. No context lifecycle
(no GL). CPU renderer isolation: the solver reads integer settings and the field's exact judgement only, never render
state, glyphs or the light tubes the scene will draw.

## Public API (contract)

See [contracts/color-vaults-solver.md](contracts/color-vaults-solver.md); the data is in
[data-model.md](data-model.md).

## Project Structure

```text
Packages/ExperiencesRound03/ColorVaults/Core/ColorVaultsPuzzle.swift                edit (lead)
Packages/ExperiencesRound03/ColorVaults/Core/ColorVaultsSolver.swift                new (agent A)
Packages/ExperiencesRound03/ColorVaults/CoreTests/ColorVaultsSolverTests.swift      new (agent A)
Packages/ExperiencesRound03/ColorVaults/Core/ColorVaultsReplay.swift                new (agent B)
Packages/ExperiencesRound03/ColorVaults/CoreTests/ColorVaultsReplayTests.swift      new (agent B)
README.md, docs/automatedtesting.md                                                  lead
```

The committed R03-G16-01 files and their pins are not touched except the additive `isBoard`. `isBoard` is tested in
the solver tests. The tests reuse R03-G16-01's `ColorVaultsTestFixtures` (read-only) and add their own levels in their
own files.

## Fail-closed paths and numeric stability

- **Request validation:** a budget outside 1 … 100,000,000 → `VaultSolverError.budget` (`r3-g16.solver`) before any
  work; then a start that is not a board (`ColorVaultsPuzzle.isBoard`) → `.start("board")`.
- **Shared step:** `CheapestDialSearch.run` returns nil only for a bad shape (impossible for board indices); the
  solver then answers `undecided(work: 0)`. A `ProductSearchError` budget refusal throws `VaultSolverError.budget(
  budget)`; any other refusal maps to `undecided(work: 0)` (as in R03-G15-02).
- **Budget:** counted per node; past it the outcome is unfinished and the game reports `undecided(work:)`.
- **Integers:** hues and shifts 0 … 11 on the ring; move counts at most 4 · 6 = 24; counts at most 20,736, never
  saturating. `PuzzleReplay.digest` hashes 64-character fingerprints only. No floating point enters the solver.
- **Witness re-check:** the target is re-judged by `firstViolation` of the full vector and by `physicalJudge`; a
  contradiction is reported as `undecided`, never as a wrong witness, and the brute-force tests prove it never happens.
- **A step outside the entries or a direction other than ±1** (never expected) gives `undecided`, never a trap.

## Compile and test plan

1. Game host: `ColorVaultsCoreTests` → `host-core` (then `-r2` after the digest pin).
2. Game simulators: `core-27` and `core-26`, run as a parallel runtime pair.
3. `documented-api` for the new and edited files.
4. CI mirror: the round-three host-test group c, which filters `ColorVaults`.
5. The reference regression in two chunks, the script tests on their own, `docs`, and the catalog check last (the
   VisualCore host baseline is not rerun: no shared change).

Deterministic fixture format: small levels built in Swift inside the tests through `ColorVaultsLevel`'s initializer:
R03-G16-01's ten fixtures, the spec's counterexample levels (`r03-g16-cx-flag`, `r03-g16-cx-still`; the first
counterexample is R03-G16-01's `r03-g16-cx-nest`), and the model's 20 seeded `r03-g16-sf-*` levels (research S7; 12,
144 or 1,728 settings each). The brute force runs over every setting through `setting(_:values:)` with
`physicalJudge` only. Values are pinned by the RECORD rule: predicted (the independent model of 2026-12-25,
`.autonomy/private/lead-scripts/g1602/`), two agreeing host runs, then pinned.

The pinned 21-action replay list on `r03-g16-fx-small` (budget 10, gates 1, 5, 6 pinned) is spec §Model predictions'
list:

| # | Action | Expected |
|---|---|---|
| 1 | undo, tick 0 | refused `nothingToUndo` |
| 2 | redo, tick 0 | refused `nothingToRedo` |
| 3 | turn g1 +1, tick 1 | refused `pinnedGate` |
| 4 | turn g7 +1, tick 1 | refused `unknownGate` |
| 5 | turn g2 +2, tick 1 | refused `badDirection` |
| 6 | turn g2 +1, tick 1 | accepted, 1 move |
| 7 | turn g3 +1, tick 1 | refused `staleTick` |
| 8 | commit, tick 2 | failed commit `unmatched:2,3,4,6:5:`, play open |
| 9–11 | turn g2 −1, ticks 3 … 5 | accepted, 4 moves |
| 12–14 | turn g3 −1, ticks 6 … 8 | accepted, 7 moves (the solving setting `fxSolution`) |
| 15–17 | turn g4 +1, g4 −1, g4 +1, ticks 9 … 11 | accepted, 10 moves |
| 18 | turn g4 −1, tick 12 | refused `budgetExhausted` |
| 19 | undo, tick 13 | accepted, 9 moves (the solving setting) |
| 20 | commit, tick 14 | solved |
| 21 | turn g2 +1, tick 15 | refused `levelEnded` |

Device automation prepared but disabled: none, since this is pure logic.

## Parallel work and ownership

| Owner | Files | Hands over |
|---|---|---|
| Lead | `ColorVaultsPuzzle.swift` (additive `isBoard`, written first) | board rule |
| A | `ColorVaultsSolver.swift`, `ColorVaultsSolverTests.swift` | solver; brute force, BFS, budget, counterexamples, predictions, board tests |
| B | `ColorVaultsReplay.swift`, `ColorVaultsReplayTests.swift` | replay, checkers, certify agreement, digest |

One writer per file. Agents draft in scratchpad copies and never build or commit; B writes against the contract. The
lead installs, builds, pins, ticks and commits and writes the documents.

## Pre-mortem: chromatic logic visual complexity

*Failure imagined:* the curriculum ships a vault presented as having one solving setting that has two, a level marked
impossible that a player solves, or a solver that misses a solution because it pruned too early.

*Causes guarded against:*

- Pruning on undecided chambers (counterexample 1): the search judges prefixes with the field's decided-chamber rule
  only, every result is compared with a plain enumeration of every setting, and `r03-g16-cx-nest` must give a 5-turn
  witness, not `unsolvable`.
- A flag trusted instead of physics (counterexample 2): the search judges with `firstViolation` (the physical
  judgement), and `r03-g16-cx-flag` must give a 5-turn witness with `contradictsFlag` true.
- A contrast that is no rejection (counterexample 3): `PuzzleContrast.first` skips moves that still solve, and
  `r03-g16-cx-still` must give g1 −1, not g1 +1.
- A ring read the long way: costs come from `RingTurns` (`wraps` true), compared with `PuzzleValidator`'s
  breadth-first shortest path; `r03-g16-duo` must give g1 −1 five times, not +1 seven times.
- A budget cut taken as proof: `undecided` is distinct, and the checker refuses a gap.
- A solver and checker sharing a bug: the checker judges dead ends with `violates` per named constraint, and the brute
  force uses only `physicalJudge`.
- Visual complexity in later gates (refracted pools, procedural glass polygons, spline light tubes, glow, hue
  transforms and glyphs): the truth is integer shifts on Z₁₂ and a boolean light per chamber; the renderer of
  R03-G16-04 only portrays them, and no animation, refraction or glow can change a verdict.

*Residual risk:* a level whose witness exceeds its budget (`r03-g16-deep`) is solvable but not playable within the
budget; the checker reports it and R03-G16-03 must give its levels slack.

## Rollback

Revert the commits. The puzzle edit only adds a declaration, so the field's bytes (the R03-G16-01 judgement digest and
readout hash) and every earlier game are unchanged.

## Complexity Tracking

None.
