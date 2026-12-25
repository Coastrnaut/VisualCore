# Implementation Plan: R03-G10-03 — Standing Wave Garden: procedural level compiler and authored curriculum

**Branch**: `r03-g10-03-procedural-level-compiler-and-autho` (spec directory only; work on `main`) |
**Date**: 2026-12-24 | **Spec**: [spec.md](spec.md)

**Input**: the feature specification (specify and clarify sessions of 2026-12-24) and the committed sources at
0c0366c07.

## Summary

This feature adds:

- **Six lifted curriculum steps (VisualCoreSimulation, shared).** The game-free steps that Polar Waveglass's compiler
  and curriculum hold privately and Standing Wave Garden would copy (spec clarification 6, clarify session 2 Q1;
  research D1): `CurriculumRepair.repaired` with `CurriculumProbe`, `CurriculumDraw.indices`,
  `CurriculumAcceptance.accept`, `CanonicalJSON.leastFingerprint`, `CurriculumBandAssembly.joinBands`, and
  `CurriculumStoreFailure` with `CurriculumDocument.decodeCatalog`. Polar Waveglass adopts all six with its stored
  curriculum, digest and every test unchanged.
- **`StandingWaveGardenCompiler` (StandingWaveGardenCore).** It turns a recipe (width, walls with start positions and
  allowed lists, beds with start modes, allowed lists and amplitudes, seeds with sockets, thorns, hidden target) into
  an exact level, generates recipes from a hidden target within a band shape under the twin rule (research D2), aims
  thorns beyond the target (D3), repairs extra solving settings by narrowing the socket of the lowest seed the first
  competitor moves (D4), keys levels by the exact mirror (D6), and accepts a level only through the lifted
  `CurriculumAcceptance.accept` after the R03-G10-02 solver proves one solving setting with a certificate (clarify
  Q2).
- **`StandingWaveGardenCurriculum` (StandingWaveGardenCore).** The manifest (id, seed, 5 band shapes, 10 authored
  recipes), the catalog of 100 entries with its digest, world, tier and variety, and the stored JSON resource
  `StandingWaveGardenCurriculum.json` that the app loads and verifies (clarify Q4).

The design mirrors R03-G09-03 (Polar Waveglass), which passed on 2026-12-11. No change to the R03-G10-01/02 files.

## Technical Context

- **Language/Version:** Swift 6 (strict concurrency; pure value types, `Sendable`; typed throws).
- **Primary Dependencies:** R03-G10-01/02 Core (`StandingWaveGardenLevel` with `Wall`, `Bed`, `Seed`, `Thorn`,
  `startSetting`, `settingCount`, `fingerprint`, its Codable form and validating initializer; `GardenSetting.line`;
  `StandingWaveGardenField` `readout(_:_:)` (with `heights`), `judge`, `physicalJudge`, `variables`, `domain`,
  `setting(_:values:)`, `dialSteps`; `GardenDial.controlID`; `GardenJudgement`; `StandingWaveGardenPuzzle`
  (`isBoard` checked at plan by the audit, research §0); `StandingWaveGardenSolver.solve` with `defaultBudget`
  4,000,000 and `certificateLimit` 65,536; `GardenWitness`, `GardenContrast`, `GardenSolverResult`;
  `StandingWaveGardenReplay` `verify`/`verifyCertificate`); VisualCoreSimulation (`SeededRandom` `int`/
  `partialShuffle`, `SeedDerivation`, `CurriculumAcceptance`, `CurriculumSolveSummary`, `CurriculumBandAssembly`,
  `CurriculumBandFiller`, `CurriculumCandidate`, `CurriculumRejection`, `CurriculumFillFailure`,
  `CurriculumManifestCheck`, `CurriculumText`, `CurriculumDocument`, `CurriculumDraw`, `CanonicalJSON`,
  `PuzzleValidator`, `LevelVarietyPlanner`, `ProductRefutation`); VisualCoreMath (`StableHash`, `RingTurns`). No new
  package dependency.
- **Storage:** one bundled resource, `StandingWaveGarden/Core/Resources/StandingWaveGardenCurriculum.json`
  (schema 1).
