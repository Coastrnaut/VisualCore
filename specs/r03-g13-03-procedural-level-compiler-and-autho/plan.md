# Implementation Plan: R03-G13-03 — Spectrum Garden: procedural level compiler and authored curriculum

**Branch**: `r03-g13-03-procedural-level-compiler-and-autho` (spec directory only; work on `main`) |
**Date**: 2026-12-25 | **Spec**: [spec.md](spec.md)

**Input**: the feature specification (specify and clarify sessions of 2026-12-25) and the committed sources at
c3473c02b.

## Summary

This feature adds:

- **Two lifted steps (shared, VisualCoreMath).** `ModularRank` (the rank of an integer matrix over GF(p) and the
  independence of its columns over Zₙ) and `CellGrid.transposed` with `CellGrid.transposedImage(of:under:)` (the four
  row–column swapping symmetries of a rectangle into the transposed grid), each in a new file (spec clarify Q1;
  research D1). No existing game or shared file changes.
- **`SpectrumGardenCompiler` (SpectrumGardenCore).** It turns a recipe (size, lamps, flowers, pins, transfers, hidden
  target, unmarked blooms, pattern, start) into an exact level; generates recipes from a hidden target within a band
  shape by the placement, pin, twin and spine rules C1 … C9 of research D2; keeps the shared `CurriculumRepair` as a
  safety net with the aimed stray (D3); draws the start with the shared `CurriculumDraw.start`; keys levels by the
  excess over the target over at most 16 exact images (D4); and accepts a level only through the shared
  `CurriculumAcceptance.accept` after the R03-G13-02 solver proves one solving setting with a certificate.
- **`SpectrumGardenCurriculum` (SpectrumGardenCore).** The manifest (id "spectrum-garden", seed 0x00000d20d4eac3c6,
  5 band shapes, 10 authored recipes), the catalog of 100 entries with its digest, world, tier and variety, and the
  stored JSON resource `SpectrumGardenCurriculum.json` that the app loads and verifies.

The design mirrors R03-G12-03 (Neon Mosaic Route) and R03-G11-03 (Sinewave Sculptor). No change to the
R03-G13-01/02 files.

## Technical Context

- **Language/Version:** Swift 6 (strict concurrency; pure value types, `Sendable`; typed throws).
- **Primary Dependencies:** R03-G13-01/02 Core (`SpectrumGardenLevel` with its validating initializer
  `init(version:id:rows:columns:lamps:flowers:lampHues:pinned:blooms:pattern:panes:budget:certifiedImpossible:)`,
  `grid`, `paneList`, `turnableLamps`, `startSetting`, `settingCount`, `fingerprint`, `canonicalData`, `decode`;
  `GardenSetting` (`hues`, `line`); `SpectrumGardenLight` `mix`, `physicalJudge`, `judge`, `variables`,
  `setting(_:values:)`, `bedID`, `bed(_:id:)`; `GardenJudgement.canonicalText`; `SpectrumGardenPuzzle`;
  `SpectrumGardenSolver.solve(_:start:budget:)`, `defaultBudget` 4,000,000, `certificateLimit` 65,536;
  `GardenWitness`, `GardenContrast`, `GardenSolverResult`, `GardenSolverError`; `SpectrumGardenReplay`
  `verify`/`verifyCertificate`/`actions(for:in:)`); VisualCoreSimulation (`SeededRandom`, `SeedDerivation`,
  `CurriculumAcceptance`, `CurriculumSolveSummary`, `CurriculumBandAssembly` with `joinBands`, `CurriculumBandFiller`,
  `CurriculumRejection`, `CurriculumManifestCheck`, `CurriculumText`, `CurriculumDocument` with `decodeCatalog`,
  `CurriculumRepair` with `CurriculumProbe`, `CurriculumDraw` (`start`, `competitor`), `CurriculumIdeas`
  (`isTaught`, `firstTwin` as a test oracle), `CanonicalJSON` with `leastFingerprint`, `PuzzleValidator`,
  `LevelVarietyPlanner`, `ProductRefutation`); VisualCoreMath (`CellGrid` with `pairs`, `GridSymmetry`, `DialTurn`,
  `HueStep`, `StableHash`). No new package dependency.
- **Storage:** one bundled resource, `SpectrumGarden/Core/Resources/SpectrumGardenCurriculum.json` (schema 1), the
  first resource of `SpectrumGardenCore`.
