# Implementation Plan: R03-G03-03 — Prism Symphony: procedural level compiler and authored curriculum

**Branch**: `r03-g03-03-procedural-level-compiler-and-autho` (spec directory only; work on `main`) |
**Date**: 2026-12-03 | **Spec**: [spec.md](spec.md)

## Summary

This feature adds:

- **`CurriculumBandFiller` (VisualCoreSimulation, shared).** The game-free loop that fills one band of a curriculum:
  per-level and per-attempt seeds, a caller-supplied candidate step, a rejection tally, an exhausted-band refusal,
  duplicate keys and the ordering by (sort value, fingerprint). Ripple Clockwork adopts it with its stored curriculum
  byte-identical (spec clarification 5).
- **`PrismSymphonyCompiler` (PrismSymphonyCore).** It turns a recipe (prisms, voices, junctions, pairs, a hidden target)
  into an exact level, generates recipes constructively from a seeded random source within a band shape (research D2),
  repairs extra solutions with neighbour pairs or fixed roots (research D3), and accepts a level only when the
  R03-G03-02 solver proves it solvable with exactly one solving setting and a certificate, within the band's turn range
  and budget, with a contrast and a verifying witness.
- **`PrismSymphonyCurriculum` (PrismSymphonyCore).** The manifest (id, seed, 5 band shapes, 10 authored recipes), the
  catalog of 100 entries with its digest, and the stored JSON resource the app loads and verifies.

The design mirrors R03-G02-03 (Ripple Clockwork) and R03-G01-03 (Harmonic Helix), which passed on 2026-12-03. No
change to the R03-G03-01/02 files.

## Technical Context

- **Language/Version:** Swift 6 (strict concurrency; pure value types, `Sendable`).
- **Dependencies:** R03-G03-01/02 Core; VisualCoreSimulation (`SeededRandom`, `SeedDerivation`, `PuzzleValidator`,
  `LevelVarietyPlanner`, `ProductRefutation`); VisualCoreMath (`StableHash`, `HueStep`, `ChordKind`). No new package
  dependency.
- **Storage:** one bundled resource, `PrismSymphony/Core/Resources/PrismSymphonyCurriculum.json` (schema 1).
- **Host testing:** `swift test --package-path Packages/ExperiencesRound03 --filter PrismSymphonyCoreTests`;
  `swift test --package-path Packages/VisualCore --filter VisualCoreSimulationTests`; Ripple adoption with
  `--filter RippleClockworkCoreTests`.
- **Simulator testing:** `scripts/xcodebuild_package.py --package Packages/ExperiencesRound03 --scheme
  ExperiencesRound03-Package --destination sim-27.2|sim-26.5 --action test --only-testing PrismSymphonyCoreTests`, and
  `--package Packages/VisualCore --scheme VisualCore-Package --only-testing VisualCoreSimulationTests`.
- **XcodeGen target links:** none; the app links `PrismSymphonyCore` at the integration gate X-R03-G03.
- **Target platforms:** iOS 26+, macOS 15 host.
- **Performance goals:** measured, not asserted on CI. R03-G03-02's 81 Prism core tests (32 brute-forced levels)
  run in 0.25 s on the host, so one judge costs microseconds; a band-5 level has at most 15,625 settings (tuned,
  research §Tuning), inside the 1,000,000 solver budget. A full compile is expected under 60 s; each test
  class stays under 30 s; loading the resource well under 1 s.
- **Memory budget:** the resource under 1 MB (100 levels of at most about 1.5 KB each plus witnesses); one decoded
  catalog in memory. Certificates are not stored in the resource (they are recomputed by the tests).
- **Constraints:** deterministic; no clock, no system random source; integers only; no change to existing behaviour.
- **Scale/Scope:** 1 shared source file and its tests; 2 new game source files, 1 resource, 2 game test files; Ripple
  Clockwork's compiler modified to call the filler; a Package.swift resources entry.

## Constitution Check

