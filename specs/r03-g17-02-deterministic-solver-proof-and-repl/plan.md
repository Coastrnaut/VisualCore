# Implementation Plan: R03-G17-02 — Photon Orchard: deterministic solver, proof and replay

**Branch**: `r03-g17-02-deterministic-solver-proof-and-repl` (spec directory only; work on `main`) | **Date**:
2026-12-25 | **Spec**: [spec.md](spec.md)

## Summary

Add the exact solver of Photon Orchard to `PhotonOrchardCore`. It searches the direction (a ring of 6) of every
turnable prism in odometer order through the shared `CheapestDialSearch.run`, ends a branch where the field's
prefix-sound `firstViolation` reports a decided failure (the source's constraint propagation + backtracking), keeps the
cheapest solution by move count, lists the witness turns prism by prism, finds the contrast with the shared
`PuzzleContrast` and returns the shared refutation certificate. A replay file hashes play states through
`PuzzleReplay` and re-checks witnesses and certificates from the public rules only.

Reuse audit (owner ruling of 2026-12-03): the search-and-keep body was lifted at R03-G11-02 (`CheapestDialSearch`,
which takes a size and a `wraps` flag per entry), the keeper and contrast search at R03-G07-02, the replay loop at
R03-G06-02, the search and certificate at R03-G03-02, and the ring cost rows and steps at R03-G09-02 and R03-G11-02.
Color Vaults (R03-G16-02) calls the same step with rings of 12; this game supplies only the mapping from its prisms and
actions to these pieces (research S2). No shared code changes; the API baseline is untouched.

## Technical Context

- **Language/Version:** Swift 6 (strict concurrency; pure value types, `Sendable`).
- **Dependencies:** R03-G17-01's Core (`PhotonOrchardLevel`, `PhotonSetting`, `PhotonOrchardField`,
  `PhotonOrchardPlay`, `PhotonOrchardPuzzle`); `CheapestDialSearch`, `ProductSearch`, `RefutationChecker`,
  `FingerprintChain`, `PuzzleContrast`, `PuzzleReplay`, `PuzzleValidator` (VisualCoreSimulation); `DialTurn`
  (VisualCoreMath). `PhotonOrchardCore` already depends on both modules (`Packages/ExperiencesRound03/Package.swift`),
  so no manifest change.
- **Storage:** none. Witnesses and certificates are values; R03-G17-03 stores them.
- **Host testing:** `swift test --package-path Packages/ExperiencesRound03 --filter PhotonOrchardCoreTests`.
- **Simulator testing:** `python3 scripts/xcodebuild_package.py --package Packages/ExperiencesRound03 --scheme
  ExperiencesRound03-Package --destination sim-27.2|sim-26.5 --action test --only-testing PhotonOrchardCoreTests`.
- **XcodeGen target links:** none. The app links Photon Orchard only at its integration gate X-R03-G17.
- **Target platforms:** iOS 26+, with a macOS 15 host.
- **Performance goals:** each test class under 30 s on the host (measured, not asserted on CI); work counted in nodes,
  never timed. A legal level has at most 4 turnable prisms, so the search visits at most 1 + 6 + 36 + 216 + 1,296 =
  1,555 nodes, each one `firstViolation` call (a beam walk over at most 64 cells per emitter, at most 4 emitters).
  The pruning usually cuts more: `r03-g17-fx-small` (3 prisms) takes 19 nodes, `r03-g17-cube` (4 prisms) 1. The
  default budget of 4,000,000 always decides a legal level.
- **Memory budget (arithmetic):** one prefix (at most 4 Int), the cost table (at most 4 · 6 entries), the cheapest
  vector and the certificate. The certificate holds at most one entry per leaf: at most 6⁴ = 1,296 entries, each a
  `RefutationEntry` (an inline stride of about 24 bytes) holding a heap array of at most 4 Int (rounded to 64 bytes by
  the allocator), so at most about 1,296 · 88 B ≈ 114 KB, within the limit of 2,048 entries (≈ 180 KB). The plan
  measures nothing on CI.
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

