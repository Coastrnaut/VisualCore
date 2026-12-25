# Implementation Plan: R03-G12-03 — Neon Mosaic Route: procedural level compiler and authored curriculum

**Branch**: `r03-g12-03-procedural-level-compiler-and-autho` (spec directory only; work on `main`) |
**Date**: 2026-12-25 | **Spec**: [spec.md](spec.md)

**Input**: the feature specification (specify and clarify sessions of 2026-12-25) and the committed sources at
6cf54fb3d.

## Summary

This feature adds:

- **Two lifted steps (shared).** `GridSymmetry` with `CellGrid.symmetries` and `CellGrid.image(of:under:)` in
  VisualCoreMath (the 8 or 4 symmetries of a rectangular board), and `PuzzleWalk.walk(_:from:steps:random:)` in
  VisualCoreSimulation (a seeded walk over any `PuzzleRules` that never returns to the state it just left), each in a
  new file (spec clarify Q1; research D1). No existing game changes.
- **`NeonMosaicRouteCompiler` (NeonMosaicRouteCore).** It turns a recipe (board, walls, δ, source, target hues, pins,
  start hues) into an exact level; generates recipes from a hidden target within a band shape by the route-first
  draw G1 … G5 of research D2; repairs extra solving arrangements by pinning the first competitor's first differing
  square (D3); walks the start with the shared walk; keys levels over at most 192 exact images (D4); and accepts a
  level only through the shared `CurriculumAcceptance.accept` after the R03-G12-02 solver proves one solving
  arrangement with a certificate within its 65,536-entry limit (clarify Q2, Q3).
- **`NeonMosaicRouteCurriculum` (NeonMosaicRouteCore).** The manifest (id "neon-mosaic-route", seed
  0x0000c20858c7204b, 5 band shapes, 10 authored recipes), the catalog of 100 entries with its digest, world, tier and
  variety, and the stored JSON resource `NeonMosaicRouteCurriculum.json` that the app loads and verifies (clarify Q4).

The design mirrors R03-G11-03 (Sinewave Sculptor, implement round 1 committed 2026-12-25) and R03-G10-03 (Standing
Wave Garden, pass 2026-12-24). No change to the R03-G12-01/02 files.

## Technical Context

- **Language/Version:** Swift 6 (strict concurrency; pure value types, `Sendable`; typed throws).
- **Primary Dependencies:** R03-G12-01/02 Core (`NeonMosaicRouteLevel` with its validating initializer
  `init(version:id:rows:columns:walls:delta:source:hues:pinned:budget:certifiedImpossible:)`, `openSquares`,
  `movableSquares`, `startArrangement`, `arrangementCount`, `fingerprint`, `canonicalData`; `MosaicArrangement`
  (`hues`, `line`); `NeonMosaicRouteWave` `physicalJudge`, `judge`, `variables`, `domain`, `swaps`, `swapped`,
  `squareID`, `square(_:id:)`; `MosaicJudgement.canonicalText`; `NeonMosaicRoutePuzzle` (`PuzzleRules` with
  `MosaicArrangement` and `CellPair`); `NeonMosaicRouteSolver.solve(_:start:budget:)`, `defaultBudget` 4,000,000,
  `certificateLimit` 65,536; `MosaicWitness`, `MosaicContrast`, `MosaicSolverResult`, `MosaicSolverError`;
  `NeonMosaicRouteReplay` `verify`/`verifyCertificate`/`actions(for:level:)`); VisualCoreSimulation (`SeededRandom`,
  `SeedDerivation`, `CurriculumAcceptance`, `CurriculumSolveSummary`, `CurriculumBandAssembly` with `joinBands`,
  `CurriculumBandFiller`, `CurriculumRejection`, `CurriculumManifestCheck`, `CurriculumText`, `CurriculumDocument` with
  `decodeCatalog`, `CurriculumRepair` with `CurriculumProbe`, `CurriculumDraw` (`competitor`, `indices`),
  `CurriculumIdeas.isTaught`, `CanonicalJSON` with `leastFingerprint`, `PuzzleValidator`, `PuzzleReplay.replayed`,
  `LevelVarietyPlanner`, `ProductRefutation`); VisualCoreMath (`CellGrid`, `CellPair`, `HueStep`, `StableHash`). No new
  package dependency.
- **Storage:** one bundled resource, `NeonMosaicRoute/Core/Resources/NeonMosaicRouteCurriculum.json` (schema 1), the
  first resource of `NeonMosaicRouteCore`.
