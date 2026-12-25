# Implementation Plan: R03-G18-02 — Wavefront Weaver: deterministic solver, proof and replay

**Branch**: `r03-g18-02-deterministic-solver-proof-and-repl` (spec directory only; work on `main`)

**Date**: 2026-12-25 | **Spec**: [spec.md](spec.md)

## Summary

Add an exact, budgeted solver to `WavefrontWeaverCore` in two steps over one work budget, both shared and unchanged:

1. `ProductSearch.run` enumerates the placements (cell index per movable source, phase per tunable source) with the
   field's prefix-sound `firstViolation`, counting every weaving placement and keeping the refutation as the
   certificate (uniqueness and impossibility proof).
2. If a placement weaves, `PuzzleShortestPath.search` walks the play's own moves from the start, over an internal
   packed puzzle, to the first woven state: the shortest move list (the witness) or `stranded` when none is reachable.

A contrast from `PuzzleContrast`, a witness checker, an independent certificate checker and a replay digest over
`PuzzleReplay` complete the feature. One additive edit gives `WavefrontWeaverPuzzle` its board rule. Every expected
value comes from an independent Python model (`.autonomy/private/lead-scripts/g1802/`).

## Technical Context

- **Language/Version:** Swift 6 (strict concurrency; pure value types, `Sendable`).
- **Dependencies:** R03-G18-01's Core (`WavefrontWeaverLevel`, `WeaveState`, `WavefrontWeaverField`,
  `WavefrontWeaverPlay`, `WavefrontWeaverPuzzle`, `WeaveMove`, `WeaveJudgement`); `ProductSearch`,
  `RefutationChecker`, `PuzzleShortestPath`, `PuzzleContrast`, `PuzzleReplay`, `FingerprintChain`, `PuzzleValidator`
  (VisualCoreSimulation); `DialTurn`, `GridPoint`, `LatticeAxis` (VisualCoreMath). `WavefrontWeaverCore` already
  depends on both modules, so no manifest change.
- **Storage:** none. Witnesses and certificates are values; R03-G18-03 stores them.
- **Host testing:** `swift test --package-path Packages/ExperiencesRound03 --filter WavefrontWeaverCoreTests`.
- **Simulator testing:** `python3 scripts/xcodebuild_package.py --package Packages/ExperiencesRound03 --scheme
  ExperiencesRound03-Package --destination sim-27.2|sim-26.5 --action test --only-testing WavefrontWeaverCoreTests`.
- **XcodeGen target links:** none. The app links Wavefront Weaver only at its integration gate X-R03-G18.
- **Target platforms:** iOS 26+, with a macOS 15 host.
- **Performance goals:** each test class under 30 s on the host (measured, not asserted on CI); work counted in nodes
  and discovered states, never timed. The largest fixture (`r03-g18-duo`) needs 1,405 nodes and 3,512 states; the
  seeded levels at most 301 + 1,231. The enumeration of a worst legal level (4 movable, tunable sources on 64 cells)
  could need up to 768⁴ nodes; the budget, not the level size, bounds it, and an unfinished search is `undecided`.
- **Memory budget (arithmetic):** the enumeration holds one prefix (at most 8 Int) and the certificate (at most 65,536
  entries of about 88 bytes, ≈ 5.8 MB). The breadth-first step holds per discovered state one packed `UInt64`, one
  hash-table slot and two `Int32` parent records, about 40 bytes with table slack: at the default budget of 4,000,000
  at most ≈ 160 MB, measured once on the host and never asserted on CI. Curriculum levels (R03-G18-03) are expected
  to need far fewer states (budget at most 60 moves).
- **Constraints:** deterministic, no clock, no random source; no existing behaviour or pin changes.
- **Scale/Scope:** 2 game source files, 1 additive puzzle edit, 2 game test files; README and the testing doc.

## Constitution Check

