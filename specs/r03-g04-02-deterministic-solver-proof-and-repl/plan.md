# Implementation Plan: R03-G04-02 — Harmonic Archipelago: deterministic solver, proof and replay

**Branch**: `r03-g04-02-deterministic-solver-proof-and-repl` (spec directory only; work on `main`) |
**Date**: 2026-12-04 | **Spec**: [spec.md](spec.md)

## Summary

This feature adds one shared, game-free piece to VisualCoreMath and three game pieces to `HarmonicArchipelagoCore`
(R03-G04-01), reusing the shared search, certificate and chain of R03-G03-02 unchanged.

- **`RingTurns` (shared).** The circular distance min(d, n − d) and the shorter-way ±1 turn plan (+ on an exact
  half). Harmonic Helix, Ripple Clockwork (dial part) and Prism Symphony forward their private copies to it, with
  every pin unchanged (owner reuse ruling of 2026-12-03).
- **Field evaluators (game).** `HarmonicArchipelagoField.bridgeHolds` and `clearanceHolds` evaluate one constraint
  over the ticks 0 … 6 through the judge's own per-tick code. The judge's behaviour and every R03-G04-01 pin stay.
- **`HarmonicArchipelagoSolver` (game).** Its variables are the adjustable controls in `moves(in:)` order. Its
  constraints are the bridges, then the clearance pairs, each checked at its decision depth through
  `ProductSearch`. Every solution is costed by tune distance, then changed controls, then lexicographic order.
  The solver then builds the witness, its tunes, the contrast and the result.
- **`HarmonicArchipelagoReplay` (game).** The replay digest over `FingerprintChain`, the witness-to-action
  conversions, a witness checker built on the public play and puzzle contract, a certificate checker with its own
  dependency computation, and the R03-F07 parts.

Audit: research.md §0.

## Technical Context

- **Language/Version:** Swift 6 (strict concurrency; pure value types, `Sendable`).
- **Dependencies:**
  - R03-G04-01's Core: `HarmonicArchipelagoLevel`, `HarmonicArchipelagoField`, `HarmonicArchipelagoPlay` and
    `HarmonicArchipelagoPuzzle`;
  - `ProductSearch`, `RefutationChecker`, `FingerprintChain` and `PuzzleValidator` (VisualCoreSimulation);
  - `StableHash` (VisualCoreMath).
  `HarmonicArchipelagoCore` already depends on both modules, so `Package.swift` is unchanged.
- **Storage:** none. Witnesses and certificates are values, and R03-G04-03 stores them.
- **Host testing:**
  - `swift test --package-path Packages/VisualCore --filter VisualCoreMathTests`;
  - `swift test --package-path Packages/ExperiencesRound03 --filter HarmonicArchipelagoCoreTests`;
  - for the adopters, `--filter HarmonicHelixCoreTests`, `--filter RippleClockworkCoreTests` and
    `--filter PrismSymphonyCoreTests`.
