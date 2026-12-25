# Implementation Plan: R03-G15-02 — Interference Orchard: deterministic solver, proof and replay

**Branch**: `r03-g15-02-deterministic-solver-proof-and-repl` (spec directory only; work on `main`) | **Date**:
2026-12-25 | **Spec**: [spec.md](spec.md)

## Summary

Add the exact solver of Interference Orchard to `InterferenceOrchardCore`. It enumerates the power (a line of 4) and
phase (a ring of 12) of every turnable emitter in odometer order through the shared `CheapestDialSearch.run`, judges
every full dial vector with the field's `firstViolation`, keeps the cheapest solution by move count, lists the witness
turns dial by dial, finds the contrast with the shared `PuzzleContrast` and returns the shared refutation certificate.
A replay file hashes play states through `PuzzleReplay` and re-checks witnesses and certificates from the public rules
only.

Reuse audit (owner ruling of 2026-12-03): the search-and-keep body was lifted at R03-G11-02 (`CheapestDialSearch`,
which already takes a `wraps` flag per entry), the keeper and contrast search at R03-G07-02, the replay loop at
R03-G06-02, the search and certificate at R03-G03-02, and the ring and line cost rows and steps at R03-G09-02 and
R03-G11-02. Surface Sonata (R03-G14-02) already calls the same step with the same sizes; this game supplies only the
mapping from its emitters and actions to these pieces (research S2). No shared code changes; the API baseline is
untouched.

## Technical Context

- **Language/Version:** Swift 6 (strict concurrency; pure value types, `Sendable`).
- **Dependencies:** R03-G15-01's Core (`InterferenceOrchardLevel`, `OrchardSetting`, `InterferenceOrchardField`,
  `InterferenceOrchardPlay`, `InterferenceOrchardPuzzle`); `CheapestDialSearch`, `ProductSearch`,
  `RefutationChecker`, `FingerprintChain`, `PuzzleContrast`, `PuzzleReplay`, `PuzzleValidator`
  (VisualCoreSimulation); `DialTurn` (VisualCoreMath). `InterferenceOrchardCore` already depends on both modules
  (`Packages/ExperiencesRound03/Package.swift`), so no manifest change.
- **Storage:** none. Witnesses and certificates are values; R03-G15-03 stores them.
- **Host testing:** `swift test --package-path Packages/ExperiencesRound03 --filter InterferenceOrchardCoreTests`.
- **Simulator testing:** `python3 scripts/xcodebuild_package.py --package Packages/ExperiencesRound03 --scheme
  ExperiencesRound03-Package --destination sim-27.2|sim-26.5 --action test --only-testing InterferenceOrchardCoreTests`.
- **XcodeGen target links:** none. The app links Interference Orchard only at its integration gate X-R03-G15.
- **Target platforms:** iOS 26+, with a macOS 15 host.
- **Performance goals:** each test class under 30 s on the host (measured, not asserted on CI); work counted in nodes,
  never timed. Every intensity depends on every emitter, so no prefix is decided early and the work is fixed by the
  turnable emitter count: 53 (1 emitter), 2,549 (2) or 122,357 (3) nodes, each full vector one `firstViolation` call
  (at most 12 spots × 4 emitters table look-ups). The default budget of 4,000,000 always decides a legal level. Only
  `r03-g15-grove` has 3 turnable emitters; it is solved once per suite.
- **Memory budget (arithmetic):** one prefix (at most 6 Int), the cost table (at most 3 · (4 + 12) entries), the
  cheapest vector and the certificate. The certificate lists every setting: at most 48³ = 110,592 entries, each a
  `RefutationEntry` (an inline stride of about 24 bytes) holding a heap array of 6 Int (a 32-byte header plus 48 bytes,
  rounded to 96 by the allocator), so at most about 110,592 · 120 B ≈ 13.3 MB for `r03-g15-grove`, and 2,304 · 120 B ≈
  0.3 MB for any two-emitter level. The limit of 131,072 entries caps it at about 15.7 MB. The plan measures nothing on
  CI.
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
| X Licensing and provenance | Original; bounded enumeration with a refutation is textbook search. | PASS |
| XI One app | No target or scheme. | PASS |
| XII One purchase, no advertising | Unaffected. | PASS |
| XIII Code-driven visuals | No visuals. | PASS |

Post-design re-check: unchanged, every principle passes.

## Architecture and flow