| Principle | Check | Result |
|---|---|---|
| I Proven renderer only | No rendering. | PASS |
| II App-neutral public API | No shared change; game types stay in the game module. | PASS |
| II-a Preserve the reference | Untouched; the reference regression runs in two chunks. | PASS |
| III GPU lifecycle and threads | Pure values; closures are non-escaping. | PASS |
| IV Host-testable, test-first | Plain enumeration, independent breadth-first search, tampered certificates, model values. | PASS |
| V Implementation before devices | No device items. | PASS |
| VI Evidence over assertion | Witness replay, enumeration, certificates, digest pinned on 3 platforms. | PASS |
| VII Native, accessible UI | No UI. | PASS |
| VIII Public APIs, privacy | Pure Swift. | PASS |
| IX Bounded untrusted input | Budget and start boards validated with typed errors before work; memory bounded by budget. | PASS |
| X Licensing and provenance | Original; enumeration with refutation and breadth-first search are textbook. | PASS |
| XI One app | No target or scheme. | PASS |
| XII One purchase, no advertising | Unaffected. | PASS |
| XIII Code-driven visuals | No visuals. | PASS |

Post-design re-check: unchanged, every principle passes.

## Architecture and flow

```text
VisualCoreMath / VisualCoreSimulation (unchanged)
  DialTurn · GridPoint · LatticeAxis · ProductSearch.run · RefutationChecker.verify
  PuzzleShortestPath.search · PuzzleContrast.first · PuzzleReplay · FingerprintChain · PuzzleValidator

WavefrontWeaverCore
  WavefrontWeaverPuzzle.isBoard(state)  (additive, lead): lengths, inside, no rock, distinct, phases 0 … 11, pins
  WavefrontWeaverSolver.solve(level, start, budget)  validate → WeaveSolverError r3-g18.solver (budget first)
    sizes = WavefrontWeaverField.domainSizes(level)
    search = ProductSearch.run(sizes, budget, keepLimit: 65,536, violated: firstViolation(level, prefix:))
      unfinished → undecided(work) · 0 solutions → unsolvable(work, certificate)
    rest = budget − search.work; rest 0 → undecided(search.work)
    walk = PuzzleShortestPath.search(PackedWeavePuzzle(level), from: pack(start), budget: rest,
                                     isGoal: physicalJudge(unpack(code)) == woven)
      exhausted → stranded(count, reachable, work, certificate) · unfinished → undecided(work)
      found(moves, target, explored) → re-check physicalJudge(target) else undecided
    contrast = PuzzleContrast.first(WavefrontWeaverPuzzle(level:), from: target) { physicalJudge ≠ woven ? it : nil }
    → trivial | solved(witness)
  PackedWeavePuzzle (internal): state UInt64 (per source 6 bits cell index + 4 bits phase);
    moves / apply decode → WavefrontWeaverField.moves / applied → encode
  WavefrontWeaverReplay
    digest(level, actions) = PuzzleReplay.digest(WavefrontWeaverPlay(level:), apply, play.fingerprint)
    actions(for:in:) · verify(level, witness) · verifyCertificate(level, certificate) · pipelineParts(witness)
```

Package dependency graph unchanged: `WavefrontWeaverCore` → VisualCoreMath, VisualCoreSimulation. No context
lifecycle (no GL). CPU renderer isolation: the solver reads integer cells and phases and the field's exact judgement
only, never render state, wave shells, heightfields or colours.

## Public API (contract)

See [contracts/wavefront-weaver-solver.md](contracts/wavefront-weaver-solver.md); the data is in
[data-model.md](data-model.md).

## Project Structure

```text
Packages/ExperiencesRound03/WavefrontWeaver/Core/WavefrontWeaverPuzzle.swift               edit (lead)
Packages/ExperiencesRound03/WavefrontWeaver/Core/WavefrontWeaverSolver.swift               new (agent A)
Packages/ExperiencesRound03/WavefrontWeaver/CoreTests/WavefrontWeaverSolverTests.swift     new (agent A)
Packages/ExperiencesRound03/WavefrontWeaver/Core/WavefrontWeaverReplay.swift               new (agent B)
Packages/ExperiencesRound03/WavefrontWeaver/CoreTests/WavefrontWeaverReplayTests.swift     new (agent B)
README.md, docs/automatedtesting.md                                                         lead
```

The committed R03-G18-01 files and their pins are not touched except the additive `isBoard`. The tests reuse
R03-G18-01's fixtures (read-only) and add their own levels in their own files.

## Fail-closed paths and numeric stability

- **Request validation:** a budget outside 1 … 100,000,000 → `WeaveSolverError.budget` (`r3-g18.solver`) before any
  work; then a start that is not a board → `.start("board")`.
