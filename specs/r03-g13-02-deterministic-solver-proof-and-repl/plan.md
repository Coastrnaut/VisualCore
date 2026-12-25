# Implementation Plan: R03-G13-02 — Spectrum Garden: deterministic solver, proof and replay

**Branch**: `r03-g13-02-deterministic-solver-proof-and-repl` (spec directory only; work on `main`) | **Date**:
2026-12-25 | **Spec**: [spec.md](spec.md)

## Summary

Add the exact solver of Spectrum Garden to `SpectrumGardenCore`. It enumerates the turnable lamps' hues in odometer
order through the shared `CheapestDialSearch.run`, asks the light's prefix judgement (`firstViolation`) at every
prefix, keeps the cheapest solution by ring turn count, lists the witness turns by ring plans, finds the contrast with
the shared `PuzzleContrast` and returns the shared refutation certificate. A replay file hashes play states through
`PuzzleReplay` and re-checks witnesses and certificates from the public rules only.

Reuse audit (owner ruling of 2026-12-03): the search-and-keep body was lifted at R03-G11-02 (`CheapestDialSearch`),
the keeper and contrast search at R03-G07-02, the replay loop at R03-G06-02, the search and certificate at R03-G03-02,
and the ring cost rows and steps at R03-G09-02. Every dial of the garden is a ring of 12 hues, so the game supplies
only the mapping from its lamps and actions to these pieces (research S2). No shared code changes; the API baseline
is untouched.

## Technical Context

- **Language/Version:** Swift 6 (strict concurrency; pure value types, `Sendable`).
- **Dependencies:** R03-G13-01's Core (`SpectrumGardenLevel`, `GardenSetting`, `SpectrumGardenLight`,
  `SpectrumGardenPlay`, `SpectrumGardenPuzzle`); `CheapestDialSearch`, `ProductSearch`, `RefutationChecker`,
  `FingerprintChain`, `PuzzleContrast`, `PuzzleReplay`, `PuzzleValidator` (VisualCoreSimulation); `DialTurn`
  (VisualCoreMath). `SpectrumGardenCore` already depends on both modules (`Packages/ExperiencesRound03/Package.swift`),
  so no manifest change.
- **Storage:** none. Witnesses and certificates are values; R03-G13-03 stores them.
- **Host testing:** `swift test --package-path Packages/ExperiencesRound03 --filter SpectrumGardenCoreTests`.
- **Simulator testing:** `python3 scripts/xcodebuild_package.py --package Packages/ExperiencesRound03 --scheme
  ExperiencesRound03-Package --destination sim-27.2|sim-26.5 --action test --only-testing SpectrumGardenCoreTests`.
- **XcodeGen target links:** none. The app links Spectrum Garden only at its integration gate X-R03-G13.
- **Target platforms:** iOS 26+, with a macOS 15 host.
- **Performance goals:** each test class under 30 s on the host (measured, not asserted on CI); work counted in nodes,
  never timed. A full search visits at most 1 + 12 + … + 12⁵ = 271,453 nodes (5 variables), so the default budget of
  4,000,000 always decides a legal level. Each node is one `firstViolation`: at most 36 beds and 60 panes. The two
  largest fixtures (`r03-g13-tall`, `r03-g13-wide`, 248,832 settings) need 313 and 61 nodes with pruning; their brute
  force (248,832 judgements each) runs once per suite.
- **Memory budget:** one prefix (at most 5 Int), the cheapest vector, the cost table (5 · 12 entries) and the
  certificate: at most 65,536 entries of at most 5 Int (about 3 MiB worst case; at most 287 entries on the fixtures).
- **Constraints:** deterministic, no clock, no random source; no existing behaviour or pin changes.
- **Scale/Scope:** 2 game source files, 1 additive puzzle edit, 2 game test files; README and the testing doc.

## Constitution Check

| Principle | Check | Result |
|---|---|---|
| I Proven renderer only | No rendering. | PASS |
| II App-neutral public API | No shared change; game types stay in the game module. | PASS |
| II-a Preserve the reference | Untouched; the reference regression runs in two chunks. | PASS |
| III GPU lifecycle and threads | Pure values; closures are non-escaping. | PASS |
| IV Host-testable, test-first | Brute force, pruning = plain, tampered certificates, predictions from a model. | PASS |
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
VisualCoreMath / VisualCoreSimulation (unchanged)
  RingTurns · DialTurn · CheapestDialSearch.run · ProductSearch · RefutationChecker.verify
  PuzzleContrast.first · PuzzleReplay · FingerprintChain · PuzzleValidator