- **Testing:** Swift Testing on the host and on the iOS 27.2 and 26.5 simulators (package tests only).
- **Target Platform:** iOS 26+, macOS 15 host.
- **Project Type:** a pure-logic module inside the shared experience package of the one app (ADR-0009).
- **Performance Goals:** measured, not asserted on CI. On the model the largest solve took 2,029 nodes and at most 6
  attempts filled a level (spec grounding); the Swift figures come from the probe test (research §Tuning). Loading
  the resource well under 1 s.
- **Constraints:** deterministic; no clock, no system random source, no file input to the compiler; integers only;
  no change to existing behaviour (the R03-G13-01/02 pins and every earlier curriculum unchanged).
- **Scale/Scope:** 2 new shared source files and 2 new shared test files; 3 new game source files (compiler,
  curriculum, authored recipes), 1 resource, 3 new game test files (one the probe); a `Package.swift` resources entry;
  API baseline lines for the two lifted steps only.

## Constitution Check

*GATE: passed before Phase 0 research; re-checked after Phase 1 design (unchanged).*

| Principle | Check | Result |
|---|---|---|
| I Proven renderer only | No rendering and no GL; R03-G13-04/05 render these levels on the existing ANGLE path. | PASS |
| II App-neutral public API | `ModularRank` and the transposed grid maps are game-free, with `///` docs, in the baseline. | PASS |
| II-a Preserve the reference | No ProjectM type; the seven-step reference regression runs in two chunks. | PASS |
| III GPU lifecycle | Not applicable: pure CPU logic, no context, no thread ownership. | PASS |
| IV Host-testable, test-first | Every new function has host tests written before it; the counterexamples are fixed fixtures. | PASS |
| V Implementation before devices | No device items, no device automation; nothing waits for ImplementationLock-100. | PASS |
| VI Evidence over assertion | Witness replay, certificate re-check, brute force and `certify`, digest on 3 platforms, resource byte equality; model figures labelled as model. | PASS |
| VII Native, accessible UI | No UI in this feature (teaching notes are data for later features). | PASS |
| VIII Public Apple APIs | `Bundle.module`, `JSONEncoder`, `JSONDecoder` only; nothing collected or sent. | PASS |
| IX Bounded untrusted input | The resource is decoded with every level re-validated by the level initializer, the schema and the digest; refusals `r3-g13.curriculum`. | PASS |
| X Licensing and provenance | Levels are generated by code from a fixed seed or written as recipes checked on the lead's model; no external content. | PASS |
| XI One app, stable identity | Extends `SpectrumGardenCore`; no target, bundle id, scheme or store listing. | PASS |
| XII One purchase, no advertising | Unaffected; premium via the shared purchase controller. | PASS |
| XIII Code-driven visuals | Level data only; the variety record feeds code-only visuals later. | PASS |

CLAUDE.md rule 13 (reuse): two steps are lifted, not copied; every other step uses the committed shared assembly,
filler, repair, draw, competitor pick, idea gate, manifest check, grid symmetries, key, text, document and acceptance.

## ADR statement

No new ADR. The feature adds game-free helpers to an existing shared module, the same kind of lift as R03-G12-03, and
stays within ADR-0009 and ADR-0010.

## Architecture

```text
GardenCurriculumManifest.standard (id "spectrum-garden", seed 0x00000d20d4eac3c6, 5 GardenBandShape,
                                   10 GardenRecipe)
  └─ SpectrumGardenCompiler.compile(manifest)
       CurriculumBandAssembly.joinBands(bandCount 5, band: compileDetailed, key: geometryKey, position)
       per band b: CurriculumBandAssembly.assemble(...,
                     check: authored recipe i → repaired (1 round for idea aimed, else 0) → level →
                            accept(..., moves 1...56) → taught? → unseen? or .recipe(index:reason:)
                     candidate (random from the filler): {
                       draft = generate(shape, &random)
                         size, m, p, F (C1 placement → "isolated"); keepLit pins (C4 → "inert"); transfers;
                         target hues; twin test ModularRank.columnsIndependent(A_T, modulo 12) (→ "twin");
                         k, spine pattern (C2), marked blooms = target mixes, unmarked ≠ target mix
                       CurriculumRepair.repaired(draft, maxRounds 8,
                         probe: solve(level with start = target … as the decided case) → settled | ambiguous,
                         repair: aim the first unaimed unmarked flower at the competitor's mix, nil when none)
                       start = CurriculumDraw.start(target, sizes 12…, halfWidths 6…, moves n…n, tries 64,
                                 distance: ring distance, solves: physicalJudge == .solved)   → "noCandidate"
                       level = level(from: recipe, "sg-key", 60) ?? "invalidLevel"
                       accept(level, target, shape.moves, slack) → rejection | witness; moves ≠ n → "turnsMismatch"
                       CurriculumIdeas.isTaught(ideas, band b, introduction) false → "untaught"
                       fingerprint or geometry key in seen → "duplicate"
                     })
                   → authored values, then generated sorted by (moveCount, fingerprint); ids sg-001 …;
                     rebuilt with final id and budget = moves + slack; world, tier, variety per entry
       entries → SpectrumGardenCurriculum (digest via CurriculumText.catalogDigest)
  catalog.encoded() ⇄ CurriculumDocument<StoredEntry> ⇄ Resources/SpectrumGardenCurriculum.json
                    ⇄ load() = CurriculumDocument.decodeCatalog(data, schema 1, as: GardenCurriculumError.self, ...)
accept: physicalJudge(target) == .solved? (targetFails) → SpectrumGardenSolver.solve(level, start: nil,
        budget 4,000,000) (a thrown GardenSolverError is invalidLevel)
        → CurriculumAcceptance.accept(witness, kind, summary, moves, slack, largestBudget 60,
          replays: SpectrumGardenReplay.verify on the level rebuilt with budget moves + slack)
```