| Principle | Check | Result |
|---|---|---|
| I One app | Game core module inside the shared package; no target, bundle id or scheme. | PASS |
| II Launch scope, no placeholders | A real compiler; every level proven by the solver and its certificate. | PASS |
| III Money | Unaffected; premium via the shared controller. | PASS |
| IV Visuals are code | No rendering; R03-G03-04 renders these levels from code. | PASS |
| V Implementation before devices | No device items; no device automation. | PASS |
| VI Owner-only actions | None. | PASS |
| IX Evidence | Witness replay, certificate re-check, brute force and certify on bands 1–4, digest on 3 platforms, resource byte equality, Ripple resource unchanged. | PASS |
| X Completed work stays | R03-G03-01/02 files unchanged; Ripple's pins and resource unchanged. | PASS |
| XII Boundaries | No ProjectM type; public Apple APIs only (`Bundle.module`). | PASS |
| XIII Reuse | The band filler lifted into VisualCoreSimulation and used by two games; shared seeds, validator, variety planner, certificate checker. | PASS |

Post-design re-check: unchanged (pass).

## Architecture

```text
PrismCurriculumManifest.standard (id "prism-symphony", seed, 5 PrismBandShape, 10 PrismRecipe authored)
  └─ PrismSymphonyCompiler.compile(manifest)
       per band b: authored recipes (2) → level(from:id:budget:) → accept(...) or throw .recipe
                   generated (18): CurriculumBandFiller.fill(band, perBand 20, authored 2, attempts, seed, seen) {
                       recipe = generate(shape, &random) ?? reject "noCandidate"         (research D2)
                       level  = level(from: recipe, id: "ps-key", budget: 50) ?? reject "invalidLevel"
                       repaired = repair(recipe, shape) → level(from: repaired, ...)     (research D3)
                       accept(level, target, shape.turns, slack) → rejection | witness
                       fingerprint or geometry key in seen → reject "duplicate"
                   } → sorted by (turns, fingerprint); ids ps-001 …; rebuilt with final id and budget
       entries + LevelVarietyPlanner.plan → PrismCurriculum (digest)
  PrismCurriculum.encoded() ⇄ Resources/PrismSymphonyCurriculum.json ⇄ PrismCurriculum.load() (schema, digest)
accept: judge(target) solves? (targetFails) → solve(level, budget 1,000,000) → solved? (trivial, unsolvable,
        undecided) → certificate? (uncertified) → solvingSettings == 1? (ambiguous) → turns in band range?
        (outOfBand) → turns + slack ≤ 50? (overBudget) → contrast? (noContrast) → PrismSymphonyReplay.verify?
        (unverified) → fingerprint and geometry key unseen? (duplicate)
```

Package graph: unchanged (`PrismSymphonyCore` → VisualCoreMath, VisualCoreSimulation). `Package.swift` gains
`resources: [.copy("Resources/PrismSymphonyCurriculum.json")]` for `PrismSymphonyCore`.

Context lifecycle: none (no GL). CPU renderer isolation: the compiler reads only `PrismSymphonyField`, the solver and
the replay; later renderer features portray its levels.

## Project Structure

```text
Packages/VisualCore/Sources/VisualCoreSimulation/CurriculumBandFiller.swift                  new (agent A)
Packages/VisualCore/Tests/VisualCoreSimulationTests/CurriculumBandFillerTests.swift          new (agent A)
Packages/ExperiencesRound03/Package.swift                                                    modify (lead)
Packages/ExperiencesRound03/RippleClockwork/Core/RippleClockworkCompiler.swift               modify (lead)
Packages/ExperiencesRound03/PrismSymphony/Core/PrismSymphonyCompiler.swift                   new (agent B)
Packages/ExperiencesRound03/PrismSymphony/Core/PrismSymphonyCurriculum.swift                 new (agent C)
Packages/ExperiencesRound03/PrismSymphony/Core/Resources/PrismSymphonyCurriculum.json        new (lead, generated)
Packages/ExperiencesRound03/PrismSymphony/CoreTests/PrismSymphonyCompilerTests.swift         new (agent B)
Packages/ExperiencesRound03/PrismSymphony/CoreTests/PrismSymphonyCurriculumTests.swift       new (agent C)
docs/api/visualcore-public-api.txt, Packages/VisualCore/README.md, README.md,
docs/automatedtesting.md, docs/apps/ripple-clockwork/package-manifest.json                   lead
```

Interfaces: [contracts/curriculum.md](contracts/curriculum.md). Data: [data-model.md](data-model.md).

## Fail-closed paths and numeric stability

- **Recipes:** every derived value (sources, transfers, allowed lists, junction positions, kinds, roots, pairs) is an
  integer within the level ranges; the level initializer validates it, and a refused recipe is `invalidLevel`
  (generated) or `.recipe(index:reason:)` (authored).