- **Testing:** Swift Testing on the host and on the iOS 27.2 and 26.5 simulators (package tests only).
- **Target Platform:** iOS 26+, macOS 15 host.
- **Project Type:** a pure-logic module inside the shared experience package of the one app (ADR-0009).
- **Performance Goals:** measured, not asserted on CI. On the model (research §Tuning) the largest accepted level
  needed 71,561 search nodes and 20,784 states, and band 5 took 632 attempts; the Swift figures come from the probe
  test. One band per test case; band 5 alone compiles in about 32 s on the host (debug), so the curriculum class takes
  about 42 s (research §Tuning); loading the resource well under 1 s.
- **Constraints:** deterministic; no clock, no system random source, no file input to the compiler; integers only;
  no change to existing behaviour (the R03-G12-01/02 pins and every earlier curriculum unchanged).
- **Scale/Scope:** 2 new shared source files and 2 new shared test files; 3 new game source files (compiler,
  curriculum, authored recipes), 1 resource, 3 new game test files (one the probe); a `Package.swift` resources entry;
  API baseline lines for the two lifted steps only.

## Constitution Check

*GATE: passed before Phase 0 research; re-checked after Phase 1 design (unchanged).*

| Principle | Check | Result |
|---|---|---|
| I Proven renderer only | No rendering and no GL; R03-G12-04/05 render these levels on the existing ANGLE path. | PASS |
| II App-neutral public API | `GridSymmetry` and `PuzzleWalk` are game-free (a grid, any `PuzzleRules`), with `///` docs, in the baseline. | PASS |
| II-a Preserve the reference | No ProjectM type; the seven-step reference regression runs in two chunks. | PASS |
| III GPU lifecycle | Not applicable: pure CPU logic, no context, no thread ownership. | PASS |
| IV Host-testable, test-first | Every new function has host tests written before it; the counterexamples are fixed fixtures. | PASS |
| V Implementation before devices | No device items, no device automation; nothing waits for ImplementationLock-100. | PASS |
| VI Evidence over assertion | Witness replay, certificate re-check, brute force and `certify` on bands 1 … 4, digest on 3 platforms, resource byte equality; model figures labelled as model. | PASS |
| VII Native, accessible UI | No UI in this feature (teaching notes are data for later features). | PASS |
| VIII Public Apple APIs | `Bundle.module`, `JSONEncoder`, `JSONDecoder` only; nothing collected or sent. | PASS |
| IX Bounded untrusted input | The resource is decoded with every level re-validated by the level initializer, the schema and the digest; refusals `r3-g12.curriculum`. | PASS |
| X Licensing and provenance | Levels are generated by code from a fixed seed or written by the lead's agents; no external content. | PASS |
| XI One app, stable identity | Extends `NeonMosaicRouteCore`; no target, bundle id, scheme or store listing; experience id unchanged. | PASS |
| XII One purchase, no advertising | Unaffected; premium via the shared purchase controller. | PASS |
| XIII Code-driven visuals | Level data only; the variety record feeds code-only visuals later. | PASS |

CLAUDE.md rule 13 (reuse): two steps are lifted, not copied; every other step uses the committed shared assembly,
filler, repair, competitor pick, idea gate, manifest check, key, text, document and acceptance. Post-design re-check:
unchanged (pass).

## ADR statement

No new ADR. The feature adds game-free helpers to existing shared modules, the same kind of lift as R03-G10-03 and
R03-G11-03, and stays within ADR-0009 and ADR-0010. Nothing changes a target, a dependency direction, the renderer,
the purchase model or the device policy.

## Architecture