- **Testing:** Swift Testing on the host and on the iOS 27.2 and 26.5 simulators (package tests only).
- **Target Platform:** iOS 26+, macOS 15 host.
- **Project Type:** a pure-logic module inside the shared experience package of the one app (ADR-0009).
- **Performance Goals:** measured, not asserted on CI. The band table bounds every level at 3,072 settings; the
  specify-time model measured at most 343 solver nodes and 287 certificate entries per accepted level. The Swift
  figures come from the probe test (research §Tuning). Each test class stays under 30 s by compiling one band per
  test case; loading the resource well under 1 s.
- **Constraints:** deterministic; no clock, no system random source, no file input to the compiler; integers only in
  the rules; no change to existing behaviour (Polar Waveglass's resource and digest byte-identical).
- **Scale/Scope:** 3 new shared source files (repair, store decode, plus extensions in the committed draw, acceptance,
  canonical JSON and assembly files) and 1 new shared test file; 3 new game source files (compiler, curriculum,
  authored recipes), 1 resource, 3 new game test files (one the probe); Polar Waveglass's compiler and curriculum
  calling the six steps; a `Package.swift` resources entry; API baseline lines for the six steps only.

## Constitution Check

*GATE: passed before Phase 0 research; re-checked after Phase 1 design (unchanged).*

| Principle | Check | Result |
|---|---|---|
| I Proven renderer only | No rendering and no GL; R03-G10-04/05 render these levels on the existing ANGLE path. | PASS |
| II App-neutral public API | The six steps are game-free (integer vectors, generic values and closures), with `///` docs, in the baseline. | PASS |
| II-a Preserve the reference | No ProjectM type; the seven-step reference regression runs in two chunks. | PASS |
| III GPU lifecycle | Not applicable: pure CPU logic, no context, no thread ownership. | PASS |
| IV Host-testable, test-first | Every new function has host tests written before it; the counterexamples are fixed fixtures. | PASS |
| V Implementation before devices | No device items, no device automation; nothing waits for ImplementationLock-100. | PASS |
| VI Evidence over assertion | Witness replay, certificate re-check, brute force and `certify` on every level, digest on 3 platforms, resource byte equality, Polar Waveglass's resource unchanged; model figures labelled as model. | PASS |
| VII Native, accessible UI | No UI in this feature (teaching notes are data for later features). | PASS |
| VIII Public Apple APIs | `Bundle.module`, `JSONEncoder`, `JSONDecoder` only; nothing collected or sent. | PASS |
| IX Bounded untrusted input | The resource is decoded with every level re-validated by the level initializer, the schema and the digest; refusals `r3-g10.curriculum`. | PASS |
| X Licensing and provenance | Levels are generated by code from a fixed seed or written by the lead's agents; no external content. | PASS |
| XI One app, stable identity | Extends `StandingWaveGardenCore`; no target, bundle id, scheme or store listing; experience id unchanged. | PASS |
| XII One purchase, no advertising | Unaffected; premium via the shared purchase controller. | PASS |
| XIII Code-driven visuals | Level data only; the variety record feeds code-only visuals later. | PASS |

CLAUDE.md rule 13 (reuse): six steps are lifted, not copied; every other step uses the committed shared assembly,
filler, manifest check, draw, text, document and verdict. Post-design re-check: unchanged (pass).

## ADR statement

No new ADR. The feature adds game-free helpers to an existing shared module, the same kind of lift as
`CurriculumDraw` (R03-G09-03), `CurriculumAcceptance` (R03-G08-03) and `CurriculumBandAssembly` (R03-G07-03), and
stays within ADR-0009 (one app, experiences in shared packages) and ADR-0010 (constitution 2.0.0). Nothing changes a
target, a dependency direction, the renderer, the purchase model or the device policy.

## Architecture

```text
GardenCurriculumManifest.standard (id "standing-wave-garden", seed, 5 GardenBandShape, 10 GardenRecipe)
  └─ StandingWaveGardenCompiler.compile(manifest)
       CurriculumBandAssembly.joinBands(bandCount 5, band: compileDetailed, key: geometryKey, position)
       per band b: CurriculumBandAssembly.assemble(band, shapeCount 5, perBand 20, authored 2, attempts, seed,
                     check: authored recipe i → level(from:id:"swg-key", budget 60) → accept(..., moves 1...60)
                            → ideas taught? → key/fingerprint unseen? or throw .recipe(index:reason:)
                     candidate (random from the filler: derive(seed, index: global) → derive(·, index: attempt)): {
                       recipe = generate(shape, &random) ?? reject "noCandidate"        (research D2, D3)
                         draft: walls, beds, target, seeds; twin rule over every setting's readout heights;
                         sockets = target heights ± drawn half-widths; aimed thorns
                         start: CurriculumDraw.start(target indices, sizes, halfWidths, shape.moves, 64, ...)
                       level  = level(from: recipe, "swg-key", 60) ?? reject "invalidLevel"
                       CurriculumRepair.repaired(recipe, maxRounds 16, probe: solve → settled | ambiguous,
                         repair: narrow the socket of the lowest seed whose competitor height differs)  (D4)
                       accept(level, target, shape.moves, slack) → rejection | witness
                       ideas ⊄ introduced by band b → reject "untaught"
                       fingerprint or geometry key in seen → reject "duplicate"
                     })
                   → authored values, then generated sorted by (moves, fingerprint); ids swg-001 …;
                     rebuilt with final id and budget = moves + slack; world, tier, variety per entry
       entries → StandingWaveGardenCurriculum (digest via CurriculumText.catalogDigest)
  catalog.encoded() ⇄ CurriculumDocument<StoredEntry> ⇄ Resources/StandingWaveGardenCurriculum.json
                    ⇄ load() = CurriculumDocument.decodeCatalog(data, schema 1, as: GardenCurriculumError.self, ...)
accept: isBoard(target) and judge(target) == .solved? (targetFails) → StandingWaveGardenSolver.solve(level, budget
        4,000,000) (a thrown GardenSolverError is invalidLevel) → CurriculumAcceptance.accept(witness, kind, summary,
        moves, slack, largestBudget 60, replays: StandingWaveGardenReplay.verify on the level rebuilt with budget
        moves + slack)
        verdict order: trivial → unsolvable → undecided → uncertified → ambiguous → targetFails → outOfBand
                       → overBudget → noContrast → unverified
```

### Call and data flow

1. The test target (never the app) calls `compile` or `compileBand`; the shared filler hands each attempt a
   `SeededRandom` seeded from the manifest seed, the global level index and the attempt index (research D5).
2. `generate` draws only from that source, in the fixed order of research D2, enumerates the draft's settings through
   `StandingWaveGardenField.setting(_:values:)` and `readout(_:_:).heights` for the twin rule and the thorn aim, and
   calls `CurriculumDraw.start` with closures over `dialSteps` (distance) and `judge` (solves).
3. `CurriculumRepair.repaired` alternates the probe (solve) and the repair; the lifted loop picks the competitor
   vector with `CurriculumDraw.competitor`, which `StandingWaveGardenField.setting(_:values:)` turns into a setting
   inside the repair closure.
4. `accept` builds the `CurriculumSolveSummary` through the lifted `CurriculumAcceptance.accept` (clarify Q2) and
   returns the witness or the first rejection.
5. The filler sorts and deduplicates; `finalEntries` rebuilds the levels with ids and budgets, adds world, tier and
   variety; `joinBands` refuses a key repeated across bands; `encoded()` writes the resource when
   `VC_WRITE_CURRICULUM` is set in the test.
6. The app (a later feature) calls `StandingWaveGardenCurriculum.load()`: resource bytes, schema, every level's
   validating decode, digest; any refusal is `GardenCurriculumError` with reason code `r3-g10.curriculum`.

### Package dependency graph

```text
VisualCoreMath ◄── VisualCoreSimulation (+ CurriculumRepair, CurriculumStore, extensions; no new dependency)
      ▲                     ▲
      └──── StandingWaveGardenCore (+ compiler, curriculum, authored recipes, resource) ◄── its CoreTests
                            ▲
PolarWaveglassCore (compiler and curriculum call the six steps; dependencies unchanged)
```

`Package.swift` gains `resources: [.copy("Resources/StandingWaveGardenCurriculum.json")]` for
`StandingWaveGardenCore` (`Packages/ExperiencesRound03/Package.swift:251-254` declares the target without resources
today). No product, target or test target is added.

### XcodeGen

No change. `project.yml` links `PolarWaveglassCore`, `PolarWaveglassScene` and `PolarWaveglassExperience` (lines
380-384) and does not link `StandingWaveGardenCore`; Standing Wave Garden is linked at its integration gate
X-R03-G10. Because the app links `PolarWaveglassCore`, the Polar Waveglass adoption reaches the app binary; its proof
is the unchanged stored curriculum, digest pin and package-manifest curriculum digest
(`docs/apps/polar-waveglass/package-manifest.json`, rewritten with `--write` for the changed compiler hash only).

### Context lifecycle and CPU/renderer isolation

None: no GL context, no `EAGLContext`, no Metal, no threads. The compiler reads only the field rules, the solver and
the replay; the scene compiler (R03-G10-04) and lighting (R03-G10-05) later portray its levels from the stored
resource. No Swift/GLSL boundary in this feature.

## Project Structure

### Documentation (this feature)

```text
specs/r03-g10-03-procedural-level-compiler-and-autho/
├── spec.md, plan.md, research.md, data-model.md, quickstart.md
├── contracts/curriculum.md          # the Standing Wave Garden compiler and curriculum
├── contracts/curriculum-lifts.md    # the six shared steps and Polar Waveglass's adoption
├── checklists/
└── tasks.md                         # /speckit-tasks
```

### Source Code (repository root) and file ownership

| File | Change | Owner |
|---|---|---|
| `Packages/VisualCore/Sources/VisualCoreSimulation/CurriculumRepair.swift` | new (repair loop, probe) | agent A |
| `Packages/VisualCore/Sources/VisualCoreSimulation/CurriculumStore.swift` | new (store failure, `decodeCatalog`) | agent A |
| `Packages/VisualCore/Sources/VisualCoreSimulation/CurriculumDraw.swift` | modify (+ `indices`) | agent A |
| `Packages/VisualCore/Sources/VisualCoreSimulation/CurriculumAcceptance.swift` | modify (+ `accept`) | agent A |
| `Packages/VisualCore/Sources/VisualCoreSimulation/CanonicalJSON.swift` | modify (+ `leastFingerprint`) | agent A |
| `Packages/VisualCore/Sources/VisualCoreSimulation/CurriculumBandAssembly.swift` | modify (+ `joinBands`) | agent A |
| `Packages/VisualCore/Tests/VisualCoreSimulationTests/CurriculumLiftTests.swift` | new | agent A |
| `Packages/ExperiencesRound03/PolarWaveglass/Core/PolarWaveglassCompiler.swift` | modify (call five steps) | agent B |
| `Packages/ExperiencesRound03/PolarWaveglass/Core/PolarWaveglassCurriculum.swift` | modify (`decodeCatalog`) | agent B |
| `Packages/ExperiencesRound03/StandingWaveGarden/Core/StandingWaveGardenCompiler.swift` | new | agent C |
| `Packages/ExperiencesRound03/StandingWaveGarden/CoreTests/StandingWaveGardenCompilerTests.swift` | new | agent C |
| `Packages/ExperiencesRound03/StandingWaveGarden/Core/StandingWaveGardenCurriculum.swift` | new | agent D |
| `Packages/ExperiencesRound03/StandingWaveGarden/CoreTests/StandingWaveGardenCurriculumTests.swift` | new | agent D |
| `Packages/ExperiencesRound03/StandingWaveGarden/Core/StandingWaveGardenCurriculum+Authored.swift` | new | agent E |
| `Packages/ExperiencesRound03/StandingWaveGarden/CoreTests/StandingWaveGardenProbeTests.swift` | new | lead |
| `Packages/ExperiencesRound03/StandingWaveGarden/Core/Resources/StandingWaveGardenCurriculum.json` | new, generated | lead |
| `Packages/ExperiencesRound03/Package.swift` | modify (resources entry) | lead |
| `docs/api/visualcore-public-api.txt`, `Packages/VisualCore/README.md` | modify | lead |
| `docs/apps/polar-waveglass/package-manifest.json` | rewrite (`--write`, compiler and curriculum hash only) | lead |
| `README.md`, `docs/automatedtesting.md` | modify | lead |
| `.github/workflows/ci.yml` | none expected (StandingWaveGarden and PolarWaveglass already in group c, line 312) | lead |

Interfaces: [contracts/curriculum.md](contracts/curriculum.md), [contracts/curriculum-lifts.md](
contracts/curriculum-lifts.md). Data: [data-model.md](data-model.md).

## Fail-closed paths and numeric stability

- **Integers only.** Heights are A · S[q mod 48] with q rounded half away from zero over the pinned table
  (R03-G10-01); sockets, thorns, widths, offsets and keys are integers; the only `Double` values are the variety
  record from the shared planner (stored as JSON numbers, as in every earlier curriculum).
- **Recipes.** Every drawn value lies inside the R03-G10-01 ranges; the level initializer validates it, and a refused
  recipe is `invalidLevel` (generated) or `.recipe(index:reason:)` with the level's reason code, for example
  `r3-g10.window` (authored). Every bed is at least 4 cells at the target, and an adjustable wall's contiguous list
  keeps the 2-cell separation from its neighbours (else redraw).
- **Heights and sockets.** Heights lie in −64 … 64; sockets are clamped to that range; a socket stays around the
  target's height, so the target satisfies every socket by construction.
- **Thorns.** An aimed thorn's band lies strictly beyond the target's height (above it for a positive height, below
  for a negative one) and never contains 0, so the target's rise never meets it; the target is then judged
  (`targetFails` otherwise) and must equal the witness target (`targetMatches`).
- **Uniqueness.** Accepted only with a certificate and a solution count of 1; the tests re-check every certificate
  with `StandingWaveGardenReplay.verifyCertificate`. The twin rule refuses identical-outcome twins at draw time; the
  repair rejects any remaining case it cannot separate as `ambiguous`.
- **Search bounds.** Solver budget 4,000,000 per solve; at most 16 repair rounds per candidate; at most 64 start
  draws; enumeration of at most 3,072 settings per draft; attempts per level bounded by the shape (2,000 in the
  standard manifest, at most 10,000); certificates at most 65,536 entries (`uncertified` beyond).
- **Shared steps.** `indices` returns nil for mismatched counts or a missing value; `repaired` returns "ambiguous" at
  the round limit, for no competitor or a refused repair; `accept` never calls `replays` unless every earlier check
  passed; `leastFingerprint` returns nil for no images; `joinBands` throws the later entry of a repeated key;
  `decodeCatalog` maps an unreadable document to `resource`, another schema to `schema(n)` and a wrong digest to
  `digest`.
- **Catalog.** Fewer than 100 accepted levels throws `.exhausted(band:level:rejections:)`; `load` refuses another
  schema, a wrong digest or any malformed field or level, all with reason code `r3-g10.curriculum`.
- **Adoption.** Polar Waveglass's resource is recompiled in its existing byte-equality and pinned-digest tests; any
  change of behaviour fails them.

## Memory budget

Bounded by the solver: one certificate of at most 65,536 entries lives during one acceptance (the band table bounds
the space at 3,072 settings, so in practice far fewer). Per draft, at most 3,072 height vectors of at most 8 seeds
(under 200 KB) for the twin rule and the thorn aim; at most 2 key images per level. The resource is estimated at
under 300 KB (100 entries of at most about 2.5 KB: 4 walls with lists of 8, 5 beds, 8 seeds, 4 thorns, 12 moves,
the contrast and the variety); one decoded catalog in memory. Certificates are not stored (the tests recompute them).

## Tests and commands

All evidence: `python3 scripts/migration_ledger.py run-check --gate R03-G10-03 --name <check> -- <command>` with
relative paths only. Builds and app tests run in the foreground, each under 540 s.

| Check | Command |
|---|---|
| `baseline` | `git diff --exit-code --stat 0c0366c07 -- Packages/VisualCore/Sources docs/api Packages/ExperiencesRound03/StandingWaveGarden/Core Packages/ExperiencesRound03/PolarWaveglass/Core` |
| `host-lifts` | `swift test --package-path Packages/VisualCore --filter CurriculumLiftTests` |
| `polar-unchanged` | `swift test --package-path Packages/ExperiencesRound03 --filter PolarWaveglassCoreTests` (after the adoption; byte equality and pin unchanged) |
| `manifest-polar` | `python3 scripts/check_package_manifest.py --experience r03-g09.polar-waveglass` (after `--write`) |
| `probe` | `swift test --package-path Packages/ExperiencesRound03 --filter StandingWaveGardenProbeTests` |
| `host-core`, `host-core-r2` | `swift test --package-path Packages/ExperiencesRound03 --filter StandingWaveGardenCoreTests` |
| `api` | `python3 scripts/check_public_api.py` |
| `documented-api-sim` | `python3 scripts/check_documented_api.py --sources Packages/VisualCore/Sources/VisualCoreSimulation` |
| `documented-api-core` | `python3 scripts/check_documented_api.py --sources Packages/ExperiencesRound03/StandingWaveGarden/Core` |
| `core-27`, `core-26` | `python3 scripts/xcodebuild_package.py --package Packages/ExperiencesRound03 --scheme ExperiencesRound03-Package --destination sim-27.2` (then `sim-26.5`) `--action test --only-testing StandingWaveGardenCoreTests --result-name r03g1003-core-27` (`-26`) |
| `polar-27` | the same with `--only-testing PolarWaveglassCoreTests --result-name r03g1003-polar-27` |
| `sim-27`, `sim-26` | `python3 scripts/xcodebuild_package.py --package Packages/VisualCore --scheme VisualCore-Package --destination sim-27.2` (then `sim-26.5`) `--action test --only-testing VisualCoreSimulationTests --result-name r03g1003-sim-27` (`-26`) |
| `ci-mirror-c` | `swift test --package-path Packages/ExperiencesRound03 --filter` with group c's filter from `ci.yml` line 312 |
| `baseline-host` | `swift test --package-path Packages/VisualCore` |
| `reference-1` | `python3 scripts/release_check.py --only reference-engine-xcframework reference-build-projectm-ios-sim reference-clean` |
| `reference-2` | `python3 scripts/release_check.py --only reference-test-anglerendering-ios27 reference-test-anglerendering-ios26 projectm-reference-ios27 projectm-reference-ios26` |
| `script-tests` | `python3 scripts/test_scripts.py` in its three parts (alone; no run-check or tick meanwhile) |
| `docs` | `python3 scripts/validate_docs.py` |
| `catalog` | `python3 scripts/build_catalog.py --check` (last, before seal and record) |

- **Fixtures:** recipes in code; the standard seed; a test-only small manifest for refusals and exhaustion; the three
  spec counterexamples as fixed levels with their numbers from the spec. No placeholder levels. Pins follow the
  "RECORD" rule (pin after the writing run and two agreeing host runs).
- **References:** the solver and an independent certificate re-check on all 100 levels; an in-test brute force over
  `StandingWaveGardenField.setting(_:values:)` with `physicalJudge` and `PuzzleValidator.certify` on every level (at
  most 3,072 settings each); resource byte equality with a fresh compile, one band per test case.
- **Resource bootstrap:** until the first compile the resource holds `{}` in the working tree only (as R03-G09-03);
  the `Package.swift` entry is committed together with the generated file.
- **Simulator matrix:** `sim-27.2` and `sim-26.5` by runtime name, package tests only; the resource is loaded from
  `Bundle.module` and its digest equals the pin on both.
- **Device automation prepared but disabled:** none for this feature (pure logic; no device row, no `[device]`
  task). The later device campaign after ImplementationLock-100 needs nothing from it.
- **Type-check:** the new test files are scanned with `-warn-long-expression-type-checking` before pushing (loops,
  not nested literals).

## Rollback

Revert the commits. The Standing Wave Garden change is additive; the shared lifts are new functions; the Polar
Waveglass adoption is proven by its unchanged resource, digest pin and package-manifest curriculum digest, and
reverts on its own.

## Parallel work and ownership

- **The lead:** `Package.swift`, the probe test, the generated resource, tuning of the standard manifest's attempt
  limits after the first compile, the API baseline, the package manifest of Polar Waveglass, the READMEs and
  documents, every run, pin, tick and commit.
- **Agent A:** the six lifts and `CurriculumLiftTests.swift` (contract curriculum-lifts.md). It hands over new files
  and, for the four modified shared files, a separate file with the added declarations that the lead installs.
- **Agent B:** the Polar Waveglass adoption in its compiler and curriculum (after agent A's draft is installed and
  green); one writer for both files.
- **Agent C:** `StandingWaveGardenCompiler.swift` and `StandingWaveGardenCompilerTests.swift` (generation, twin rule,
  aimed thorns, repair, acceptance, geometry key, ideas, compile, the three counterexamples).
- **Agent D:** `StandingWaveGardenCurriculum.swift` (ideas, recipe, band shape, manifest with the standard shapes,
  entry, error, catalog, digest, encoding, decode, load) and `StandingWaveGardenCurriculumTests.swift`.
- **Agent E:** `StandingWaveGardenCurriculum+Authored.swift`: the 10 authored recipes (`standardAuthored`), each
  checked on the lead's Python model of the field (`.autonomy/private/lead-scripts/g1003/model.py`, which reproduces
  71 committed facts of R03-G10-01/02) for one solving setting, a contrast and moves 1 … 60; the Swift tests are the
  evidence.