The repair probe needs a level whose stored start does not solve (the level refuses `startSolved`): it stores the
first one-turn neighbour of the target that does not solve (lamps in order, +1 before −1) and calls
`solve(level, start: target)`, whose `trivial` witness carries the solution count and certificate; a target whose
every one-turn neighbour solves is `ambiguous` (research D3).

### Call and data flow

1. The test target (never the app) calls `compile` or `compileBand`; the shared filler hands each attempt a
   `SeededRandom` seeded from the manifest seed, the global level index and the attempt index.
2. `generate` draws only from that source, in the fixed order of research D2.
3. `CurriculumRepair.repaired` alternates the probe and the repair; the competitor comes from
   `CurriculumDraw.competitor` over the certificate's solutions as hue indices (domain index = hue).
4. The start is drawn by `CurriculumDraw.start` on the turnable lamps' target hues.
5. `accept` builds the `CurriculumSolveSummary` through `CurriculumAcceptance.accept` and returns the witness or the
   first rejection; the move count must equal the drawn n.
6. The filler sorts and deduplicates; `finalEntries` rebuilds the levels with ids and budgets, adds world, tier and
   variety; `joinBands` refuses a key repeated across bands; `encoded()` writes the resource when
   `VC_WRITE_CURRICULUM` is set in the test.
7. The app (a later feature) calls `SpectrumGardenCurriculum.load()`: resource bytes, schema, every level's
   validating decode, every witness, digest; any refusal is `GardenCurriculumError` with reason code
   `r3-g13.curriculum`.

### Package dependency graph

```text
VisualCoreMath (+ ModularRank, CellGrid+Transpose) ◄── VisualCoreSimulation (unchanged)
      ▲                                                     ▲
      └──── SpectrumGardenCore (+ compiler, curriculum, authored recipes, resource) ◄── its CoreTests
```

`Package.swift` gains `resources: [.copy("Resources/SpectrumGardenCurriculum.json")]` for `SpectrumGardenCore`
(`Packages/ExperiencesRound03/Package.swift:224` declares the target without resources today). No product, target or
test target is added.

### XcodeGen

No change. `project.yml` does not link `SpectrumGardenCore` (checked 2026-12-25); it is linked at the integration gate
X-R03-G13.

### Context lifecycle and CPU/renderer isolation

None: no GL context, no Metal, no threads. The scene compiler (R03-G13-04) and lighting (R03-G13-05) later portray
its levels from the stored resource. No Swift/GLSL boundary in this feature.

## Project Structure

### Documentation (this feature)

```text
specs/r03-g13-03-procedural-level-compiler-and-autho/
├── spec.md, plan.md, research.md, data-model.md, quickstart.md
├── contracts/curriculum.md               # the Spectrum Garden compiler and curriculum
├── contracts/modular-rank-transpose.md   # the two shared steps
├── checklists/
└── tasks.md                              # /speckit-tasks
```

### Source Code (repository root) and file ownership