```text
MosaicCurriculumManifest.standard (id "neon-mosaic-route", seed 0x0000c20858c7204b, 5 MosaicBandShape,
                                   10 MosaicRecipe)
  └─ NeonMosaicRouteCompiler.compile(manifest)
       CurriculumBandAssembly.joinBands(bandCount 5, band: compileDetailed, key: geometryKey, position)
       per band b: CurriculumBandAssembly.assemble(band, shapeCount 5, perBand 20, authored 2, attempts, seed,
                     check: authored recipe i → level(from:id:"nm-key", budget 60) → accept(..., moves 1...60)
                            → ideas taught? → key/fingerprint unseen? or throw .recipe(index:reason:)
                     candidate (random from the filler): {
                       draft  = generate(shape, &random)      → "noRoute" | "movable" | "space" | "targetFails"
                         size, wall count, source, δ; route-first fork-aware DFS (≤ 2,000 steps), walls = missed
                         squares (G1, G2); h0; target hues h0 + k·δ along the route; m, extra pins (G3); movable
                         region grown from a drawn square (G4)
                       CurriculumRepair.repaired(draft, maxRounds 8,
                         probe: solve(level with start = target) → settled | ambiguous | "uncertified",
                         repair: pin the competitor's first differing movable square, nil below the movable minimum)
                       walk   = PuzzleWalk.walk(puzzle, from: target, steps: drawn in shape.walk, &random) → "walk"
                                start = PuzzleReplay.replayed(puzzle, moves: walk, from: target)    (G5)
                       level  = level(from: recipe with start, "nm-key", 60) ?? "invalidLevel"
                       accept(level, target, shape.moves, slack) → rejection | witness
                       CurriculumIdeas.isTaught(ideas, band b, introduction) false → "untaught"
                       fingerprint or geometry key in seen → "duplicate"
                     })
                   → authored values, then generated sorted by (swapCount, fingerprint); ids nm-001 …;
                     rebuilt with final id and budget = swaps + slack; world, tier, variety per entry
       entries → NeonMosaicRouteCurriculum (digest via CurriculumText.catalogDigest)
  catalog.encoded() ⇄ CurriculumDocument<StoredEntry> ⇄ Resources/NeonMosaicRouteCurriculum.json
                    ⇄ load() = CurriculumDocument.decodeCatalog(data, schema 1, as: MosaicCurriculumError.self, ...)
accept: physicalJudge(target) == .solved? (targetFails) → NeonMosaicRouteSolver.solve(level, start: nil,
        budget 4,000,000) (a thrown MosaicSolverError is invalidLevel; stranded → kind unsolvable)
        → CurriculumAcceptance.accept(witness, kind, summary, moves, slack, largestBudget 60,
          replays: NeonMosaicRouteReplay.verify on the level rebuilt with budget swaps + slack)
        verdict order (shared): trivial → unsolvable → undecided → uncertified → ambiguous → targetFails
                                → outOfBand → overBudget → noContrast → unverified
```

### Call and data flow

1. The test target (never the app) calls `compile` or `compileBand`; the shared filler hands each attempt a
   `SeededRandom` seeded from the manifest seed, the global level index and the attempt index (research D5).
2. `generate` draws only from that source, in the fixed order of research D2, using `CellGrid` neighbours for the
   route and the movable region.
3. `CurriculumRepair.repaired` alternates the probe (one solve with the target as start; `trivial` with its count and
   certificate) and the repair; the competitor vector comes from `CurriculumDraw.competitor` over the certificate's
   `solution` entries, and `NeonMosaicRouteWave.arrangement(_:values:)` turns it into hues inside the repair closure.
4. The walk draws its length, then one swap per step through `PuzzleWalk.walk`; the start is the replayed state.
5. `accept` builds the `CurriculumSolveSummary` through `CurriculumAcceptance.accept` (clarify Q2) and returns the
   witness or the first rejection.
6. The filler sorts and deduplicates; `finalEntries` rebuilds the levels with ids and budgets, adds world, tier and
   variety; `joinBands` refuses a key repeated across bands; `encoded()` writes the resource when
   `VC_WRITE_CURRICULUM` is set in the test.
7. The app (a later feature) calls `NeonMosaicRouteCurriculum.load()`: resource bytes, schema, every level's
   validating decode, every witness, digest; any refusal is `MosaicCurriculumError` with reason code
   `r3-g12.curriculum`.

### Package dependency graph

```text
VisualCoreMath (+ GridSymmetry) ◄── VisualCoreSimulation (+ PuzzleWalk; no new dependency)
      ▲                                   ▲
      └──── NeonMosaicRouteCore (+ compiler, curriculum, authored recipes, resource) ◄── its CoreTests
```

`Package.swift` gains `resources: [.copy("Resources/NeonMosaicRouteCurriculum.json")]` for `NeonMosaicRouteCore`
(`Packages/ExperiencesRound03/Package.swift:234-237` declares the target without resources today). No product, target
or test target is added.

### XcodeGen

No change. `project.yml` does not link `NeonMosaicRouteCore` (checked 2026-12-25); it is linked at the integration
gate X-R03-G12. `docs/apps/` holds no Neon Mosaic Route manifest yet.

### Context lifecycle and CPU/renderer isolation