SpectrumGardenCore
  SpectrumGardenPuzzle.isBoard(setting)  (additive): hues.count == lamps.count, each 0 … 11, pins at level hues
  SpectrumGardenSolver.solve(level, start, budget)  validate → GardenSolverError r3-g13.solver (budget first)
    variables = SpectrumGardenLight.variables(level); sizes = [12] per variable; wraps = all true
    start[v] = the start setting's hue of lamp variables[v]   (domain index = hue)
    violated(prefix) = SpectrumGardenLight.firstViolation(level, prefix: prefix)
    outcome = CheapestDialSearch.run(…, keepLimit: 65,536); target = setting(level, values: best)
    re-check target (firstViolation of the full vector, physicalJudge) else undecided
    moves = outcome.steps → DialTurn(control: variables[index], direction: delta)
    contrast = PuzzleContrast.first(Puzzle(level:), from: target) { physicalJudge ≠ solved ? it : nil }
    → trivial | solved(witness) | unsolvable(work, certificate) | undecided(work)
  SpectrumGardenReplay
    digest(level, actions) = PuzzleReplay.digest(SpectrumGardenPlay(level:), apply, play.fingerprint)
    actions(for:) · verify(level, witness) · verifyCertificate(level, certificate) · pipelineParts(witness)
```

Package dependency graph unchanged: `SpectrumGardenCore` → VisualCoreMath, VisualCoreSimulation. No context lifecycle
(no GL). CPU renderer isolation: the solver reads integer settings and the light's exact judgement only, never render
state.

## Public API (contract)

See [contracts/spectrum-garden-solver.md](contracts/spectrum-garden-solver.md); the data is in
[data-model.md](data-model.md).

## Project Structure

```text
Packages/ExperiencesRound03/SpectrumGarden/Core/SpectrumGardenPuzzle.swift            edit (agent A)
Packages/ExperiencesRound03/SpectrumGarden/Core/SpectrumGardenSolver.swift            new (agent A)
Packages/ExperiencesRound03/SpectrumGarden/Core/SpectrumGardenReplay.swift            new (agent B)
Packages/ExperiencesRound03/SpectrumGarden/CoreTests/SpectrumGardenReplayTests.swift  new (agent B)
Packages/ExperiencesRound03/SpectrumGarden/CoreTests/SpectrumGardenSolverTests.swift  new (agent C)
README.md, docs/automatedtesting.md                                                   lead
```

The committed R03-G13-01 files and their pins are not touched except the additive `isBoard`. `isBoard` is tested in
the solver tests.

## Fail-closed paths and numeric stability

- **Request validation:** a budget outside 1 … 100,000,000 → `GardenSolverError.budget` (`r3-g13.solver`) before any
  work; then a start that is not a board (`SpectrumGardenPuzzle.isBoard`) → `.start("board")`.
- **Shared step:** `CheapestDialSearch.run` returns nil only for a bad shape (impossible for board indices); the
  solver then answers `undecided(work: 0)`. A `ProductSearchError` budget refusal throws
  `GardenSolverError.budget(budget)`; any other refusal maps to `undecided(work: 0)` (the R03-G09-02 convergence
  amendment, as in Sinewave Sculptor).
- **Budget:** counted per node; past it the outcome is unfinished and the game reports `undecided(work:)`.
- **Integers:** hues 0 … 11; turn counts at most 5 · 6 = 30; counts at most 248,832, never saturating.
  `PuzzleReplay.digest` hashes 64-character fingerprints only.
- **Witness re-check:** the target is re-judged by `firstViolation` of the full vector and by `physicalJudge`; a
  contradiction is reported as `undecided`, never as a wrong witness, and the brute-force and pruning-equals-plain
  tests prove it never happens.

## Compile and test plan

1. Game host: `SpectrumGardenCoreTests` → `host-core` (then `-r2` after the digest pin).
2. Game simulators: `core-27` and `core-26`, run as a parallel runtime pair.
3. `documented-api` for the new and edited files.
4. CI mirror: the round-three host-test group c (it filters `SpectrumGarden`).
5. The VisualCore host baseline (`baseline-host`), the reference regression in two chunks, the script tests on their
   own, `docs`, and the catalog check last.

Deterministic fixture format: small levels built in Swift inside the tests from R03-G13-01's fixtures (the ten levels
of `SpectrumGardenTestFixtures.swift`), the three spec counterexamples, `r03-g13-cx-still` and the model's 20 `sf-*`
fixtures (12 … 1,728 settings), each through `SpectrumGardenLevel`'s initializer. The brute force runs over every
hue vector through `setting(_:values:)` with `physicalJudge` only. Values are pinned by the RECORD rule: predicted (the
independent model of 2026-12-25, `.autonomy/private/lead-scripts/g1302/`), two agreeing host runs, then pinned.

The pinned 20-action replay list on `r03-g13-fx-small` (budget 9, start hues 10, 2, 1, 7, 5) is clarify Q6's list:

| # | Action | Expected |
|---|---|---|
| 1 | undo, tick 1 | refused `nothingToUndo` |
| 2 | turn r0c0 +1, tick 2 | accepted, 1 move |
| 3 | turn r1c1 +1, tick 3 | refused `pinnedLamp` |
| 4 | turn r0c1 +1, tick 4 | refused `unknownLamp` |
| 5 | turn r0c2 +2, tick 5 | refused `badDirection` |
| 6 | turn r0c2 −1, tick 2 | refused `staleTick` |
| 7 | commit, tick 6 | failed commit, play open |
| 8 | undo, tick 7 | accepted (start) |
| 9 | redo, tick 8 | accepted |
| 10 | redo, tick 9 | refused `nothingToRedo` |
| 11 | restart, tick 10 | accepted, 0 moves |
| 12–14 | turn r0c0 +1, ticks 11 … 13 | accepted |
| 15–16 | turn r0c2 −1, ticks 14, 15 | accepted, 5 moves |
| 17 | turn r2c0 +1, tick 16 | accepted, 6 moves |
| 18 | undo, tick 17 | accepted (the witness target) |
| 19 | commit, tick 18 | solved |
| 20 | turn r0c0 +1, tick 19 | refused `levelEnded` |

Device automation prepared but disabled: none, since this is pure logic.

## Parallel work and ownership

| Agent | Files | Hands over |
|---|---|---|
| A | `SpectrumGardenPuzzle.swift` (additive edit), `SpectrumGardenSolver.swift` | board rule and solver |
| B | `SpectrumGardenReplay.swift`, `SpectrumGardenReplayTests.swift` | replay, checkers, certify agreement |
| C | `SpectrumGardenSolverTests.swift` | brute force, pruning = plain, budget, counterexamples, predictions |

One writer per file. Agents draft in scratchpad copies and never build or commit; B and C write against the contract.
The lead installs, builds, pins, ticks and commits and writes the documents.

## Pre-mortem: chromatic logic visual complexity

*Failure imagined:* the curriculum ships a garden presented as having one solving setting that has two, a level marked
impossible that a player solves, or a witness longer than needed because a dial was turned the long way round.

*Causes guarded against:*

- Hues counted without the ring (counterexample 1): costs come from `RingTurns` with every `wraps` true, are compared
  with `PuzzleValidator`'s breadth-first shortest path, and `r03-g13-cx-turn-down` must give 3 turns, not 9.
- Stray flowers ignored (counterexample 2): the judgement has constraint 1, and `r03-g13-cx-together` must give hues
  1, 1, not 0, 2.
- A careless prefix judgement or a budget cut taken as proof: pruning equals plain enumeration on every small level;
  `undecided` is distinct; the checker refuses a gap; `r03-g13-cx-root` must be refuted at the root.
- A solver and checker sharing a bug: the checker judges dead ends with `violates` per named constraint, and the brute
  force uses only `physicalJudge`.
- Visual complexity in later gates (petal geometry, lens-flare bloom): the truth is integer hues on a 12-step ring;
  the renderer of R03-G13-04 only portrays them, and no glow, shading or animation can change a verdict.

*Residual risk:* a level whose certificate exceeds 65,536 entries carries no proof; with at most 248,832 settings and
pruning this is far beyond the fixtures (287 entries at most), and R03-G13-03 keeps curriculum levels under the limit.

## Rollback

Revert the commits. The puzzle edit only adds a declaration, so the light's bytes (the R03-G13-01 judgement digest and
readout hash) and every earlier game are unchanged.

## Complexity Tracking

None.