| File | Change | Owner |
|---|---|---|
| `Packages/VisualCore/Sources/VisualCoreMath/ModularRank.swift` | new | agent A |
| `Packages/VisualCore/Tests/VisualCoreMathTests/ModularRankTests.swift` | new | agent A |
| `Packages/VisualCore/Sources/VisualCoreMath/CellGrid+Transpose.swift` | new | agent B |
| `Packages/VisualCore/Tests/VisualCoreMathTests/CellGridTransposeTests.swift` | new | agent B |
| `Packages/ExperiencesRound03/SpectrumGarden/Core/SpectrumGardenCompiler.swift` | new | agent C |
| `Packages/ExperiencesRound03/SpectrumGarden/CoreTests/SpectrumGardenCompilerTests.swift` | new | agent C |
| `Packages/ExperiencesRound03/SpectrumGarden/Core/SpectrumGardenCurriculum.swift` | new | agent D |
| `Packages/ExperiencesRound03/SpectrumGarden/CoreTests/SpectrumGardenCurriculumTests.swift` | new | agent D |
| `Packages/ExperiencesRound03/SpectrumGarden/Core/SpectrumGardenCurriculum+Authored.swift` | new | agent E |
| `Packages/ExperiencesRound03/SpectrumGarden/CoreTests/SpectrumGardenProbeTests.swift` | new | lead |
| `Packages/ExperiencesRound03/SpectrumGarden/Core/Resources/SpectrumGardenCurriculum.json` | new, generated | lead |
| `Packages/ExperiencesRound03/Package.swift` | modify (resources entry) | lead |
| `docs/api/visualcore-public-api.txt`, `Packages/VisualCore/README.md` | modify | lead |
| `README.md`, `docs/automatedtesting.md` | modify | lead |
| `.github/workflows/ci.yml` | none expected (SpectrumGarden already in round-three group c, line 312) | lead |

The spec's proposed name `GridSymmetry+Transpose.swift` becomes `CellGrid+Transpose.swift` (the API extends
`CellGrid`; recorded in research D1).

## Fail-closed paths and numeric stability

- **Integers only.** Hues mod 12, beds row-major indices, keys canonical JSON; the only `Double` values are the
  variety record from the shared planner.
- **Recipes.** Every drawn value lies inside the R03-G13-01 ranges; the level initializer validates it; a refused
  recipe is `invalidLevel` (generated) or `.recipe(index:reason:)` with the level's reason code (authored).
- **Uniqueness.** Accepted only with a certificate and a solution count of 1; the twin test and the spine make it
  constructive; the tests re-check every certificate with `SpectrumGardenReplay.verifyCertificate`.
- **Reachability.** The start is the target moved by drawn offsets; the solver's witness proves the fewest turns.
- **Search bounds.** Solver budget 4,000,000 per solve; at most 8 repair rounds; 64 start tries; attempts per level
  bounded by the shape (2,000 in the standard manifest, at most 10,000); at most 16 key images per level; ranks over
  at most 8 × 5 tables.
- **Shared steps.** `rank` returns nil for a non-prime modulus or ragged rows; `columnsIndependent` nil for n < 2;
  `transposedImage` nil for a non-swapping symmetry or a cell outside the grid.
- **Catalog.** Fewer than 100 accepted levels throws `.exhausted(band:level:rejections:)`; `load` refuses another
  schema, a wrong digest or any malformed field, level or witness, with reason code `r3-g13.curriculum`.

## Memory budget

Bounded by the solver: at most 65,536 certificate entries per solve (2,100 measured on the model). Per candidate at
most 36 beds, 8 flowers × 5 lamps of incidence and 16 key images. The resource is estimated at under 250 KB (100
entries of at most about 2 KB); one decoded catalog in memory; certificates are not stored.

## Tests and commands

All evidence: `python3 scripts/migration_ledger.py run-check --gate R03-G13-03 --name <check> -- <command>` with
relative paths only. Builds and app tests run in the foreground, each under 540 s.

| Check | Command |
|---|---|
| `baseline` | `git diff --exit-code --stat c3473c02b -- Packages/VisualCore/Sources docs/api Packages/ExperiencesRound03/SpectrumGarden/Core` |
| `host-math` | `swift test --package-path Packages/VisualCore --filter 'ModularRankTests\|CellGridTransposeTests'` |
| `probe` | `swift test --package-path Packages/ExperiencesRound03 --filter SpectrumGardenProbeTests` |
| `host-core`, `host-core-r2` | `swift test --package-path Packages/ExperiencesRound03 --filter SpectrumGardenCoreTests` |
| `api` | `python3 scripts/check_public_api.py` |
| `documented-api-math` | `python3 scripts/check_documented_api.py --sources Packages/VisualCore/Sources/VisualCoreMath` |
| `documented-api-core` | `python3 scripts/check_documented_api.py --sources Packages/ExperiencesRound03/SpectrumGarden/Core` |
| `core-27`, `core-26` | `python3 scripts/xcodebuild_package.py --package Packages/ExperiencesRound03 --scheme ExperiencesRound03-Package --destination sim-27.2` (then `sim-26.5`) `--action test --only-testing SpectrumGardenCoreTests --result-name r03g1303-core-27` (`-26`) |
| `math-27`, `math-26` | `python3 scripts/xcodebuild_package.py --package Packages/VisualCore --scheme VisualCore-Package --destination sim-27.2` (then `sim-26.5`) `--action test --only-testing VisualCoreMathTests --result-name r03g1303-math-27` (`-26`) |
| `ci-mirror-c` | `swift test --package-path Packages/ExperiencesRound03 --filter` with group c's filter from `ci.yml` line 312 |
| `baseline-host` | `swift test --package-path Packages/VisualCore` |
| `reference-1`, `reference-2` | the reference regression in two chunks (`release_check.py --only …`) |
| `script-tests` | `python3 scripts/test_scripts.py` in its three parts (alone) |
| `docs` | `python3 scripts/validate_docs.py` |
| `catalog` | `python3 scripts/build_catalog.py --check` (last, before seal and record) |