None: no GL context, no Metal, no threads. The compiler reads only the wave rules, the solver and the replay; the
scene compiler (R03-G12-04) and lighting (R03-G12-05) later portray its levels from the stored resource. No
Swift/GLSL boundary in this feature.

## Project Structure

### Documentation (this feature)

```text
specs/r03-g12-03-procedural-level-compiler-and-autho/
├── spec.md, plan.md, research.md, data-model.md, quickstart.md
├── contracts/curriculum.md          # the Neon Mosaic Route compiler and curriculum
├── contracts/grid-symmetry-walk.md  # the two shared steps
├── checklists/
└── tasks.md                         # /speckit-tasks
```

### Source Code (repository root) and file ownership

| File | Change | Owner |
|---|---|---|
| `Packages/VisualCore/Sources/VisualCoreMath/GridSymmetry.swift` | new (`GridSymmetry`, `CellGrid.symmetries`, `image(of:under:)`) | agent A |
| `Packages/VisualCore/Tests/VisualCoreMathTests/GridSymmetryTests.swift` | new | agent A |
| `Packages/VisualCore/Sources/VisualCoreSimulation/PuzzleWalk.swift` | new (`PuzzleWalk.walk`) | agent B |
| `Packages/VisualCore/Tests/VisualCoreSimulationTests/PuzzleWalkTests.swift` | new | agent B |
| `Packages/ExperiencesRound03/NeonMosaicRoute/Core/NeonMosaicRouteCompiler.swift` | new | agent C |
| `Packages/ExperiencesRound03/NeonMosaicRoute/CoreTests/NeonMosaicRouteCompilerTests.swift` | new | agent C |
| `Packages/ExperiencesRound03/NeonMosaicRoute/Core/NeonMosaicRouteCurriculum.swift` | new | agent D |
| `Packages/ExperiencesRound03/NeonMosaicRoute/CoreTests/NeonMosaicRouteCurriculumTests.swift` | new | agent D |
| `Packages/ExperiencesRound03/NeonMosaicRoute/Core/NeonMosaicRouteCurriculum+Authored.swift` | new | agent E |
| `Packages/ExperiencesRound03/NeonMosaicRoute/CoreTests/NeonMosaicRouteProbeTests.swift` | new | lead |
| `Packages/ExperiencesRound03/NeonMosaicRoute/Core/Resources/NeonMosaicRouteCurriculum.json` | new, generated | lead |
| `Packages/ExperiencesRound03/Package.swift` | modify (resources entry) | lead |
| `docs/api/visualcore-public-api.txt`, `Packages/VisualCore/README.md` | modify | lead |
| `README.md`, `docs/automatedtesting.md` | modify | lead |
| `.github/workflows/ci.yml` | none expected (NeonMosaicRoute already in round-three group c, line 312) | lead |

Interfaces: [contracts/curriculum.md](contracts/curriculum.md), [contracts/grid-symmetry-walk.md](
contracts/grid-symmetry-walk.md). Data: [data-model.md](data-model.md).

## Fail-closed paths and numeric stability

- **Integers only.** Hues are integers mod 12 (`HueStep`), squares are row-major indices, keys are canonical JSON
  text; the only `Double` values are the variety record from the shared planner (stored as JSON numbers, as in every
  earlier curriculum).
- **Recipes.** Every drawn value lies inside the R03-G12-01 ranges; the level initializer validates it, and a refused
  recipe is `invalidLevel` (generated) or `.recipe(index:reason:)` with the level's reason code, for example
  `r3-g12.pinned` (authored).
- **Routes.** The route DFS stops after 2,000 expansion steps (`noRoute`); its fork rule makes the target solve by
  construction, and `physicalJudge(target) == .solved` is still checked (`targetFails`).
- **Uniqueness.** Accepted only with a certificate (nil past 65,536 entries: `uncertified`) and a solution count of
  1; the tests re-check every certificate with `NeonMosaicRouteReplay.verifyCertificate`. The repair rejects as
  `ambiguous` what 8 pins, or the band's movable minimum, cannot settle.
- **Reachability.** The walk is a path from the target, so the start reaches it; the solver's witness proves the
  fewest swaps, and `stranded` (a generator fault) is rejected as `unsolvable`.
- **Search bounds.** Solver budget 4,000,000 per solve; at most 8 repair rounds per candidate; at most 2,000 route
  steps; walks of at most 20 swaps; attempts per level bounded by the shape (2,000 in the standard manifest, at most
  10,000); at most 192 key images per level.