PhotonOrchardCore
  PhotonOrchardPuzzle.isBoard(setting)  (additive): one direction 0 … 5 per prism, pins at level values
  PhotonOrchardSolver.solve(level, start, budget)  validate → OrchardSolverError r3-g17.solver (budget first)
    prisms = PhotonOrchardField.variables(level)               (turnable prisms ascending, 1 … 4)
    sizes = [6] per prism; wraps = [true] per prism; start = start.directions[prism] per prism
    violated(prefix) = PhotonOrchardField.firstViolation(level, prefix: prefix)   (every prefix, the root included)
    outcome = CheapestDialSearch.run(…, keepLimit: 2,048); target = setting(level, values: best)
    re-check target (firstViolation of the full vector, physicalJudge) else undecided
    moves = outcome.steps → DialTurn(control: prisms[index], direction: delta)
    contrast = PuzzleContrast.first(Puzzle(level:), from: target) { physicalJudge ≠ solved ? it : nil }
    → trivial | solved(witness) | unsolvable(work, certificate) | undecided(work)
  PhotonOrchardReplay
    digest(level, actions) = PuzzleReplay.digest(PhotonOrchardPlay(level:), apply, play.fingerprint)
    actions(for:in:) · verify(level, witness) · verifyCertificate(level, certificate) · pipelineParts(witness)
