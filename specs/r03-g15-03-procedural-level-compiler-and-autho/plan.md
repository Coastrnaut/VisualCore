# Implementation Plan: R03-G15-03 — Interference Orchard: procedural level compiler and authored curriculum

**Branch**: `r03-g15-03-procedural-level-compiler-and-autho` (spec directory only; work on `main`) |
**Date**: 2026-12-25 | **Spec**: [spec.md](spec.md)

**Input**: the feature specification (specify and clarify sessions of 2026-12-25) and the committed sources at
1402d5494.

## Summary

This feature adds, all inside `InterferenceOrchardCore` (no VisualCore change, spec clarify Q1):

- **`InterferenceOrchardCompiler`.** It turns a recipe (grid, wave number, thresholds, emitter cells, hidden target,
  pinned emitters, spots with growth flags, start) into an exact level; generates recipes from a hidden target within
  a band shape (spec clarification 2: turnable powers 1 … 3, thresholds drawn from the target's own free-cell
  intensities, spots on lit and allowed dark cells); runs the shared `CurriculumRepair` with an exact *screen* as its
  probe (research D3: the first solving setting other than the target in the solver's entry order, or none); draws
  the start with the shared `CurriculumDraw.start`; keys levels by the 8-image translated geometry key (clarify Q3);
  and accepts a level only through the shared `CurriculumAcceptance.accept` after the R03-G15-02 solver proves one
  solving setting with a certificate.
- **`InterferenceOrchardCurriculum`.** The manifest (id "interference-orchard", seed 0x00003e65615476de, 5 band
  shapes, 10 authored recipes), the catalog of 100 entries with its digest, world, tier and variety, and the stored
  JSON resource `InterferenceOrchardCurriculum.json` that the app loads and verifies.

The design mirrors R03-G14-03 (Surface Sonata), including band 5's recompilation one slot per test case through the
shared `CurriculumBandFiller.fillOne`. No change to the R03-G15-01/02 files.

## Technical Context

- **Language/Version:** Swift 6 (strict concurrency; pure value types, `Sendable`; typed throws).
- **Primary Dependencies:** R03-G15-01/02 Core (`InterferenceOrchardLevel` with its validating initializer
  `init(version:id:width:height:emitterCells:powers:phases:pinned:spotCells:growth:waveNumber:lightThreshold:`
  `scorchCap:budget:certifiedImpossible:) throws(InterferenceOrchardError)`, `turnableEmitters`, `startSetting`,
  `settingCount`, `fingerprint`, `emitterPoint`, `spotPoint`; `OrchardSetting` (`powers`, `phases`, `line`);
  `InterferenceOrchardField` `table`, `intensities`, `contribution`, `physicalJudge`, `judge`, `variables`,
  `setting(_:values:)`, `dialID`; `OrchardJudgement.canonicalText`; `InterferenceOrchardSolver.solve(_:start:budget:)`,
  `defaultBudget` 4,000,000; `OrchardWitness`, `OrchardContrast`, `OrchardSolverResult`, `OrchardSolverError`;
  `InterferenceOrchardReplay` `verify`/`verifyCertificate`/`actions(for:in:)`); VisualCoreSimulation (`SeededRandom`,
  `SeedDerivation`, `CurriculumAcceptance`, `CurriculumSolveSummary`, `CurriculumBandAssembly` with `joinBands`,
  `CurriculumBandFiller` with `fillOne`, `CurriculumRejection`, `CurriculumManifestCheck`, `CurriculumText`,
  `CurriculumDocument` with `decodeCatalog`, `CurriculumRepair` with `CurriculumProbe`, `CurriculumDraw` (`start`,
  `competitor`), `CurriculumIdeas` (`isTaught`), `CanonicalJSON` with `leastFingerprint`, `PuzzleValidator`,
  `LevelVarietyPlanner`, `ProductRefutation`); VisualCoreMath (`CyclicProfile.weightedSum`, `GridPoint`
  `manhattanDistance`, `DialTurn`, `RingTurns`, `StableHash`). No new package dependency.
- **Storage:** one bundled resource, `InterferenceOrchard/Core/Resources/InterferenceOrchardCurriculum.json`
  (schema 1), the first resource of `InterferenceOrchardCore`.
- **Testing:** Swift Testing on the host and on the iOS 27.2 and 26.5 simulators (package tests only); parameterized
  arguments run in parallel, which the band-5 slot split relies on.
- **Target Platform:** iOS 26+, macOS 15 host.
- **Project Type:** a pure-logic module inside the shared experience package of the one app (ADR-0009).
- **Performance Goals:** measured, not asserted on CI. Model: 5.2 … 19.0 attempts per accepted level (spec
  grounding); solver work 53, 2,549 or 122,357 nodes by turnable count (R03-G15-02). Budget: every test case under
  30 s on the host, band 5's recompilation as 18 parallel cases; the Swift figures go to research §Tuning after the
  probe test runs. Loading the resource well under 1 s.
- **Constraints:** deterministic; no clock, no system random source, no file input to the compiler; integers only;
  no change to existing behaviour (the R03-G15-01/02 pins and every earlier curriculum digest unchanged).
- **Scale/Scope:** 3 new game source files (compiler, curriculum, authored recipes), 1 resource, 3 new game test
  files (one the probe); a `Package.swift` resources entry; no API baseline change.

## Constitution Check

*GATE: passed before Phase 0 research; re-checked after Phase 1 design (unchanged).*

| Principle | Check | Result |
|---|---|---|
| I Proven renderer only | No rendering and no GL; R03-G15-04/05 render these levels on the existing ANGLE path. | PASS |
| II App-neutral public API | No VisualCore change; game API in `InterferenceOrchardCore` with `///` docs. | PASS |
| II-a Preserve the reference | No ProjectM type; the seven-step reference regression runs in two chunks. | PASS |
| III GPU lifecycle | Not applicable: pure CPU logic, no context, no thread ownership. | PASS |
| IV Host-testable, test-first | Every new function has host tests; the counterexamples are fixed fixtures. | PASS |
| V Implementation before devices | No device items, no device automation; nothing waits for ImplementationLock-100. | PASS |
| VI Evidence over assertion | Witness replay, certificate re-check, brute force and `certify`, screen = solver, digest on 3 platforms, resource byte equality; model figures labelled as model. | PASS |
| VII Native, accessible UI | No UI in this feature (teaching notes are data for later features). | PASS |
| VIII Public Apple APIs | `Bundle.module`, `JSONEncoder`, `JSONDecoder` only; nothing collected or sent. | PASS |
| IX Bounded untrusted input | The resource is decoded with every level re-validated by the level initializer, the schema and the digest; refusals `r3-g15.curriculum`. | PASS |
| X Licensing and provenance | Levels are generated by code from a fixed seed or written as recipes checked on the lead's model; no external content. | PASS |
| XI One app, stable identity | Extends `InterferenceOrchardCore`; no target, bundle id, scheme or store listing. | PASS |
| XII One purchase, no advertising | Unaffected; premium via the shared purchase controller. | PASS |
| XIII Code-driven visuals | Level data only; the variety record feeds code-only visuals later. | PASS |

CLAUDE.md rule 13 (reuse): every game-free step uses the committed shared filler (with `fillOne`), assembly, repair,
draw, competitor pick, idea gate, manifest check, key, text, document and acceptance; nothing is copied.

## ADR statement

No new ADR. The feature adds game logic inside an existing experience module and uses shared steps unchanged, within
ADR-0009 and ADR-0010.

## Architecture

```text
OrchardCurriculumManifest.standard (id "interference-orchard", seed 0x00003e65615476de, 5 OrchardBandShape,
                                    10 OrchardRecipe)
  └─ InterferenceOrchardCompiler.compile(manifest)
       CurriculumBandAssembly.joinBands(bandCount 5, band: compileDetailed, key: geometryKey, position)
       per band b: CurriculumBandAssembly.assemble(...,
                     check: authored recipe i → repaired (0 rounds) → level → accept(..., moves 1...27)
                            → taught? → unseen? or .recipe(index:reason:)
                     candidate (random from the filler, one slot via CurriculumBandFiller.fillOne): {
                       draft = generate(shape, &random)
                         width, height, P; emitter cells (Fisher–Yates prefix); k; target power 1…3 and phase
                         per emitter; T, S from the target's free-cell intensities (→ "dark");
                         first spot lit and growth; further spots lit or (allowed) dark (→ "crowded")
                       offset = int(0 … free cells − 1)
                       CurriculumRepair.repaired(draft, maxRounds 8,
                         probe: screen(draft) → settled | ambiguous(goal, [first other solution]),
                         repair: the first allowed free cell from offset whose class differs under the
                                 competitor becomes a spot while spots < mostSpots, else nil)
                       start = CurriculumDraw.start(target, sizes [4, 12] per turnable emitter,
                                 halfWidths [h, 6], moves n…n, tries 64,
                                 distance: power line + phase ring distance,
                                 solves: physicalJudge == .solved)  → "noCandidate"
                       level = level(from: recipe, "io-key", 60) ?? "invalidLevel"
                       accept(level, target, shape.moves, slack) → rejection | witness; moves ≠ n → "turnsMismatch"
                       CurriculumIdeas.isTaught(ideas, band b, introduction) false → "untaught"
                       fingerprint or geometry key in seen → "duplicate"
                     })
                   → authored values, then generated sorted by (moveCount, fingerprint); ids io-001 …;
                     rebuilt with final id and budget = moves + slack; world, tier, variety, slot, attempt per entry
       entries → InterferenceOrchardCurriculum (digest via CurriculumText.catalogDigest)
  catalog.encoded() ⇄ CurriculumDocument<StoredEntry> ⇄ Resources/InterferenceOrchardCurriculum.json
                    ⇄ load() = CurriculumDocument.decodeCatalog(data, schema 1, as: OrchardCurriculumError.self, ...)
accept: physicalJudge(target) == .solved? (targetFails) → InterferenceOrchardSolver.solve(level, start: nil,
        budget 4,000,000) (a thrown solver error is invalidLevel)
        → CurriculumAcceptance.accept(witness, kind, summary, moves, slack, largestBudget 60,
          replays: InterferenceOrchardReplay.verify on the level rebuilt with budget moves + slack)
```

The screen (research D3) enumerates every setting of the turnable dials in the solver's entry order on precomputed
per-emitter intensity tables at the spots and stops at the first solving setting other than the target. It only
steers the repair: a level is accepted on the solver's count and certificate alone, and the tests require screen and
solver to agree on every catalog level and fixture.

### Call and data flow

1. The test target (never the app) calls `compile`, `compileBand` or `compileSlot`; the shared filler hands each
   attempt a `SeededRandom` seeded from the manifest seed, the global level index and the attempt index.
2. `generate` draws only from that source, in the fixed order of spec clarify Q2.
3. `CurriculumRepair.repaired` alternates the screen probe and the repair; the competitor comes from
   `CurriculumDraw.competitor` over the screen's one solution as domain indices (power, phase).
4. The start is drawn by `CurriculumDraw.start` on the turnable emitters' target indices.
5. `accept` builds the `CurriculumSolveSummary` through `CurriculumAcceptance.accept` and returns the witness or the
   first rejection; the move count must equal the drawn n.
6. The filler sorts and deduplicates; `finalEntries` rebuilds the levels with ids and budgets, adds world, tier,
   variety, slot and attempt; `joinBands` refuses a key repeated across bands; `encoded()` writes the resource when
   `VC_WRITE_CURRICULUM` is set in the probe test.
7. The app (a later feature) calls `InterferenceOrchardCurriculum.load()`: resource bytes, schema, every level's
   validating decode, every witness row, digest; any refusal is `OrchardCurriculumError` with reason code
   `r3-g15.curriculum`.

### Package dependency graph

```text
VisualCoreMath ◄── VisualCoreSimulation
      ▲                  ▲
      └──── InterferenceOrchardCore (+ compiler, curriculum, authored recipes, resource) ◄── its CoreTests
```

`Package.swift` gains `resources: [.copy("Resources/InterferenceOrchardCurriculum.json")]` for
`InterferenceOrchardCore` (`Packages/ExperiencesRound03/Package.swift:204` declares the target without resources
today). No product, target or test target is added.

### XcodeGen

No change. `project.yml` does not link `InterferenceOrchardCore`; it is linked at the integration gate X-R03-G15.

### Context lifecycle and CPU/renderer isolation

None: no GL context, no Metal, no threads of its own (Swift Testing's parallel cases each compile their own slot on
value types). The scene compiler (R03-G15-04) and lighting (R03-G15-05) later portray its levels from the stored
resource. No Swift/GLSL boundary in this feature.

## Project Structure

### Documentation (this feature)

```text
specs/r03-g15-03-procedural-level-compiler-and-autho/
├── spec.md, plan.md, research.md, data-model.md, quickstart.md
├── contracts/curriculum.md         # the Interference Orchard compiler and curriculum
├── checklists/
└── tasks.md                        # /speckit-tasks
```

### Source Code (repository root) and file ownership

| File | Change | Owner |
|---|---|---|
| `Packages/ExperiencesRound03/InterferenceOrchard/Core/InterferenceOrchardCompiler.swift` | new | agent C |
| `Packages/ExperiencesRound03/InterferenceOrchard/CoreTests/InterferenceOrchardCompilerTests.swift` | new | agent C |
| `Packages/ExperiencesRound03/InterferenceOrchard/Core/InterferenceOrchardCurriculum.swift` | new | agent D |
| `Packages/ExperiencesRound03/InterferenceOrchard/CoreTests/InterferenceOrchardCurriculumTests.swift` | new | agent D |
| `Packages/ExperiencesRound03/InterferenceOrchard/Core/InterferenceOrchardCurriculum+Authored.swift` | new | agent E |
| `Packages/ExperiencesRound03/InterferenceOrchard/CoreTests/InterferenceOrchardProbeTests.swift` | new | lead |
| `Packages/ExperiencesRound03/InterferenceOrchard/Core/Resources/InterferenceOrchardCurriculum.json` | new, generated | lead |
| `Packages/ExperiencesRound03/Package.swift` | modify (resources entry) | lead |
| `README.md`, `docs/automatedtesting.md` | modify | lead |
| `.github/workflows/ci.yml` | none expected (InterferenceOrchard already in round-three group c) | lead |

## Fail-closed paths and numeric stability

- **Integers only.** Intensities are integer sums of the pinned cosine table (at most 4 · 3 · 16 = 192 in magnitude),
  phases mod 12, table indices mod 24, keys canonical JSON; the only `Double` values are the variety record from the
  shared planner.
- **Recipes.** Every drawn value lies inside the R03-G15-01 ranges; the level initializer validates it; a refused
  recipe is `invalidLevel` (generated) or `.recipe(index:reason:)` with the level's reason code (authored).
- **Uniqueness.** Accepted only with a certificate and a solution count of 1 from the solver; the screen never
  accepts; the tests re-check every certificate with `InterferenceOrchardReplay.verifyCertificate` and compare the
  screen.
- **Reachability.** The start is the target moved by drawn offsets; the solver's witness proves the fewest turns.
- **Search bounds.** Solver budget 4,000,000 per solve; screen at most 110,592 settings per call; at most 8 repair
  rounds; 64 start tries; attempts per level bounded by the shape (2,000 in the standard manifest, at most 10,000);
  8 key images per level.
- **Catalog.** Fewer than 100 accepted levels throws `.exhausted(band:level:rejections:)`; `load` refuses another
  schema, a wrong digest or any malformed field, level or witness row, with reason code `r3-g15.curriculum`.

## Memory budget

Bounded by the solver: at most 131,072 certificate entries per solve (110,592 at most here). The screen holds per
turnable emitter 48 · spots intensities (at most 48 · 12 Int) and one per-spot sum; per candidate at most 64 cells,
12 spots and 8 key images. The resource is estimated at under 400 KB (100 entries of at most about 3 KB); one
decoded catalog in memory; certificates are not stored.

## Tests and commands

All evidence: `python3 scripts/migration_ledger.py run-check --gate R03-G15-03 --name <check> -- <command>` with
relative paths only. Builds and app tests run in the foreground or as bounded background runs, each under 540 s.

| Check | Command |
|---|---|
| `baseline` | `git diff --exit-code --stat 1402d5494 -- Packages/ExperiencesRound03/InterferenceOrchard/Core` (before agents install) |
| `probe` | `swift test --package-path Packages/ExperiencesRound03 --filter InterferenceOrchardProbeTests` |
| `host-core`, `host-core-r2` | `swift test --package-path Packages/ExperiencesRound03 --filter InterferenceOrchardCoreTests` |
| `api` | `python3 scripts/check_public_api.py` |
| `documented-api` | `python3 scripts/check_documented_api.py --sources Packages/ExperiencesRound03/InterferenceOrchard/Core` |
| `core-27`, `core-26` | `python3 scripts/xcodebuild_package.py --package Packages/ExperiencesRound03 --scheme ExperiencesRound03-Package --destination sim-27.2` (then `sim-26.5`) `--action test --only-testing InterferenceOrchardCoreTests --result-name r03g1503-core-27` (`-26`) |
| `ci-mirror-c` | `swift test --package-path Packages/ExperiencesRound03 --filter` with group c's filter from `ci.yml` |
| `round03-curricula` | `swift test --package-path Packages/ExperiencesRound03 --filter 'Curriculum'` (earlier digests unchanged) |
| `type-check-scan` | the new files with `-warn-long-expression-type-checking=100` |
| `reference-1`, `reference-2` | the reference regression in two chunks (`release_check.py --only …`) |
| `script-tests-a`, `-b`, `-c` | `python3 scripts/test_scripts.py -k '__main__.[A-L]*'`, `'__main__.[M-Z]*'`, `'tool_tests_*'` (alone) |
| `docs` | `python3 scripts/validate_docs.py` |
| `catalog` | `python3 scripts/build_catalog.py --check` (last, before seal and record) |

- **Fixtures:** recipes in code; the standard seed; a test-only small manifest for refusals and exhaustion; the three
  spec counterexamples as fixed recipes or levels (counterexample 1 is the committed `r03-g15-cx-off` level). No
  placeholder levels. Pins follow the "RECORD" rule.
- **References:** the solver and an independent certificate re-check on all 100 levels (one parameterized case per
  band-5 level); `PuzzleValidator.certify` and an in-test brute force over every setting with `physicalJudge` on every
  level of bands 1 … 4 and on 4 levels of band 5; the screen against the solver's count; resource byte equality with
  a fresh compile: bands 1 … 4 one case each, band 5 one parameterized case per generated slot.
- **Resource bootstrap:** until the first compile the resource holds `{}` in the working tree only; the
  `Package.swift` entry is committed together with the generated file.
- **Simulator matrix:** `sim-27.2` and `sim-26.5` by runtime name, package tests only.
- **Device automation prepared but disabled:** none for this feature.

## Rollback

Revert the commits. The change is additive (new files, one resources entry).

## Parallel work and ownership

- **The lead:** `Package.swift`, the probe test, the generated resource, tuning of the standard manifest's attempt
  limits, the READMEs and documents, every run, pin, tick and commit.
- **Agent C:** `InterferenceOrchardCompiler.swift` and its tests (generation, silent, dark, crowded, screen, repair,
  start, acceptance, geometry key, ideas, compile and compileSlot, the three counterexamples).
- **Agent D:** `InterferenceOrchardCurriculum.swift` (ideas, recipe, band shape, manifest, entry, error, catalog,
  digest, encoding, decode, load) and its tests.
- **Agent E:** `InterferenceOrchardCurriculum+Authored.swift`: the 10 authored recipes of the spec table (checked on
  the model, `g1503/authored.json`); the Swift tests are the evidence.

One writer per file; agents draft in scratchpad copies, never build, test, commit or push; the lead retests every
draft before a task is ticked. Model files: `SurfaceSonataCompiler.swift`, `SurfaceSonataCurriculum.swift`,
`SurfaceSonataCurriculum+Authored.swift` and their tests (R03-G14-03).

## Pre-mortem (wave mathematics as it bears on a compiler)

| Risk | What catches it |
|---|---|
| A turnable emitter off at the target: all 12 phases solve (counterexample 1) | Target powers 1 … 3; `silent` for recipes |
| A hidden target: another setting has the same class at every free cell (counterexample 3) | The screen finds the competitor; the repair finds no cell; `ambiguous` |
| A mirrored, shifted copy with its emitters reordered passes as new (counterexample 2) | The 8-image translated key with sorted emitters (clarify Q3) |
| Interference makes most drafts ambiguous (every band-5 draft in the model) and a band-5 solve is the costliest step | The screen steers the repair; the solver runs once per surviving candidate; the probe measures |
| Band 5's recompilation exceeds the 30 s test-case limit | One parameterized case per generated slot through `fillOne` |
| Thresholds drawn freely light every cell or none ("wave mathematics visual complexity" in the rules) | T and S drawn from the target's own intensities; a lit, dark or scorched class per cell is exact on integers; R03-G15-04/05 portray it |
| Generated levels use an idea before its band (`wake` before band 4) | `untaught` through `CurriculumIdeas.isTaught` |
| The new resources entry or files change an earlier curriculum | Every earlier curriculum test pins its digest (`round03-curricula`) |

## Complexity Tracking

No constitution violation; nothing to justify.
