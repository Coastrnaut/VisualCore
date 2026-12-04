# Implementation Plan: R03-G03-02 — Prism Symphony: deterministic solver, proof and replay

**Branch**: `r03-g03-02-deterministic-solver-proof-and-repl` (spec directory only; work on `main`) |
**Date**: 2026-12-03 | **Spec**: [spec.md](spec.md)

## Summary

This feature adds two shared, game-free pieces to VisualCoreSimulation (owner reuse ruling of 2026-12-03) and two
game pieces to `PrismSymphonyCore` (R03-G03-01).

- **`ProductSearch` and `ProductRefutation` (shared).** A depth-first search over a product of finite domains that
  asks the caller, at every node, whether the prefix violates a constraint (returning the constraint number or nil),
  counts visited nodes against a budget, reports every complete surviving setting to the caller, and records the dead
  ends and solutions as a refutation certificate (up to 65,536 entries). An independent `RefutationChecker` confirms a
  certificate tiles the space in odometer order and asks caller-supplied judgements for each entry.
- **`FingerprintChain` (shared).** The SHA-256 hex of fingerprint lines, each with LF: exactly what
  `HarmonicHelixReplay.digest` and `RippleClockworkReplay.digest` compute today. Both adopt it; their pins prove the
  bytes are unchanged.
- **`PrismSymphonySolver` (game).** Variables are the adjustable prisms in level order; each constraint (junctions,
  listed pairs, implied pairs) is checked at its decision depth (clarification 2) through the R03-G03-01 hue rules.
  Each solution is costed (turn distance, changed prisms) and the best kept by clarification 1's order; then the
  witness turns, the contrast and the result.
- **`PrismSymphonyReplay` (game).** The replay digest over the shared chain, the witness-to-actions conversion, a
  witness checker using only the public play, and a certificate checker that judges dead ends and solutions from the
  level alone (its own dependency computation, independent of the solver's).

The R03-G03-01 files and pins are unchanged. Audit: research.md §0.

## Technical Context

- **Language/Version:** Swift 6 (strict concurrency; pure value types, `Sendable`).
- **Dependencies:** R03-G03-01's Core (`PrismSymphonyLevel`, `PrismSymphonyField`, `PrismSymphonyPlay`,
  `PrismSymphonyPuzzle`), `HueStep` and `StableHash` (VisualCoreMath), `PuzzleValidator` (VisualCoreSimulation).
  `PrismSymphonyCore` already depends on VisualCoreSimulation, so `Package.swift` is unchanged.
- **Storage:** none (witnesses and certificates are values; R03-G03-03 stores them).
- **Host testing:** `swift test --package-path Packages/ExperiencesRound03 --filter PrismSymphonyCoreTests`;
  `swift test --package-path Packages/VisualCore --filter VisualCoreSimulationTests`; the Helix and Ripple replay
  tests (`--filter HarmonicHelixCoreTests`, `--filter RippleClockworkCoreTests`).
- **Simulator testing:** `scripts/xcodebuild_package.py --package Packages/ExperiencesRound03 --scheme
  ExperiencesRound03-Package --destination sim-27.2|sim-26.5 --action test --only-testing PrismSymphonyCoreTests`, and
  `--package Packages/VisualCore --scheme VisualCore-Package --only-testing VisualCoreSimulationTests`.
- **XcodeGen target links:** none; the app links Prism Symphony only at its integration gate.
- **Target platforms:** iOS 26+, macOS 15 host.
- **Performance goals:** each test class under 30 s on the host (measured, not asserted on CI). Work is counted in
  nodes, never timed.
- **Memory budget:** the search keeps one prefix (≤ 24 Int), the best solution and the certificate (≤ 65,536 entries
  of ≤ 24 Int: under 13 MiB in the worst case, typically a few KiB at curriculum sizes).
- **Constraints:** deterministic; no clock, no random source; no change to existing behaviour or pins.
- **Scale/Scope:** 2 shared source and 2 shared test files; 2 game source and 2 game test files; 2 one-line adoption
  edits (Helix, Ripple); API baseline, VisualCore README, README, testing doc.

## Constitution Check