```

Package dependency graph unchanged: `PhotonOrchardCore` → VisualCoreMath, VisualCoreSimulation. No context lifecycle
(no GL). CPU renderer isolation: the solver reads integer settings and the field's exact judgement only, never render
state, glyphs or the light tubes the scene will draw.

## Public API (contract)

See [contracts/photon-orchard-solver.md](contracts/photon-orchard-solver.md); the data is in
[data-model.md](data-model.md).

## Project Structure

```text
Packages/ExperiencesRound03/PhotonOrchard/Core/PhotonOrchardPuzzle.swift                edit (lead)
Packages/ExperiencesRound03/PhotonOrchard/Core/PhotonOrchardSolver.swift                new (agent A)
Packages/ExperiencesRound03/PhotonOrchard/CoreTests/PhotonOrchardSolverTests.swift      new (agent A)
Packages/ExperiencesRound03/PhotonOrchard/Core/PhotonOrchardReplay.swift                new (agent B)
Packages/ExperiencesRound03/PhotonOrchard/CoreTests/PhotonOrchardReplayTests.swift      new (agent B)
README.md, docs/automatedtesting.md                                                      lead
```

The committed R03-G17-01 files and their pins are not touched except the additive `isBoard`. `isBoard` is tested in
the solver tests. The tests reuse R03-G17-01's `OrchardFixtures` (read-only) and add their own levels in their own
files.

## Fail-closed paths and numeric stability

- **Request validation:** a budget outside 1 … 100,000,000 → `OrchardSolverError.budget` (`r3-g17.solver`) before any
  work; then a start that is not a board (`PhotonOrchardPuzzle.isBoard`) → `.start("board")`.
- **Shared step:** `CheapestDialSearch.run` returns nil only for a bad shape (impossible for board indices); the
  solver then answers `undecided(work: 0)`. A `ProductSearchError` budget refusal throws `OrchardSolverError.budget(
  budget)`; any other refusal maps to `undecided(work: 0)` (as in R03-G15-02 and R03-G16-02).
- **Budget:** counted per node; past it the outcome is unfinished and the game reports `undecided(work:)`.
- **Integers:** directions 0 … 5 on the ring, hues 0 … 11; move counts at most 4 · 3 = 12; counts at most 1,296,
  never saturating. `PuzzleReplay.digest` hashes 64-character fingerprints only. No floating point enters the solver.
- **Witness re-check:** the target is re-judged by `firstViolation` of the full vector and by `physicalJudge`; a
  contradiction is reported as `undecided`, never as a wrong witness, and the brute-force tests prove it never happens.
- **A step outside the entries or a direction other than ±1** (never expected) gives `undecided`, never a trap.

## Compile and test plan

1. Game host: `PhotonOrchardCoreTests` → `host-core` (then `-r2` after the digest pin).
2. Game simulators: `core-27` and `core-26`, run as a parallel runtime pair.
3. `documented-api` for the new and edited files.
4. CI mirror: the round-three host-test group c, which filters `PhotonOrchard`.
5. The reference regression in two chunks, the script tests on their own, `docs`, and the catalog check last (the
   VisualCore host baseline is not rerun: no shared change).

Deterministic fixture format: small levels built in Swift inside the tests through `PhotonOrchardLevel`'s initializer:
R03-G17-01's ten fixtures, the spec's counterexample levels (`r03-g17-cx-flag`, `r03-g17-cx-spare`, `r03-g17-cx-still`;
the first counterexample is R03-G17-01's `r03-g17-cx-loop`), and the model's 20 seeded `r03-g17-sf-*` levels (research
S7; 6, 36, 216 or 1,296 settings each). The brute force runs over every setting through `setting(_:values:)` with
`physicalJudge` only. Values are pinned by the RECORD rule: predicted (the independent model of 2026-12-25,
`.autonomy/private/lead-scripts/g1702/`), two agreeing host runs, then pinned.

The pinned 21-action replay list on `r03-g17-fx-small` (budget 10, prism 3 pinned, start 3, 0, 0, 3) is spec §Model
predictions' list:

| # | Action | Expected |
|---|---|---|
| 1 | undo, tick 0 | refused `nothingToUndo` |
| 2 | redo, tick 0 | refused `nothingToRedo` |
| 3 | turn p3 +1, tick 1 | refused `pinnedPrism` |
| 4 | turn p4 +1, tick 1 | refused `unknownPrism` |
| 5 | turn p0 +2, tick 1 | refused `badDirection` |
| 6 | turn p0 +1, tick 1 | accepted, 1 move (prism 0 at 4) |
| 7 | turn p1 +1, tick 1 | refused `staleTick` |
| 8 | commit, tick 2 | failed commit `unripe:1:0:0`, play open |
| 9–11 | turn p0 −1, ticks 3 … 5 | accepted, 4 moves |
| 12–13 | turn p1 +1, ticks 6 … 7 | accepted, 6 moves |
| 14 | turn p2 −1, tick 8 | accepted, 7 moves (the solving setting `fxSolution`) |
| 15–17 | turn p1 +1, p1 −1, p1 +1, ticks 9 … 11 | accepted, 10 moves |
| 18 | turn p1 −1, tick 12 | refused `budgetExhausted` |
| 19 | undo, tick 13 | accepted, 9 moves (the solving setting) |
| 20 | commit, tick 14 | solved |
| 21 | turn p0 +1, tick 15 | refused `levelEnded` |

Device automation prepared but disabled: none, since this is pure logic.

## Parallel work and ownership

| Owner | Files | Hands over |
|---|---|---|
| Lead | `PhotonOrchardPuzzle.swift` (additive `isBoard`, written first) | board rule |
| A | `PhotonOrchardSolver.swift`, `PhotonOrchardSolverTests.swift` | solver; brute force, BFS, budget, counterexamples, predictions, board tests |
| B | `PhotonOrchardReplay.swift`, `PhotonOrchardReplayTests.swift` | replay, checkers, certify agreement, digest |

One writer per file. Agents draft in scratchpad copies and never build or commit; B writes against the contract. The
lead installs, builds, pins, ticks and commits and writes the documents.

## Pre-mortem: chromatic logic visual complexity

*Failure imagined:* the curriculum ships an orchard presented as having one solving setting that has several, a level
marked impossible that a player solves, or a solver that misses a solution because it pruned too early.

*Causes guarded against:*

- Pruning on undecided beams (counterexample 1): the search judges prefixes with the field's decided-beam rule only,
  every result is compared with a plain enumeration of every setting, and `r03-g17-cx-loop` must give a 2-turn
  witness, not `unsolvable`.
- A flag trusted instead of physics (counterexample 2): the search judges with `firstViolation` (the physical
  judgement), and `r03-g17-cx-flag` must give a 3-turn witness with `contradictsFlag` true.
- A contrast that is no rejection (counterexample 3): `PuzzleContrast.first` skips moves that still solve, and
  `r03-g17-cx-spare` must give p1 +1, not p0 +1.
- A ring read the long way: costs come from `RingTurns` (`wraps` true), compared with `PuzzleValidator`'s
  breadth-first shortest path; `r03-g17-line` must give p0 −1 once, not +1 five times, and `r03-g17-cx-stop` must
  break the distance-3 tie with +1.
- A budget cut taken as proof: `undecided` is distinct, and the checker refuses a gap.
- A solver and checker sharing a bug: the checker judges dead ends with `violates` per named constraint, and the brute
  force uses only `physicalJudge`.
- Visual complexity in later gates (crystalline fruits, procedural glass polygons, spline light tubes, glow, hue
  transforms and glyphs): the truth is integer directions on a ring of 6 and integer hues on Z₁₂ along cell-by-cell
  beams; the renderer of R03-G17-04 only portrays them, and no animation, refraction or glow can change a verdict.

*Residual risk:* a level whose witness exceeds its budget is solvable but not playable within the budget; the checker
reports it and R03-G17-03 must give its levels slack.

## Rollback

Revert the commits. The puzzle edit only adds a declaration, so the field's bytes (the R03-G17-01 judgement digest and
readout hash) and every earlier game are unchanged.

## Complexity Tracking

None.