One writer per file; agents draft in scratchpad copies against the contracts, never build, test, commit or push; the
lead retests every draft before a task is ticked. Model files: `PolarWaveglassCompiler.swift`,
`PolarWaveglassCurriculum.swift`, `PolarWaveglassCurriculum+Authored.swift` and their tests (R03-G09-03).

## Pre-mortem (wave mathematics as it bears on a compiler)

| Risk | What catches it |
|---|---|
| Two settings give every seed the same height (a wall a seed never feels, or modes 1 and 5 at the same phase; counterexample 1), so no socket or thorn separates them | The twin rule enumerates every setting's heights and redraws (research D2); a remaining twin finds no differing seed and is rejected as `ambiguous` |
| Twins from a wall and a mode changing together (7 … 9 of 300 drafts per band) escape a per-dial check | The rule compares whole height vectors over all settings, not one dial at a time |
| A neighbouring wall or mode stays inside a generous socket (counterexample 2) | The repair narrows the lowest differing seed's socket; the test replays the rounds of the spec (1 at w 4 … 7 at w 16) |
| Rounding half away from zero makes the mirror inexact in beds of length 16, 32, 48, 64 and 80 (counterexample 3) | The geometry key counts the mirror only after checking every setting's heights pointwise (research D6) |
| Thorns drawn a fixed gap beyond the target are decoration (13 of 137 effective in band 2 on the model) | Thorns are aimed at a height a seed reaches (research D3); the probe reports effective thorns per band |
| A thorn band containing 0 is always brushed, so the target would fail | Aimed bands lie strictly beyond the target's height and never contain 0; `targetFails` catches any fault |
| A seed on a wall rests at height 0 whatever the modes, so a "mode" idea may be fake | The twin rule refuses a draft whose mode dial changes no height; `restingSeed` is an idea of band 3 |
| Membranes too similar to tell apart at a glance (a later rendering concern) | Out of scope here: uniqueness is exact on integers; R03-G10-04/05 own the visual separation |
| A generated level uses an idea before its band teaches it (band 1 thorn) | The band shape lists its allowed ideas and the early-band guards redraw; `untaught` rejects any fault |
| The lifts change Polar Waveglass's behaviour | Its byte-equality and pinned-digest tests (`polar-unchanged`), its probe test and its package manifest |
| Band 5 exceeds the 30 s test class limit | One band per test case; the space is at most 3,072 settings; the probe measures before the full compile |

## Complexity Tracking

No constitution violation; nothing to justify.