- **Fixtures:** recipes in code; the standard seed; a test-only small manifest for refusals and exhaustion; the three
  spec counterexamples as fixed levels. No placeholder levels. Pins follow the "RECORD" rule.
- **References:** the solver and an independent certificate re-check on all 100 levels; `PuzzleValidator.certify` and
  an in-test brute force over every setting with `physicalJudge` on every level of bands 1 … 4 (at most 20,736
  settings) and on 4 levels of band 5 (248,832 each); the twin test against `CurriculumIdeas.firstTwin`; resource
  byte equality with a fresh compile, one band per test case.
- **Resource bootstrap:** until the first compile the resource holds `{}` in the working tree only; the
  `Package.swift` entry is committed together with the generated file.
- **Simulator matrix:** `sim-27.2` and `sim-26.5` by runtime name, package tests only.
- **Device automation prepared but disabled:** none for this feature.
- **Type-check:** the new test files are scanned with `-warn-long-expression-type-checking` before pushing.

## Rollback

Revert the commits. The change is additive; the shared lifts are new files used by no other game.

## Parallel work and ownership

- **The lead:** `Package.swift`, the probe test, the generated resource, tuning of the standard manifest's attempt
  limits, the API baseline, the READMEs and documents, every run, pin, tick and commit.
- **Agent A:** `ModularRank.swift` and its tests; **Agent B:** `CellGrid+Transpose.swift` and its tests (contract
  modular-rank-transpose.md).
- **Agent C:** `SpectrumGardenCompiler.swift` and its tests (generation, twin test, spine, repair, start, acceptance,
  geometry key, ideas, compile, the three counterexamples).
- **Agent D:** `SpectrumGardenCurriculum.swift` (ideas, recipe, band shape, manifest, entry, error, catalog, digest,
  encoding, decode, load) and its tests.
- **Agent E:** `SpectrumGardenCurriculum+Authored.swift`: the 10 authored recipes of the specify-time model
  (`g1303/report.md` §7, checked there for uniqueness, turns, contrast and keys); the Swift tests are the evidence.

One writer per file; agents draft in scratchpad copies, never build, test, commit or push; the lead retests every
draft before a task is ticked. Model files: `NeonMosaicRouteCompiler.swift`, `NeonMosaicRouteCurriculum.swift`,
`NeonMosaicRouteCurriculum+Authored.swift` and their tests (R03-G12-03).

## Pre-mortem (chromatic logic as it bears on a compiler)

| Risk | What catches it |
|---|---|
| Two lamps light the same flowers (counterexample 1): no bloom separates them | The twin test before the pattern (`twin`); the `firstTwin` oracle in tests |
| A random pattern leaves a free lamp: 11 solutions the repair cannot fix (counterexample 3) | The spine pattern (C2); the repair stays a safety net and its round count is asserted |
| A rotated, re-tinted or negated copy passes as new (counterexample 2) | The geometry key over the target excess and 16 images (D4) |
| Flowers lit only by pinned lamps make the key incomplete and teach nothing | `inert` (C4) |
| Near-identical hues are hard to tell apart on screen ("near-similar hues") | Out of scope for the rules: uniqueness is exact on integers; R03-G13-04/05 portray each hue with its shared glyph |
| Band 1's small space produces duplicates (146 of 296 attempts on the model) | Attempts per level 2,000; the probe measures |
| Generated levels use an idea before its band (band 1 `shared`, band 3 `hub`) | `untaught` through `CurriculumIdeas.isTaught` |
| A band exceeds the 30 s test class limit | One band per test case; the probe measures before the full compile |

## Complexity Tracking

No constitution violation; nothing to justify.