- **Shared steps:** a `ProductSearchError` budget refusal throws `.budget(budget)`; any other refusal maps to
  `undecided(work: 0)`. A `ShortestPathError` (only a budget below 1, which the remaining-budget check excludes) gives
  `undecided(work: searchWork)`.
- **Packing:** cells ≤ 64 fit 6 bits, phases 0 … 11 fit 4 bits, 4 sources fit 40 bits; a state that cannot be packed
  (never a board) gives `undecided`, never a trap.
- **Integers:** distances 0 … 9, arrivals and phases 0 … 11, counts at most 768⁴ (fits `Int`); `ProductSearch`'s count
  saturates; no floating point enters the solver.
- **Witness re-check:** the target is re-judged by `physicalJudge`; a contradiction is `undecided`, never a wrong
  witness.

## Compile and test plan

1. Game host: `WavefrontWeaverCoreTests` → `host-core` (then `-r2`, the digest pin, `-r3`).
2. Game simulators: `core-27` and `core-26`, run as a parallel runtime pair.
3. `documented-api` for the new and edited files; `api` (no baseline change).
4. CI mirror: the round-three host-test group c, which filters `WavefrontWeaver`.
5. The reference regression in two chunks, the script tests on their own, `docs`, and the catalog check last.

Deterministic fixture format: small levels built in Swift inside the tests through `WavefrontWeaverLevel`'s
initializer: R03-G18-01's ten fixtures, the spec's counterexample levels (`r03-g18-cx-strand`, `r03-g18-cx-flag`,
`r03-g18-cx-tight`) and the model's 20 seeded `r03-g18-sf-*` levels (research S7; budget 30 each). The plain
enumeration runs over every placement with the R03-G18-01 plain evaluation only; the plain breadth-first search is
written in the tests over `WavefrontWeaverField.moves` and `applied`. Values are pinned by the RECORD rule: predicted
by the model, two agreeing host runs, then pinned. The pinned 23-action replay list is spec §Model predictions'.

Device automation prepared but disabled: none, since this is pure logic.

## Parallel work and ownership

| Owner | Files | Hands over |
|---|---|---|
| Lead | `WavefrontWeaverPuzzle.swift` (additive `isBoard`, written first) | board rule |
| A | `WavefrontWeaverSolver.swift`, `WavefrontWeaverSolverTests.swift` | solver; enumeration, BFS, budget, counterexamples, predictions, board tests, `WeaveSolverFixtures` |
| B | `WavefrontWeaverReplay.swift`, `WavefrontWeaverReplayTests.swift` | replay, checkers, certify agreement, digest |

One writer per file. Agents draft in scratchpad copies and never build or commit; B writes against the contract and
uses A's fixtures. The lead installs, builds, pins, ticks and commits and writes the documents.

## Pre-mortem: wave mathematics visual complexity

*Failure imagined:* the curriculum ships a level presented as having one weaving placement that has several, a level
marked impossible that a player weaves, a level promised solvable whose placement no player can walk to, or a hint
whose moves are longer than needed.

*Causes guarded against:*

- Pruning on undecided sources: the enumeration judges prefixes with the field's decided-source rule only, and every
  count is compared with a plain enumeration of every placement.
- A reachable solution confused with an existing one (counterexample 1): `stranded` is its own result, and
  `r03-g18-cx-strand` must report 1 placement and 1 reachable state.
- A flag trusted instead of physics (counterexample 2): the goal is `physicalJudge`, and `r03-g18-cx-flag` must give a
  1-turn witness with `contradictsFlag` true.
- A witness that does not fit the budget (counterexample 3): the checker replays the play with the level budget.
- A move list that is not shortest: the breadth-first step is compared with an independent breadth-first search in the
  tests and with `PuzzleValidator`.
- Visual complexity in later gates (expanding wave shells, Fourier curve meshes, interference heightfields, emissive
  colour): the truth is integer cells, integer phases and arrivals on a ring of 12; the renderer of R03-G18-04 only
  portrays them, and no animation or shading can change a verdict.

*Residual risk:* a breadth-first walk on a large level can need many states; the budget makes it `undecided`, and
R03-G18-03 must choose levels the solver decides.

## Rollback

Revert the commits. The puzzle edit only adds a declaration, so the field's bytes and every earlier game are unchanged.

## Complexity Tracking

None.