| Principle | Check | Result |
|---|---|---|
| I Proven renderer only | No rendering. | PASS |
| II App-neutral public API | `ProductSearch`, `ProductRefutation`, `RefutationChecker`, `FingerprintChain` name no game; baseline updated. | PASS |
| II-a Preserve the reference | Untouched; the reference regression runs in two chunks. | PASS |
| III GPU lifecycle and threads | Pure values; closures are non-escaping. | PASS |
| IV Host-testable, test-first | Brute force and tampered certificates written before the code. | PASS |
| V Implementation before devices | No device items. | PASS |
| VI Evidence over assertion | Witness replay, brute-force equality, certificate checking, digest pinned on 3 platforms. | PASS |
| VII Native, accessible UI | No UI. | PASS |
| VIII Public APIs, privacy | Pure Swift. | PASS |
| IX Bounded untrusted input | Budget, start settings and certificate shapes validated with typed errors. | PASS |
| X Licensing and provenance | Original; backtracking with refutation is textbook search. | PASS |
| XI One app | No target or scheme. | PASS |
| XII One purchase, no advertising | Unaffected. | PASS |
| XIII Code-driven visuals | No visuals. | PASS |

Post-design re-check: unchanged, all PASS.

## Architecture and flow

```text
VisualCoreSimulation (shared, game-free)
  ProductSearch.run(domainSizes, budget, keepLimit, violated: (prefix) -> Int?, onSolution: (setting) -> Void)
    node(prefix): work += 1 (> budget → stop, finished = false)
      c = violated(prefix) → c ≠ nil: dead end (prefix, c)                                    [entry]
      prefix complete → solution(prefix), onSolution                                          [entry]
      else for v in 0 ..< domainSizes[prefix.count]: node(prefix + [v])                       [ascending]
    → ProductSearchOutcome(work, finished, solutionCount (saturating 2⁶²), refutation or nil past keepLimit)
  RefutationChecker.verify(refutation, violates:, solves:) throws(RefutationError) -> Int   [tiling + judgements]
  FingerprintChain: append(fingerprint) · digest = SHA-256 hex of (fp LF)*

PrismSymphonyCore
  PrismSymphonySolver.solve(level, start, budget)                    (validate → PrismSolverError "r3-g03.solver")
    variables = level.adjustablePrisms; constraints = junctions, listed pairs, implied pairs
    depth(c) = 1 + position of c's last adjustable prism in variables, or 0                   [clarification 2]
    violated(prefix) = first c with depth(c) == prefix.count that fails on hues of the prefix [clarification 7]
    onSolution: cost (turns, changed) → keep min (turns, changed, indices); fewestSets = min changed
    → trivial | solved(witness: turns, contrast, counts, certificate) | unsolvable | undecided
  PrismSymphonyReplay: digest(level, actions) (FingerprintChain) · actions(for:) · verify(level, witness)
                       · verifyCertificate(level, refutation) (own dependency computation) · pipelineParts(witness)
HarmonicHelixReplay.digest, RippleClockworkReplay.digest → FingerprintChain (bytes unchanged)
```

Package dependency graph (unchanged): `PrismSymphonyCore` → VisualCoreMath, VisualCoreSimulation;
`PrismSymphonyCoreTests` → `PrismSymphonyCore`, VisualCoreMath, VisualCoreSimulation. Helix and Ripple cores already
depend on VisualCoreSimulation.

Context lifecycle: none (no GL). CPU renderer isolation: the solver reads only the integer hue rules, never render
state.

## Public API (contract)

See [contracts/prism-symphony-solver.md](contracts/prism-symphony-solver.md); data in [data-model.md](data-model.md).

## Project Structure

```text
Packages/VisualCore/Sources/VisualCoreSimulation/ProductRefutation.swift                new (agent A)
Packages/VisualCore/Sources/VisualCoreSimulation/FingerprintChain.swift                 new (agent A)
Packages/VisualCore/Tests/VisualCoreSimulationTests/ProductRefutationTests.swift        new (agent A)
Packages/VisualCore/Tests/VisualCoreSimulationTests/FingerprintChainTests.swift         new (agent A)
Packages/ExperiencesRound03/PrismSymphony/Core/PrismSymphonySolver.swift                new (agent B)
Packages/ExperiencesRound03/PrismSymphony/CoreTests/PrismSymphonySolverTests.swift      new (agent B)
Packages/ExperiencesRound03/PrismSymphony/Core/PrismSymphonyReplay.swift                new (agent C)
Packages/ExperiencesRound03/PrismSymphony/CoreTests/PrismSymphonyReplayTests.swift      new (agent C)
Packages/ExperiencesRound03/HarmonicHelix/Core/HarmonicHelixReplay.swift                edit (lead)
Packages/ExperiencesRound03/RippleClockwork/Core/RippleClockworkReplay.swift            edit (lead)
docs/api/visualcore-public-api.txt, Packages/VisualCore/README.md, README.md, docs/automatedtesting.md   lead
```