- **Hues:** all arithmetic is modulo 12 on `HueStep`; a required shift of 0 is never assigned to a prism (transfers
  are 1 … 11), so the generator picks another chord assignment or reports `noCandidate` (research D2).
- **Uniqueness:** accepted only with a certificate and a solving count of 1; the tests re-check every certificate
  with `PrismSymphonyReplay.verifyCertificate`.
- **Search:** solver work budget 1,000,000 per candidate; at most 3 repairs per candidate; attempts per level bounded
  by the shape (≤ 10,000).
- **Catalog:** fewer than 100 accepted levels throws `.exhausted(band:level:rejections:)`; a resource with another
  schema or a wrong digest is refused by `load`.
- **Ripple adoption:** its resource is recompiled through the filler in its existing byte-equality test; any change
  fails that test.

## Tests and commands

- **Run-checks:** `host-sim` (filler), `api`, `host-ripple` (adoption), `host-core` (repeated `-r2` …), `core-27`,
  `core-26`, `sim-27`, `sim-26`, `ci-local`, `baseline-host`, `documented-api`, `reference-1`, `reference-2`,
  `script-tests`, `docs`.
- **Fixtures:** recipes in code; the seed fixed (`PrismCurriculumManifest.standard.seed`); a test-only small manifest
  for refusal and exhaustion cases. No placeholder levels. Pinned values follow the "RECORD" rule.
- **References:** the solver and an independent certificate re-check on all 100; an in-test brute force with the
  public judge and `PuzzleValidator.certify` on bands 1–4; resource byte equality with a fresh compile, one band per
  test case.
- **Simulator matrix:** iOS 27.2 and 26.5 simulators, package tests only; the resource is loaded from `Bundle.module`.
- **Device automation prepared but disabled:** none for this feature (pure logic).

## Rollback

Revert the commits. The game change is additive; Ripple's adoption is proven by its unchanged resource and pins.

## Parallel work and ownership

- **The lead:** Package.swift, the Ripple adoption, the generated resource, tuning of the standard manifest after the
  first compile, the API baseline, the READMEs and documents, every run, pin, tick and commit.
- **Agent A:** `CurriculumBandFiller.swift` and `CurriculumBandFillerTests.swift`.
- **Agent B:** `PrismSymphonyCompiler.swift` and `PrismSymphonyCompilerTests.swift`.
- **Agent C:** `PrismSymphonyCurriculum.swift` (types, standard manifest, 10 authored recipes, encoding, digest, load)
  and `PrismSymphonyCurriculumTests.swift`.

One writer per file; agents draft in scratchpad copies against the contract, never build or commit. Model files: the
Ripple Clockwork compiler and curriculum of R03-G02-03. Agents B and C may check their levels with a Python model of
the judge in the scratchpad (as in R03-G03-02).

## Pre-mortem (Chromatic logic visual complexity)

| Risk | What catches it |
|---|---|
| Random hues rarely form a chord, so acceptance collapses | Constructive sources and free transfers make every junction sound by construction (research D2); rejection counts reported |
| Many settings sound the same chords, so levels are ambiguous | The repair step adds a neighbour pair or a fixed root that the target satisfies and another solution breaks (research D3); `ambiguous` otherwise |
| Certificates exceed the limit in band 5 | Setting counts ≤ 15,625 < 65,536 (authored at most 22,500), so every certificate fits (entries tile the space) |
| Hue-only distinctions are hard to see later | Each hue carries its glyph (R03-G03-01 `HueGlyph`); the renderer features prove it; not in scope here |
| The lifted filler changes Ripple's catalog | Ripple's byte-equality and pinned digest tests run after adoption (`host-ripple`) |

## Complexity Tracking

None.

## Analysis amendments

- **2026-12-03, U1 (variety):** research D8 fixes the variety specification. `PrismSymphonyCompiler` owns it as an
  internal static, as Ripple Clockwork does; the curriculum file does not repeat it.
- **2026-12-03, I1 (architecture text):** `repair(_:shape:)` and `accept` take the arguments of the contract. The
  duplicate check runs in the filler's candidate closure against `seen`.
- **2026-12-03, implementation (constitution XIII):** the private JSON value that embeds a level's stored form in a
  catalog entry existed in Harmonic Helix and Ripple Clockwork and would have been copied a third time. It is lifted
  into VisualCoreSimulation as `StoredJSONValue` (adding `null` for Prism's any-root junctions) and used by all three
  curricula; Helix's and Ripple's stored curricula stay byte-identical (T-R03G0303-019).