```text
VisualCoreMath / VisualCoreSimulation (unchanged)
  RingTurns · DialTurn · CheapestDialSearch.run · ProductSearch · RefutationChecker.verify
  PuzzleContrast.first · PuzzleReplay · FingerprintChain · PuzzleValidator

InterferenceOrchardCore
  InterferenceOrchardPuzzle.isBoard(setting)  (additive): one power 0 … 3 and phase 0 … 11 per emitter, pins at level
  InterferenceOrchardSolver.solve(level, start, budget)  validate → OrchardSolverError r3-g15.solver (budget first)
    emitters = InterferenceOrchardField.variables(level)       (turnable emitters ascending, 1 … 3)
    sizes = [4, 12] per emitter; wraps = [false, true] per emitter
    start = [power, phase] per emitter of the start board
    violated(prefix) = prefix shorter than 2n ? nil : firstViolation(level, prefix: [12·e₂ᵢ + e₂ᵢ₊₁])
    outcome = CheapestDialSearch.run(…, keepLimit: 131,072); target = setting(level, values: converted best)
    re-check target (firstViolation of the full vector, physicalJudge) else undecided
    moves = outcome.steps → DialTurn(control: 2·emitters[i / 2] + i % 2, direction: delta)
    contrast = PuzzleContrast.first(Puzzle(level:), from: target) { physicalJudge ≠ solved ? it : nil }
    → trivial | solved(witness) | unsolvable(work, certificate) | undecided(work)
  InterferenceOrchardReplay
    digest(level, actions) = PuzzleReplay.digest(InterferenceOrchardPlay(level:), apply, play.fingerprint)
    actions(for:in:) · verify(level, witness) · verifyCertificate(level, certificate) · pipelineParts(witness)
```

Package dependency graph unchanged: `InterferenceOrchardCore` → VisualCoreMath, VisualCoreSimulation. No context
lifecycle (no GL). CPU renderer isolation: the solver reads integer settings and the field's exact judgement only,
never render state or the time-varying beams the scene will draw.

## Public API (contract)

See [contracts/interference-orchard-solver.md](contracts/interference-orchard-solver.md); the data is in
[data-model.md](data-model.md).

## Project Structure

```text
Packages/ExperiencesRound03/InterferenceOrchard/Core/InterferenceOrchardPuzzle.swift                edit (lead)
Packages/ExperiencesRound03/InterferenceOrchard/Core/InterferenceOrchardSolver.swift                new (agent A)
Packages/ExperiencesRound03/InterferenceOrchard/CoreTests/InterferenceOrchardSolverTests.swift      new (agent A)
Packages/ExperiencesRound03/InterferenceOrchard/Core/InterferenceOrchardReplay.swift                new (agent B)
Packages/ExperiencesRound03/InterferenceOrchard/CoreTests/InterferenceOrchardReplayTests.swift      new (agent B)
README.md, docs/automatedtesting.md                                                                  lead
```

The committed R03-G15-01 files and their pins are not touched except the additive `isBoard`. `isBoard` is tested in
the solver tests. The tests reuse R03-G15-01's `InterferenceOrchardTestFixtures` (read-only) and add their own levels
in their own files.

## Fail-closed paths and numeric stability

- **Request validation:** a budget outside 1 … 100,000,000 → `OrchardSolverError.budget` (`r3-g15.solver`) before any
  work; then a start that is not a board (`InterferenceOrchardPuzzle.isBoard`) → `.start("board")`.
- **Shared step:** `CheapestDialSearch.run` returns nil only for a bad shape (impossible for board indices); the
  solver then answers `undecided(work: 0)`. A `ProductSearchError` budget refusal throws
  `OrchardSolverError.budget(budget)`; any other refusal maps to `undecided(work: 0)` (as in R03-G14-02).
