# Implementation Plan: R03-F07 — Seeded generation, uniqueness and progression proof (Round 3)

**Branch**: `r03-f07-seeded-generation-uniqueness-and-pr` (spec directory only; work on `main`) | **Date**: 2026-12-02 |
**Spec**: [spec.md](spec.md)

## Summary

This feature extends the R02-F23/F24 puzzle framework in VisualCoreSimulation. Every piece reuses `PuzzleRules`,
`PuzzleLevel`, `PuzzleValidator`, `PuzzleCatalog` and `ProgressionRule` unchanged.

New pieces:

- `LevelPipeline`: a manifest of bands, chained seeded generation where each level can see the previous one, a
  certificate for every level, and rejection counts.
- `LevelWitness`: a canonical witness that embeds the level and re-certifies it on decode.
- `AlterationProof` and `ProgressionProof`: counterexamples, and band-mean difficulty with the neighbour rule.
- `LevelVariety`: seeded palettes and values hashed with `ParameterHash`.
- `WitnessFiles` in VisualCoreTestSupport: byte comparison of witness files, and rewriting only on request.

Audit: research.md §0.

## Technical Context

| Item | Value |
|---|---|
| Language/Version | Swift 6 |
| Primary Dependencies | VisualCoreSimulation, which gains one new edge to VisualCoreParameters (clarification 1); VisualCoreMath (`StableHash`); VisualCoreTestSupport (Foundation file access) |
| Storage | Witness files in game folders (`docs/games/<slug>/levels/`); none for the reference catalog, which is compared in memory |
| Testing, host | `swift test --package-path Packages/VisualCore --filter VisualCoreSimulationTests` and `--filter VisualCoreTestSupportTests` |
| Testing, simulators | `VisualCoreSimulationTests` on iOS 27.2 and 26.5, giving the same reference digest |
| Target Platform | iOS 26+; macOS host |
| Performance Goals | The reference catalog (20 levels) in under 10 s on the host, measured and not asserted; each test class under 30 s |
| Constraints | Determinism, so no wall-clock time or unseeded randomness; no change to existing behaviour |
| Scale/Scope | 4 source files plus 1 test-support file, 4 test files, 1 audit |

## Constitution Check

| Principle | Check | Result |
|---|---|---|
| I Proven renderer only | No rendering. | PASS |
| II App-neutral public API | Generic over `PuzzleRules`, documented, in the baseline. | PASS |
| II-a Preserve the reference | Untouched; the reference regression runs in two chunks. | PASS |
| III GPU lifecycle and threads | Pure `Sendable` values; makers are called synchronously. | PASS |
| IV Host-testable, test-first | Tests first, with reference puzzles defined in the tests. | PASS |
| V Implementation before devices | No device items. | PASS |
| VI Evidence over assertion | Certificates, pinned digest on three platforms, run-checks. | PASS |
| VII Native, accessible UI | No UI; variety never carries game information. | PASS |
| VIII Public APIs, privacy | Pure Swift; witness files hold no personal data. | PASS |
| IX Bounded untrusted input | Witness decode is bounded by the schema and re-certified; limits of 1,000 levels and 10,000 attempts. | PASS |
| X Licensing and provenance | Original code. | PASS |
| XI One app | No target change. | PASS |
| XII One purchase, no advertising | Unaffected. | PASS |
| XIII Code-driven visuals | Variety parameters only; drawing stays with the games. | PASS |

Post-design re-check: unchanged, all PASS.

## Architecture

```text
LevelManifest(id, seed, bands) ──▶ LevelPipeline.generate(manifest, rules, make)
   level i: seed_i = SeedDerivation.derive(seed, index: i)
     attempt k: rng = SeededRandom(seed: derive(seed_i, index: k)) → make(&rng, band, i, previous) → candidate
       → PuzzleLevel(...) → PuzzleValidator.certify → valid & not duplicate ? accept : count rejection
   → LevelGeneration(levels, rejections, catalog: PuzzleCatalog(id, entries))
LevelVarietyPlanner.plan(spec, levels) ──▶ [LevelVariety] (palette rule, values, ParameterHash.of)
AlterationProof.outcomes(level, rules, alterations) ──▶ [AlterationOutcome]
ProgressionProof.check(generation, rule) ──▶ ProgressionReport
LevelWitness(generated, counterexamples, varietyHash).encoded() ⇄ LevelWitness.decode(data, rules) (re-certifies)
WitnessFiles.check(directory, witnesses, rewrite) ──▶ [WitnessFileDifference]   (test support)
```

Package dependency graph change: `VisualCoreSimulation` now depends on `["VisualCoreMath", "VisualCoreParameters"]`.
VisualCoreParameters has no dependencies, so the graph stays acyclic.