- **Simulator testing:** `python3 scripts/xcodebuild_package.py --package Packages/ExperiencesRound03 --scheme
  ExperiencesRound03-Package --destination sim-27.2|sim-26.5 --action test --only-testing
  HarmonicArchipelagoCoreTests`, the three adopters' core test targets, and `--package Packages/VisualCore --scheme
  VisualCore-Package --only-testing VisualCoreMathTests`.
- **XcodeGen target links:** none. The app links Harmonic Archipelago only at its integration gate X-R03-G04.
- **Target platforms:** iOS 26+, with a macOS 15 host.
- **Performance goals:** each test class takes under 30 s on the host (measured, not asserted on CI). Work is counted
  in nodes and never timed. One judgement costs at most 7 ticks of 8 bridges × 33 samples.
- **Memory budget:** the search keeps one prefix (at most 16 Int: 8 islands × 2 controls), the best setting and the
  certificate. The certificate holds at most 65,536 entries of at most 16 Int, under 9 MiB in the worst case and a
  few KiB at fixture sizes. The constraint table has at most 8 + 28 entries.
- **Constraints:** deterministic, with no clock and no random source. No existing behaviour or pin changes.
- **Scale/Scope:**
  - 1 shared source file and 1 shared test file;
  - 2 game source files and 2 game test files, plus 1 edit to the field and its tests;
  - 3 adoption edits (Helix, Ripple, Prism) with their package manifests;
  - the API baseline, the VisualCore README, the README and the testing doc.

## Constitution Check

| Principle | Check | Result |
|---|---|---|
| I Proven renderer only | No rendering. | PASS |
| II App-neutral public API | `RingTurns` names no game; baseline updated. | PASS |
| II-a Preserve the reference | Untouched; the reference regression runs in two chunks. | PASS |
| III GPU lifecycle and threads | Pure values; closures are non-escaping. | PASS |
| IV Host-testable, test-first | Brute force, decomposition = judge, tampered certificates written first. | PASS |
| V Implementation before devices | No device items. | PASS |
| VI Evidence over assertion | Witness replay, brute force, certificates, digest pinned on 3 platforms. | PASS |
| VII Native, accessible UI | No UI. | PASS |
| VIII Public APIs, privacy | Pure Swift. | PASS |
| IX Bounded untrusted input | Budget and start settings validated with typed errors before work. | PASS |
| X Licensing and provenance | Original; backtracking with refutation is textbook search. | PASS |
| XI One app | No target or scheme. | PASS |
| XII One purchase, no advertising | Unaffected. | PASS |
| XIII Code-driven visuals | No visuals. | PASS |

The post-design re-check is unchanged: every principle passes.

## Architecture and flow

```text
VisualCoreMath (shared, game-free)
  RingTurns.distance(from:to:count:) -> Int            min(d, n − d), d = (to − from) mod n
  RingTurns.plan(from:to:count:) -> (delta, count)     +1 when d ≤ n − d, else −1; (+1, 0) for d = 0
    ← HarmonicHelixSolver.turnsBetween / circularDistance
    ← RippleClockworkSolver.cost / movesBetween (dial loop only)
    ← PrismSymphonySolver.turnDistance / turnsBetween

VisualCoreSimulation (R03-G03-02, unchanged)
  ProductSearch.run · RefutationChecker.verify · FingerprintChain