- **Budget:** counted per node; past it the outcome is unfinished and the game reports `undecided(work:)`.
- **Integers:** intensities are sums of at most 4 · 3 · 16 = 192 in magnitude (R03-G15-01's bound); powers 0 … 3,
  phases 0 … 11; move counts at most 3 · (3 + 6) = 27; counts at most 110,592, never saturating.
  `PuzzleReplay.digest` hashes 64-character fingerprints only. No floating point enters the solver (the cosine table
  is a committed integer table).
- **Witness re-check:** the target is re-judged by `firstViolation` of the full vector and by `physicalJudge`; a
  contradiction is reported as `undecided`, never as a wrong witness, and the brute-force tests prove it never happens.
- **A step outside the entries or a direction other than ±1** (never expected) gives `undecided`, never a trap.

## Compile and test plan

1. Game host: `InterferenceOrchardCoreTests` → `host-core` (then `-r2` after the digest pin).
2. Game simulators: `core-27` and `core-26`, run as a parallel runtime pair.
3. `documented-api` for the new and edited files.
4. CI mirror: the round-three host-test group that filters `InterferenceOrchard`.
5. The VisualCore host baseline (`baseline-host`), the reference regression in two chunks, the script tests on their
   own, `docs`, and the catalog check last.

Deterministic fixture format: small levels built in Swift inside the tests through `InterferenceOrchardLevel`'s
initializer: R03-G15-01's ten fixtures, the spec's counterexample levels (`r03-g15-cx-flag`, `r03-g15-cx-stop`; the
first counterexample is R03-G15-01's `r03-g15-cx-off`), the keeper levels `r03-g15-cx-keep` and `r03-g15-cx-cheap`,
the no-contrast level `r03-g15-cx-still`, and the model's 20 seeded `r03-g15-sf-*` levels (research S7; 48 or 2,304
settings each). The brute force runs over every setting through `setting(_:values:)` with `physicalJudge` only.
Values are pinned by the RECORD rule: predicted (the independent model of 2026-12-25,
`.autonomy/private/lead-scripts/g1502/`), two agreeing host runs, then pinned.

The pinned 20-action replay list on `r03-g15-fx-small` (budget 8, emitter 2 pinned) is spec §Model predictions' list:

| # | Action | Expected |
|---|---|---|
| 1 | undo, tick 0 | refused `nothingToUndo` |
| 2 | redo, tick 0 | refused `nothingToRedo` |
| 3 | turn a1 +1, tick 1 | refused `powerStop` |
| 4 | turn a2 +1, tick 1 | refused `pinnedEmitter` |
| 5 | turn p3 +1, tick 1 | refused `unknownDial` |
| 6 | turn p0 +2, tick 1 | refused `badDirection` |
| 7 | turn p0 −1, tick 1 | accepted, 1 move |
| 8 | turn a0 +1, tick 1 | refused `staleTick` |
| 9 | commit, tick 2 | failed commit `unripe:0:1:`, play open |
| 10–12 | turn p0 +1, a0 +1, a1 −1, ticks 3 … 5 | accepted, 4 moves |
| 13–15 | turn p1 +1, ticks 6 … 8 | accepted, 7 moves |
| 16 | turn p1 −1, tick 9 | accepted, 8 moves (the solving setting `fxSolution`) |
| 17 | turn `a01` +1, tick 10 | refused `unknownDial` (leading zero) |
| 18 | turn p0 +1, tick 10 | refused `budgetExhausted` |
| 19 | commit, tick 11 | solved |
| 20 | undo, tick 12 | refused `levelEnded` |

Device automation prepared but disabled: none, since this is pure logic.

## Parallel work and ownership

| Owner | Files | Hands over |
|---|---|---|
| Lead | `InterferenceOrchardPuzzle.swift` (additive `isBoard`, written first) | board rule |
| A | `InterferenceOrchardSolver.swift`, `InterferenceOrchardSolverTests.swift` | solver; brute force, BFS, budget, counterexamples, predictions, board tests |
| B | `InterferenceOrchardReplay.swift`, `InterferenceOrchardReplayTests.swift` | replay, checkers, certify agreement, digest |

One writer per file. Agents draft in scratchpad copies and never build or commit; B writes against the contract. The
lead installs, builds, pins, ticks and commits and writes the documents.

## Pre-mortem: wave mathematics visual complexity

*Failure imagined:* the curriculum ships an orchard presented as having one solving setting that has two, a level
marked impossible that a player solves, or a witness that turns a power dial past its stop.

*Causes guarded against:*

- A power treated as a ring (counterexample 1): costs come from `RingTurns` with `wraps` false for power entries, are
  compared with `PuzzleValidator`'s breadth-first shortest path, and `r03-g15-cx-off` must give 3 turns (a0 −1 three
  times), not 1.
- A flag trusted instead of physics (counterexample 2): the search judges with `firstViolation` (the physical
  judgement), and `r03-g15-cx-flag` must give a 5-turn witness with `contradictsFlag` true.
- A contrast that is no rejection (counterexample 3): `PuzzleContrast.first` skips moves that still solve, and
  `r03-g15-cx-stop` must give p0 +1, not a0 −1.
- An off emitter read as one solution: the count is in settings (spec clarification 6), and `r03-g15-cx-off` must
  report 12 and not unique; R03-G15-03 decides what the player sees as unique.
- A budget cut taken as proof: `undecided` is distinct, and the checker refuses a gap.
- A solver and checker sharing a bug: the checker judges dead ends with `violates` per named constraint, and the brute
  force uses only `physicalJudge`.
- Visual complexity in later gates (overlapping beams, Fourier curve meshes, interference heightfields, emissive
  spectral cells): the truth is integer dial settings summed over an integer cosine table; the renderer of R03-G15-04
  only portrays them, and no animation of the beams, shading or glow can change a verdict.

*Residual risk:* the three-emitter certificate is large (110,592 entries, about 13 MB); it is held only for the solve
call and the curriculum (R03-G15-03) can keep levels at two turnable emitters where the proof must be stored.

## Rollback

Revert the commits. The puzzle edit only adds a declaration, so the field's bytes (the R03-G15-01 judgement digest
and readout hash) and every earlier game are unchanged.

## Complexity Tracking

None.