## Project Structure

```text
Packages/VisualCore/Sources/VisualCoreSimulation/LevelPipeline.swift         new  manifest, bands, generation, errors
Packages/VisualCore/Sources/VisualCoreSimulation/LevelWitness.swift          new  witness, outcome, errors
Packages/VisualCore/Sources/VisualCoreSimulation/LevelProofs.swift           new  alterations, progression
Packages/VisualCore/Sources/VisualCoreSimulation/LevelVariety.swift          new  variety spec, planner, checks
Packages/VisualCore/Sources/VisualCoreTestSupport/WitnessFiles.swift         new  byte compare / rewrite
Packages/VisualCore/Tests/VisualCoreSimulationTests/LevelPipelineTests.swift new  pipeline, witness, digest (agent A)
Packages/VisualCore/Tests/VisualCoreSimulationTests/LevelProofsTests.swift   new  alterations, progression, variety (B)
Packages/VisualCore/Tests/VisualCoreTestSupportTests/WitnessFilesTests.swift new  helper (agent C)
Packages/VisualCore/Package.swift                                            modify (lead): Simulation → Parameters
docs/architecture/generation-audit-round3.md                                 new  (lead)
docs/api/visualcore-public-api.txt, shared-feature-map.json, Auto-Creator.md, testing doc, README.md   modify
```

No XcodeGen change. Interfaces: [contracts/level-pipeline-api.md](contracts/level-pipeline-api.md). Data:
[data-model.md](data-model.md).

## Fail-closed paths and numeric stability

- **Validation first.** Every manifest, band, variety specification and witness is validated before any work. A failure
  throws `LevelPipelineError`, `LevelWitnessError` or `LevelVarietyError`, each carrying an `r3-f07.*` reason code.
- **Exhausted levels.** A level that runs out of attempts stops generation with its index, the attempts made and the
  rejections. No partial catalog is returned.
- **Determinism.** Level identity contains no floating point. Variety values come from `SeededRandom.double()` and are
  formatted by `ParameterHash` with `%.9g`, so the same bits give the same hash. Band means are compared as integer
  cross products.

## Tests and commands

| Run-check name | Command |
|---|---|
| `host-sim` | `swift test --package-path Packages/VisualCore --filter VisualCoreSimulationTests` |
| `host-support` | `swift test --package-path Packages/VisualCore --filter VisualCoreTestSupportTests` |
| `sim-27`, `sim-26` | `scripts/xcodebuild_package.py --package Packages/VisualCore --scheme VisualCore-Package --destination sim-27.2\|sim-26.5 --action test --only-testing VisualCoreSimulationTests` (the pinned reference digest on 2 runtimes) |
| Regression | `baseline-host`, `host-full`, `public-api`, `documented-api`, `reference-1`, `reference-2`, `script-tests`, `docs` |

Fixtures are reference puzzles written in code, with fixed seeds. Device automation does not apply.

## Memory budget

- The pipeline holds the levels and their certificates. Each breadth-first search is bounded by the level's
  `FairnessBudget` node budget, at most 1,000,000 nodes.
- Witness files are a few KiB each.

## Rollback

Revert the commits, including the Package.swift edge. Every file is additive.

## Parallel work and ownership

| Owner | Files |
|---|---|
| Agent A | `LevelPipeline.swift`, `LevelWitness.swift`, `LevelPipelineTests.swift` (including the reference puzzle and the pinned digest) |
| Agent B | `LevelProofs.swift`, `LevelVariety.swift`, `LevelProofsTests.swift` (with its own small test puzzle) |
| Agent C | `WitnessFiles.swift`, `WitnessFilesTests.swift` |
| The lead | Package.swift, the audit, the documents, all runs and commits |

## Pre-mortem (all Round 3 families)

If Round 3 content fails, these are the likely causes and what catches them:

| Family | Likely failure | Caught by |
|---|---|---|
| Wave mathematics | Levels whose quantized phases make the solution trivial | `replaceFirst` and game alterations |
| Chromatic logic | Dead constraints | The rule alteration |
| Temporal puzzles | Search blow-up in long loops | The node budget turns it into `unproven` and a rejection |
| Crystal solids | A band easier than the one before | The band-mean proof |
| Any family | Stale witness files | The byte comparison and re-certification |
| Any family | Neighbouring levels that look alike | The palette rule |

Not covered here: whether players actually feel the difficulty curve. That is a playtest and device-campaign question.

## Complexity Tracking

One new package edge, VisualCoreSimulation → VisualCoreParameters. It is justified by clarification 1: the games'
recorded parameter hash.