HarmonicArchipelagoCore
  HarmonicArchipelagoField (edit)
    tickFacts(level, settings, tick)  (the judge's per-tick code, unchanged bytes)
    bridgeHolds(level, bridge:, settings:)           every tick: in order, no contact
    clearanceHolds(level, first:, second:, settings:)  every tick: no close pair (judge's exemption)
  HarmonicArchipelagoSolver.solve(level, start, budget)  validate → ArchipelagoSolverError r3-g04.solver
    controls = per island: mode (modes > 1), then phase (steps > 1)              [clarification 1]
    constraints = bridges 0 … B−1, then pairs i < j when clearance > 0           [clarification 2]
    depth(c) = 1 + last variable of c's islands, or 0                            [second pass 1]
    violated(prefix) = first c with depth(c) == prefix.count failing on prefix+start
    onSolution: (tune distance, changed, values) → keep the minimum; fewestMoves = min changed
    → trivial | solved(witness: tunes, contrast, counts, certificate) | unsolvable | undecided
  HarmonicArchipelagoReplay
    digest(level, actions) · tuneActions(for:) · setActions(level, witness) · verify(level, witness)
    verifyCertificate(level, certificate) (own dependency computation) · pipelineParts(witness)
```

The package dependency graph is unchanged:

- `HarmonicArchipelagoCore` → VisualCoreMath, VisualCoreSimulation;
- the Helix, Ripple and Prism cores → VisualCoreMath (already imported).

There is no context lifecycle, because nothing uses GL. CPU renderer isolation: the solver reads only the integer
field, never render state.

## Public API (contract)

See [contracts/harmonic-archipelago-solver.md](contracts/harmonic-archipelago-solver.md); the data is in
[data-model.md](data-model.md).

## Project Structure

```text
Packages/VisualCore/Sources/VisualCoreMath/RingTurns.swift                                    new (agent A)
Packages/VisualCore/Tests/VisualCoreMathTests/RingTurnsTests.swift                            new (agent A)
Packages/ExperiencesRound03/HarmonicHelix/Core/HarmonicHelixSolver.swift                      edit (agent A)
Packages/ExperiencesRound03/RippleClockwork/Core/RippleClockworkSolver.swift                  edit (agent A)
Packages/ExperiencesRound03/PrismSymphony/Core/PrismSymphonySolver.swift                      edit (agent A)
Packages/ExperiencesRound03/HarmonicArchipelago/Core/HarmonicArchipelagoField.swift           edit (agent B)
Packages/ExperiencesRound03/HarmonicArchipelago/CoreTests/HarmonicArchipelagoConstraintTests.swift  new (agent B)
Packages/ExperiencesRound03/HarmonicArchipelago/Core/HarmonicArchipelagoSolver.swift          new (agent C)
Packages/ExperiencesRound03/HarmonicArchipelago/CoreTests/HarmonicArchipelagoSolverTests.swift new (agent C)
Packages/ExperiencesRound03/HarmonicArchipelago/Core/HarmonicArchipelagoReplay.swift          new (agent D)
Packages/ExperiencesRound03/HarmonicArchipelago/CoreTests/HarmonicArchipelagoReplayTests.swift new (agent D)
docs/api/visualcore-public-api.txt, docs/apps/*/package-manifest.json, Packages/VisualCore/README.md,
README.md, docs/automatedtesting.md                                                           lead
```

The constraint tests live in a new file, so the committed `HarmonicArchipelagoFieldTests.swift` and its pins are not
touched.

## Fail-closed paths and numeric stability

- **Request validation:** a budget outside 1 … 100,000,000 is refused with `ArchipelagoSolverError`
  (`r3-g04.solver`) before any work. So are start settings without one mode index and one phase step per island
  (`start("count")`), and any value outside its list or ring, including a fixed control that is not 0
  (`start("island <i>")`).
- **Shared validation:** `ProductSearchError` and `RefutationError` keep their `vc.search.*` and `vc.refutation.*`
  codes. A level never has more than 16 variables, below the 64-variable limit.
- **Budget:** counted per node. Past it the outcome is unfinished, and the game reports `undecided(work:)`.
- **Integers:**
  - the field is integer (Q30 kernel, half-away-from-zero rounding, as in R03-G04-01);
  - tune distances are at most 8 × (4 + 8);
  - counts saturate at 2⁶², and the certificate tiling check forms no product of domain sizes.
- **Witness re-check:** the target is re-judged by the full judge. A contradiction with the decomposition would be
  reported as `undecided`, never as a wrong witness, and the decomposition-equals-judge tests prove that this never
  happens.

## Compile and test plan

1. Host:
   - VisualCoreMathTests with `RingTurnsTests` → `host-math`;
   - HarmonicArchipelagoCoreTests → `host-core` (then `-r2` …);
   - the Helix, Ripple and Prism core tests after adoption → `host-adopt`.
2. Simulators: `core-27` and `core-26` (HarmonicArchipelagoCoreTests), `adopt-27` and `adopt-26` (the three adopters),
   and `math-27` and `math-26` (VisualCoreMathTests), run as parallel runtime pairs.
3. The API baseline (`api`), the documented-API check (`documented-api`), the package manifests (`manifests`) and the
   VisualCore host baseline (`baseline-host`).
4. CI: `round03-host-tests` runs the whole package and the VisualCore job runs its package (`ci-local`).
5. The reference regression in two chunks, the script tests on their own, and `docs`.

Deterministic fixture format: small levels built in Swift inside the tests, from the R03-G04-01 fixtures and
`HarmonicArchipelagoLevel`'s initializer, at most 4,096 settings each. A brute force runs over all settings with the
public judge. Values are pinned by the RECORD rule: two agreeing host runs, then pinned.

Device automation prepared but disabled: none, since this is pure logic.

## Parallel work and ownership

| Agent | Files | Hands over |
|---|---|---|
| A | `RingTurns.swift` and its tests; the three adopter solver edits | the ring piece; adopter pins unchanged |
| B | `HarmonicArchipelagoField.swift` (edit), `HarmonicArchipelagoConstraintTests.swift` | evaluators = judge |
| C | `HarmonicArchipelagoSolver.swift`, `HarmonicArchipelagoSolverTests.swift` | solver, brute force, budget |
| D | `HarmonicArchipelagoReplay.swift`, `HarmonicArchipelagoReplayTests.swift` | replay, checkers, certify |

One writer per file. Agents draft in scratchpad copies and never build or commit. C and D write against the contract.
The lead installs, builds, pins, ticks and commits, and writes the API baseline, the manifests and the documents.

## Pre-mortem: wave-mathematics visual complexity

*Failure imagined:* the curriculum ships a level presented as having "one unique tuning" that has two, or a level
judged impossible that a player solves on a later membrane tick.

*Causes guarded against:*

- A constraint checked before its last island is set. Early-deciding equals plain enumeration on small levels,
  including a level whose deciding island comes last.
- A constraint evaluated at tick 0 only. The drift fixture and decomposition-equals-judge catch it.
- A wrong shared-island exemption, caught because the evaluators reuse the judge's per-tick code.
- A budget cut taken as proof, caught by `undecided` and the tiling check.
- A solver and checker sharing a bug. The checker computes dependencies itself, and the brute force uses only the
  public judge.

*Residual risk:* a level whose certificate exceeds 65,536 entries carries no proof, so R03-G04-03 must keep
curriculum levels under the limit.

## Rollback

Revert the commits. `RingTurns` is additive, the adoption edits keep their outputs (pins), and the field edit keeps
the judge's bytes (the R03-G04-01 judgement digests).

## Complexity Tracking

None.

## Analysis amendments (`/speckit-analyze`, 2026-12-04)

- **A1 (MEDIUM, tasks T-R03G0402-004 and 015).** `check_package_manifest.py` needs `--experience <id>`, so the
  tasks now name `r03-g01.harmonic-helix`, `r03-g02.ripple-clockwork` and `r03-g03.prism-symphony`. The single
  `manifests` check became `manifest-helix`, `manifest-ripple` and `manifest-prism`. Harmonic Archipelago has no
  manifest yet (its packaging gate is R03-G04-10), so the field edit needs none.
- **A2 (LOW, SC-R03G0402-008).** `check_public_api.py` skips the `Experiences*` packages. The game's new public names
  (evaluators, solver, replay) are therefore outside the baseline, and the baseline changes only by `RingTurns`, as
  SC-008 says. They are covered by `check_documented_api.py` (T-015) and the `///` rule instead.
- **A3 (LOW, contract).** `RippleClockworkSolver.cost` is public. Its signature is kept, and only its dial loop
  forwards to `RingTurns`. The others are internal.
- No CRITICAL or HIGH finding. All 12 requirements and all 8 success criteria have tasks, and every task maps to a
  story or a requirement. The CI job `ExperiencesRound03 host tests` runs the whole package, so the new test files
  join it without a filter change.
- Not applicable: bundles, schemes, the GLES shader version, texture and mesh memory, thread affinity and device
  identity. These are pure values with non-escaping closures. The game identity and its unique mechanic (standing-wave
  bridges held over seven membrane ticks) are R03-G04-01's. The shader signature belongs to the renderer feature
  R03-G04-04.

Stale assumptions to verify before execution:

- no `RingTurns` exists in `Packages` (checked 2026-12-04);
- `ProductSearch.run` and `RefutationChecker.verify` keep the signatures quoted in research §0;
- `HarmonicArchipelagoField.judgeTick` is still the only per-tick rule;
- `PuzzleValidator.certify(_:rules:)` keeps its signature.