- **Shared steps.** `image(of:under:)` returns nil for a cell outside the grid or a symmetry the grid does not have
  (a quarter turn of a non-square grid); `walk` returns nil for negative steps or a step without a move, and never
  returns a move list that `PuzzleReplay.replayed` refuses.
- **Catalog.** Fewer than 100 accepted levels throws `.exhausted(band:level:rejections:)`; `load` refuses another
  schema, a wrong digest or any malformed field, level or witness, all with reason code `r3-g12.curriculum`.

## Memory budget

Bounded by the solver: one solve holds at most 65,536 certificate entries and one 24-byte entry per discovered
arrangement (at most 40,320 by the band table, under 1 MB; the R03-G12-02 lift measured about 97 bytes per state, so
under 4 MB with its table). Per candidate one route of at most 30 squares and at most 192 key images of at most 30
hues each. The resource is estimated at under 300 KB (100 entries of at most about 2.5 KB: 30 hues, 18 pins, 10
swaps, the contrast and the variety); one decoded catalog in memory. Certificates are not stored (the tests recompute
them).

## Tests and commands

All evidence: `python3 scripts/migration_ledger.py run-check --gate R03-G12-03 --name <check> -- <command>` with
relative paths only. Builds and app tests run in the foreground, each under 540 s.

| Check | Command |
|---|---|
| `baseline` | `git diff --exit-code --stat 6cf54fb3d -- Packages/VisualCore/Sources docs/api Packages/ExperiencesRound03/NeonMosaicRoute/Core` |
| `host-math` | `swift test --package-path Packages/VisualCore --filter GridSymmetryTests` |
| `host-walk` | `swift test --package-path Packages/VisualCore --filter PuzzleWalkTests` |
| `probe` | `swift test --package-path Packages/ExperiencesRound03 --filter NeonMosaicRouteProbeTests` |
| `host-core`, `host-core-r2` | `swift test --package-path Packages/ExperiencesRound03 --filter NeonMosaicRouteCoreTests` |
| `api` | `python3 scripts/check_public_api.py` |
| `documented-api-math` | `python3 scripts/check_documented_api.py --sources Packages/VisualCore/Sources/VisualCoreMath` |
| `documented-api-sim` | `python3 scripts/check_documented_api.py --sources Packages/VisualCore/Sources/VisualCoreSimulation` |
| `documented-api-core` | `python3 scripts/check_documented_api.py --sources Packages/ExperiencesRound03/NeonMosaicRoute/Core` |
| `core-27`, `core-26` | `python3 scripts/xcodebuild_package.py --package Packages/ExperiencesRound03 --scheme ExperiencesRound03-Package --destination sim-27.2` (then `sim-26.5`) `--action test --only-testing NeonMosaicRouteCoreTests --result-name r03g1203-core-27` (`-26`) |
| `math-27`, `math-26`, `sim-27`, `sim-26` | `python3 scripts/xcodebuild_package.py --package Packages/VisualCore --scheme VisualCore-Package --destination sim-27.2` (then `sim-26.5`) `--action test --only-testing VisualCoreMathTests` (then `VisualCoreSimulationTests`) `--result-name r03g1203-<check>` |
| `ci-mirror-c` | `swift test --package-path Packages/ExperiencesRound03 --filter` with group c's filter from `ci.yml` line 312 |
| `baseline-host` | `swift test --package-path Packages/VisualCore` |
| `reference-1` | `python3 scripts/release_check.py --only reference-engine-xcframework reference-build-projectm-ios-sim reference-clean` |
| `reference-2` | `python3 scripts/release_check.py --only reference-test-anglerendering-ios27 reference-test-anglerendering-ios26 projectm-reference-ios27 projectm-reference-ios26` |
| `script-tests` | `python3 scripts/test_scripts.py` in its three parts (alone; no run-check or tick meanwhile) |
| `docs` | `python3 scripts/validate_docs.py` |
| `catalog` | `python3 scripts/build_catalog.py --check` (last, before seal and record) |

- **Fixtures:** recipes in code; the standard seed; a test-only small manifest for refusals and exhaustion; the four
  spec counterexamples as fixed levels with their numbers from the spec. No placeholder levels. Pins follow the
  "RECORD" rule (pin after the writing run and two agreeing host runs).
- **References:** the solver and an independent certificate re-check on all 100 levels; an in-test brute force over
  every arrangement of the movable tiles with `physicalJudge`, and `PuzzleValidator.certify`, on every level of bands
  1 … 4 (at most 5,040 arrangements each); resource byte equality with a fresh compile, one band per test case.