## Fail-closed paths and numeric stability

- **Request validation:** budget outside 1 … 100,000,000; start settings with a count other than the prism count, an
  index outside a prism's list, or a fixed prism not at index 0 → `PrismSolverError` (`r3-g03.solver`), before any
  work.
- **Shared search validation:** a domain size below 1, more than 64 variables, a budget below 1 or a keep limit below 0
  → `ProductSearchError` (`vc.search.*`); the checker refuses malformed certificates with `RefutationError`
  (`vc.refutation.size|gap|overlap|incomplete|notViolated|notSolved`).
- **Budget:** counted per node; past it the outcome is unfinished and the game reports `undecided(work: budget)`.
- **Integers:** hues are `HueStep` (mod 12); costs ≤ 24 × 5 turns; counts saturate at 2⁶²; the tiling check walks an
  odometer vector, so no product of domain sizes is ever formed (11²⁴ would overflow).
- **Witness re-check:** the target was judged by the full judge; a contradiction between the decision-depth check and
  the judge is reported as `undecided`, never as a wrong witness; the brute-force tests prove it never happens.

## Compile and test plan

1. Host: VisualCoreSimulationTests (shared pieces) → `host-sim`; PrismSymphonyCoreTests → `host-core` (… `-r3`); Helix
   and Ripple core tests after adoption → `host-adopt`.
2. Simulators: `core-27`/`core-26` and `sim-27`/`sim-26` in parallel pairs (same pins on both).
3. API baseline (`api`), documented-API check (`documented-api`), VisualCore host baseline (`baseline-host`).
4. CI: `round03-host-tests` runs the whole package, the VisualCore job the whole package (`ci-local`).
5. Reference regression in two chunks; script tests alone; `docs`.

Deterministic fixture format: small levels built in Swift in the tests; a brute force over all settings judged with the
public judge; pinned values with the "RECORD" rule (pinned after two agreeing host runs).

Device automation prepared but disabled: none (pure logic).

## Parallel work and ownership

| Agent | Files | Hands over |
|---|---|---|
| A | `ProductRefutation.swift`, `FingerprintChain.swift` and their tests | the shared search, certificate, checker and chain |
| B | `PrismSymphonySolver.swift`, `PrismSymphonySolverTests.swift` | the solver, brute-force and budget tests (against A's contract) |
| C | `PrismSymphonyReplay.swift`, `PrismSymphonyReplayTests.swift` | replay, checkers, tampered certificates, certify (against A's and B's contracts) |

One writer per file; agents draft in scratchpad copies and never build or commit. The lead installs, edits the Helix
and Ripple replay files, builds, pins, ticks and commits.

## Pre-mortem: chromatic-logic visual complexity

*Failure imagined:* the curriculum ships a level presented as "one unique chord progression" that has two solutions,
or a level judged impossible that a player solves. *Causes guarded against:* a constraint checked before its last
prism (propagating = plain on small levels, including a shared prism set last); a lost branch or a budget cut taken as
proof (the certificate tiling check and `undecided`); a solver and checker sharing a bug (the checker computes the
dependencies itself and the brute force uses only the public judge). *Residual risk:* levels whose certificate exceeds
65,536 entries carry no proof; R03-G03-03 must keep curriculum levels under the limit.

## Rollback

Revert the commits; the shared pieces are additive and the adoption edits keep the bytes (pins).

## Complexity Tracking

None.

## Analysis amendments (`/speckit-analyze`, 2026-12-03)

- A1 (MEDIUM, tasks T-R03G0302-007): "every decision depth forced to the full depth" had no API; the contract now names
  the internal `solve(_:start:budget:checkAtFullDepth:)` used by the tests through `@testable`.
- A2 (LOW, tasks T-R03G0302-006): the adoption edits change hashed files of two packaged games; the task already
  writes both package manifests (`check_package_manifest.py --write`), and the X-gate manifests stay consistent.
- No CRITICAL or HIGH finding. 12 of 12 requirements and 8 of 8 success criteria have tasks; every task maps to a
  story or a requirement. No shader, bundle, scheme, texture, mesh memory or thread affinity is involved (pure values,
  non-escaping closures).

Stale assumptions to verify before execution: no `ProductSearch`, `ProductRefutation`, `RefutationChecker` or
`FingerprintChain` exists in `Packages` (checked 2026-12-03); `HarmonicHelixReplay.digest` and
`RippleClockworkReplay.digest` still hash fp LF lines; `PuzzleValidator.certify(_:rules:)` keeps its signature.