- **Resource bootstrap:** until the first compile the resource holds `{}` in the working tree only (as R03-G10-03 and
  R03-G11-03); the `Package.swift` entry is committed together with the generated file.
- **Simulator matrix:** `sim-27.2` and `sim-26.5` by runtime name, package tests only; the resource is loaded from
  `Bundle.module` and its digest equals the pin on both.
- **Device automation prepared but disabled:** none for this feature (pure logic; no device row, no `[device]`
  task).
- **Type-check:** the new test files are scanned with `-warn-long-expression-type-checking` before pushing (loops,
  not nested literals).

## Rollback

Revert the commits. The Neon Mosaic Route change is additive; the shared lifts are new files used by no other game.

## Parallel work and ownership

- **The lead:** `Package.swift`, the probe test, the generated resource, tuning of the standard manifest's attempt
  limits after the first compile, the API baseline, the READMEs and documents, every run, pin, tick and commit.
- **Agent A:** `GridSymmetry.swift` and `GridSymmetryTests.swift` (contract grid-symmetry-walk.md).
- **Agent B:** `PuzzleWalk.swift` and `PuzzleWalkTests.swift` (contract grid-symmetry-walk.md).
- **Agent C:** `NeonMosaicRouteCompiler.swift` and `NeonMosaicRouteCompilerTests.swift` (generation, repair, walk
  call, acceptance, geometry key, ideas, compile, the four counterexamples).
- **Agent D:** `NeonMosaicRouteCurriculum.swift` (ideas, recipe, band shape, manifest with the standard shapes, entry,
  error, catalog, digest, encoding, decode, load) and `NeonMosaicRouteCurriculumTests.swift`.
- **Agent E:** `NeonMosaicRouteCurriculum+Authored.swift`: the 10 authored recipes (`standardAuthored`), each checked
  on the lead's Python model (`g1203/model`, built on the R03-G12-02 model that reproduces the committed pins) for one
  solving arrangement, a contrast and swaps 1 … 60; the Swift tests are the evidence.

One writer per file; agents draft in scratchpad copies against the contracts, never build, test, commit or push; the
lead retests every draft before a task is ticked. Model files: `SinewaveSculptorCompiler.swift`,
`SinewaveSculptorCurriculum.swift`, `SinewaveSculptorCurriculum+Authored.swift` and their tests (R03-G11-03).

## Pre-mortem (chromatic logic as it bears on a compiler)

| Risk | What catches it |
|---|---|
| A target route forks because an earlier route square of the wanted hue touches the current one (counterexample 1) | The fork-aware route rule (D2, G2) refuses such squares; `targetFails` catches any fault |
| Strides of period 2, 4 or 6 almost never give a route | Those δ values are left out of every band (spec band table); the probe counts `noRoute` |
| Two arrangements solve the target level (counterexample 2) | The pin repair (D3) through the shared `CurriculumRepair`; `ambiguous` past 8 pins or the movable minimum |
| A certificate exceeds the solver's 65,536 entries (99 band-5 candidates on the model) | `uncertified`; the fallback narrowing order of clarify Q3 if band 5 cannot fill |
| A turned, mirrored, recoloured or negated copy passes as a new level (counterexample 3) | The geometry key over at most 192 exact images on the target hues (D4) |
| A walk lands closer to the target than drawn (counterexample 4), so swap counts cluster low and medians do not rise | Acceptance tests the solver's swap count; the walk ranges are wider than the swap ranges; the probe checks strictly rising medians (bands 3 and 4 sit at their minimum on the model) |
| Near-identical hues are hard to tell apart on screen (the source's "near-similar hues" risk) | Out of scope for the rules: uniqueness is exact on integers; R03-G12-04/05 portray each hue with its shared `HueGlyph` |
| A generated level uses an idea before its band teaches it (a 4 × 4 board without walls is `bigBoard` in band 3) | `untaught` through `CurriculumIdeas.isTaught` (8 of 339 band-3 attempts on the model) |
| Band 1 runs out of distinct targets (176 duplicates on the model) | The probe measures; attempts per level 2,000; fallback: add 2 × 4 boards to band 1 (narrowing never widens, so this needs an analyze note) |
| Band 5 exceeds the 30 s test class limit | One band per test case; the probe measures before the full compile |

## Complexity Tracking

No constitution violation; nothing to justify.
