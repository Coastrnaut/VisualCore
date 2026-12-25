# Implementation Plan: R03-G11-03 — Sinewave Sculptor: procedural level compiler and authored curriculum

**Branch**: `r03-g11-03-procedural-level-compiler-and-autho` (spec directory only; work on `main`) |
**Date**: 2026-12-25 | **Spec**: [spec.md](spec.md)

**Input**: the feature specification (specify and clarify sessions of 2026-12-25) and the committed sources at
21447c4ac.

## Summary

This feature adds:

- **Two lifted curriculum steps (VisualCoreSimulation, shared).** `CurriculumIdeas.isTaught(_:band:introduction:)`
  (the idea gate copied in six round-three compilers) and `CurriculumIdeas.firstTwin(_:target:key:)` (the
  identical-outcome twin search of Standing Wave Garden), in one new file (spec clarify Q1; research D1). Standing
  Wave Garden adopts both with its stored curriculum, digest and every test unchanged.
- **`SinewaveSculptorCompiler` (SinewaveSculptorCore).** It turns a recipe (harmonics with frequencies, start
  amplitudes and phases and allowed lists, windows, voids, hidden target) into an exact level, generates recipes from
  a hidden target within a band shape under the twin rule (research D2), aims voids at settings the windows admit
  (D3), repairs extra solving settings with a point void on the first competitor's loop off the target's loop (D4),
  keys levels over the 192 exact images (D6), and accepts a level only through the shared
  `CurriculumAcceptance.accept` after the R03-G11-02 solver proves one solving setting with a certificate (clarify
  Q2).
- **`SinewaveSculptorCurriculum` (SinewaveSculptorCore).** The manifest (id "sinewave-sculptor", seed
  0x0000621364d4137a, 5 band shapes, 10 authored recipes), the catalog of 100 entries with its digest, world, tier and
  variety, and the stored JSON resource `SinewaveSculptorCurriculum.json` that the app loads and verifies (clarify Q4).

The design mirrors R03-G10-03 (Standing Wave Garden), which passed on 2026-12-24. No change to the R03-G11-01/02
files.

## Technical Context

- **Language/Version:** Swift 6 (strict concurrency; pure value types, `Sendable`; typed throws).
- **Primary Dependencies:** R03-G11-01/02 Core (`SinewaveSculptorLevel` with `Harmonic`, `Box`, `startSetting`,
  `settingCount`, `reach`, `fingerprint`, `canonicalData`, its Codable form and validating initializer
  `init(version:id:harmonics:windows:voids:budget:certifiedImpossible:)`; `LoopSetting` (`amplitudes`, `phases`,
  `line`); `SinewaveSculptorLoop` `samples`, `judge`, `physicalJudge`, `variables`, `domain`, `setting(_:values:)`,
  `dialSteps`; `LoopDial`, `LoopPoint`, `LoopJudgement.canonicalText`; `SinewaveSculptorSolver.solve(_:start:budget:)`
  with `defaultBudget` 4,000,000; `SculptorWitness`, `SculptorContrast`, `SculptorSolverResult`;
  `SinewaveSculptorReplay` `verify`/`verifyCertificate`; `SinewaveSculptorPuzzle`); VisualCoreSimulation
  (`SeededRandom`, `SeedDerivation`, `CurriculumAcceptance`, `CurriculumSolveSummary`, `CurriculumBandAssembly` with
  `joinBands`, `CurriculumBandFiller`, `CurriculumRejection`, `CurriculumManifestCheck`, `CurriculumText`,
  `CurriculumDocument` with `decodeCatalog`, `CurriculumRepair` with `CurriculumProbe`, `CurriculumDraw`,
  `CanonicalJSON` with `leastFingerprint`, `PuzzleValidator`, `LevelVarietyPlanner`, `ProductRefutation`);
  VisualCoreMath (`GridBox2`, `CyclicOrder`, `StableHash`). No new package dependency.
- **Storage:** one bundled resource, `SinewaveSculptor/Core/Resources/SinewaveSculptorCurriculum.json` (schema 1).
- **Testing:** Swift Testing on the host and on the iOS 27.2 and 26.5 simulators (package tests only).
- **Target Platform:** iOS 26+, macOS 15 host.
- **Project Type:** a pure-logic module inside the shared experience package of the one app (ADR-0009).
- **Performance Goals:** measured, not asserted on CI. The band table bounds every level at 4,096 settings; the
  specify-time model measured at most 1,762 solver nodes and 4 repair rounds per accepted level. The Swift figures
  come from the probe test (research §Tuning). Each test class stays under 30 s by compiling one band per test case;
  loading the resource well under 1 s.
- **Constraints:** deterministic; no clock, no system random source, no file input to the compiler; integers only in
  the rules; no change to existing behaviour (Standing Wave Garden's resource and digest byte-identical).
- **Scale/Scope:** 1 new shared source file and 1 new shared test file; 3 new game source files (compiler,
  curriculum, authored recipes), 1 resource, 3 new game test files (one the probe); Standing Wave Garden's compiler
  calling the two steps; a `Package.swift` resources entry; API baseline lines for the two steps only.

## Constitution Check

*GATE: passed before Phase 0 research; re-checked after Phase 1 design (unchanged).*

| Principle | Check | Result |
|---|---|---|
| I Proven renderer only | No rendering and no GL; R03-G11-04/05 render these levels on the existing ANGLE path. | PASS |
| II App-neutral public API | The two steps are game-free (generic values and closures), with `///` docs, in the baseline. | PASS |
| II-a Preserve the reference | No ProjectM type; the seven-step reference regression runs in two chunks. | PASS |
| III GPU lifecycle | Not applicable: pure CPU logic, no context, no thread ownership. | PASS |
| IV Host-testable, test-first | Every new function has host tests written before it; the counterexamples are fixed fixtures. | PASS |
| V Implementation before devices | No device items, no device automation; nothing waits for ImplementationLock-100. | PASS |
| VI Evidence over assertion | Witness replay, certificate re-check, brute force and `certify` on every level, digest on 3 platforms, resource byte equality, Standing Wave Garden's resource unchanged; model figures labelled as model. | PASS |
| VII Native, accessible UI | No UI in this feature (teaching notes are data for later features). | PASS |
| VIII Public Apple APIs | `Bundle.module`, `JSONEncoder`, `JSONDecoder` only; nothing collected or sent. | PASS |
| IX Bounded untrusted input | The resource is decoded with every level re-validated by the level initializer, the schema and the digest; refusals `r3-g11.curriculum`. | PASS |
| X Licensing and provenance | Levels are generated by code from a fixed seed or written by the lead's agents; no external content. | PASS |
| XI One app, stable identity | Extends `SinewaveSculptorCore`; no target, bundle id, scheme or store listing; experience id unchanged. | PASS |
| XII One purchase, no advertising | Unaffected; premium via the shared purchase controller. | PASS |
| XIII Code-driven visuals | Level data only; the variety record feeds code-only visuals later. | PASS |

CLAUDE.md rule 13 (reuse): two steps are lifted, not copied; every other step uses the committed shared assembly,
filler, repair, manifest check, draw, key, text, document and acceptance. Post-design re-check: unchanged (pass).

## ADR statement

No new ADR. The feature adds game-free helpers to an existing shared module, the same kind of lift as the six steps
of R03-G10-03, and stays within ADR-0009 (one app, experiences in shared packages) and ADR-0010 (constitution 2.0.0).
Nothing changes a target, a dependency direction, the renderer, the purchase model or the device policy.

## Architecture

```text
SculptorCurriculumManifest.standard (id "sinewave-sculptor", seed 0x0000621364d4137a, 5 SculptorBandShape,
                                     10 SculptorRecipe)
  └─ SinewaveSculptorCompiler.compile(manifest)
       CurriculumBandAssembly.joinBands(bandCount 5, band: compileDetailed, key: geometryKey, position)
       per band b: CurriculumBandAssembly.assemble(band, shapeCount 5, perBand 20, authored 2, attempts, seed,
                     check: authored recipe i → level(from:id:"ss-key", budget 60) → accept(..., moves 1...60)
                            → ideas taught? → key/fingerprint unseen? or throw .recipe(index:reason:)
                     candidate (random from the filler: derive(seed, index: global) → derive(·, index: attempt)): {
                       recipe = generate(shape, &random) ?? reject "noCandidate" | "draft"   (research D2, D3)
                         draft: harmonic count, frequencies, target amplitudes and phases, dials, allowed lists;
                         reach ≤ 16 and space ≤ 4,096 else "draft"; twin rule: CurriculumIdeas.firstTwin over every
                         setting with key = least rotation of the 24 samples → "twin"; windows around target
                         samples ± drawn half-widths; aimed voids
                         start: CurriculumDraw.start(target indices, sizes, halfWidths, drawn move count, 64, ...)
                       level  = level(from: recipe, "ss-key", 60) ?? reject "invalidLevel"
                       CurriculumRepair.repaired(recipe, maxRounds 16, probe: solve → settled | ambiguous,
                         repair: point void at the competitor's first sample off every target edge)   (D4)
                       accept(level, target, shape.moves, slack) → rejection | witness
                       CurriculumIdeas.isTaught(ideas, band b, introduction) false → reject "untaught"
                       fingerprint or geometry key in seen → reject "duplicate"
                     })
                   → authored values, then generated sorted by (moves, fingerprint); ids ss-001 …;
                     rebuilt with final id and budget = moves + slack; world, tier, variety per entry
       entries → SinewaveSculptorCurriculum (digest via CurriculumText.catalogDigest)
  catalog.encoded() ⇄ CurriculumDocument<StoredEntry> ⇄ Resources/SinewaveSculptorCurriculum.json
                    ⇄ load() = CurriculumDocument.decodeCatalog(data, schema 1, as: SculptorCurriculumError.self, ...)
accept: judge(target) == .solved? (targetFails) → SinewaveSculptorSolver.solve(level, start, budget 4,000,000)
        (a thrown SculptorSolverError is invalidLevel) → CurriculumAcceptance.accept(witness, kind, summary, moves,
        slack, largestBudget 60, replays: SinewaveSculptorReplay.verify on the level rebuilt with budget moves + slack)
        verdict order: trivial → unsolvable → undecided → uncertified → ambiguous → targetFails → outOfBand
                       → overBudget → noContrast → unverified
```

### Call and data flow

1. The test target (never the app) calls `compile` or `compileBand`; the shared filler hands each attempt a
   `SeededRandom` seeded from the manifest seed, the global level index and the attempt index (research D5).
2. `generate` draws only from that source, in the fixed order of research D2, enumerates the draft's settings through
   `SinewaveSculptorLoop.setting(_:values:)` and `samples` for the twin rule and the void aim, and calls
   `CurriculumDraw.start` with closures over `dialSteps` (distance) and `judge` (solves).
3. `CurriculumRepair.repaired` alternates the probe (solve) and the repair; the shared loop picks the competitor
   vector with `CurriculumDraw.competitor`, which `SinewaveSculptorLoop.setting(_:values:)` turns into a setting
   inside the repair closure.
4. `accept` builds the `CurriculumSolveSummary` through `CurriculumAcceptance.accept` (clarify Q2) and returns the
   witness or the first rejection.
5. The filler sorts and deduplicates; `finalEntries` rebuilds the levels with ids and budgets, adds world, tier and
   variety; `joinBands` refuses a key repeated across bands; `encoded()` writes the resource when
   `VC_WRITE_CURRICULUM` is set in the test.
6. The app (a later feature) calls `SinewaveSculptorCurriculum.load()`: resource bytes, schema, every level's
   validating decode, every witness, digest; any refusal is `SculptorCurriculumError` with reason code
   `r3-g11.curriculum`.

### Package dependency graph

```text
VisualCoreMath ◄── VisualCoreSimulation (+ CurriculumIdeas; no new dependency)
      ▲                     ▲
      └──── SinewaveSculptorCore (+ compiler, curriculum, authored recipes, resource) ◄── its CoreTests
                            ▲
StandingWaveGardenCore (compiler calls the two steps; dependencies unchanged)
```

`Package.swift` gains `resources: [.copy("Resources/SinewaveSculptorCurriculum.json")]` for `SinewaveSculptorCore`
(`Packages/ExperiencesRound03/Package.swift:244-247` declares the target without resources today). No product, target
or test target is added.

### XcodeGen

No change. `project.yml` links neither `SinewaveSculptorCore` nor `StandingWaveGardenCore` (checked 2026-12-25); both
are linked at their integration gates (X-R03-G11, X-R03-G10). The garden adoption is proven by its unchanged stored
curriculum and digest pin; `docs/apps/standing-wave-garden/` holds no package manifest yet (it is written at
X-R03-G10), so no manifest changes.

### Context lifecycle and CPU/renderer isolation

None: no GL context, no Metal, no threads. The compiler reads only the loop rules, the solver and the replay; the
scene compiler (R03-G11-04) and lighting (R03-G11-05) later portray its levels from the stored resource. No
Swift/GLSL boundary in this feature.

## Project Structure

### Documentation (this feature)

```text
specs/r03-g11-03-procedural-level-compiler-and-autho/
├── spec.md, plan.md, research.md, data-model.md, quickstart.md
├── contracts/curriculum.md          # the Sinewave Sculptor compiler and curriculum
├── contracts/curriculum-ideas.md    # the two shared steps and Standing Wave Garden's adoption
├── checklists/
└── tasks.md                         # /speckit-tasks
```

### Source Code (repository root) and file ownership

| File | Change | Owner |
|---|---|---|
| `Packages/VisualCore/Sources/VisualCoreSimulation/CurriculumIdeas.swift` | new (`isTaught`, `firstTwin`) | agent A |
| `Packages/VisualCore/Tests/VisualCoreSimulationTests/CurriculumIdeasTests.swift` | new | agent A |
| `Packages/ExperiencesRound03/StandingWaveGarden/Core/StandingWaveGardenCompiler.swift` | modify (call the two steps) | agent B |
| `Packages/ExperiencesRound03/SinewaveSculptor/Core/SinewaveSculptorCompiler.swift` | new | agent C |
| `Packages/ExperiencesRound03/SinewaveSculptor/CoreTests/SinewaveSculptorCompilerTests.swift` | new | agent C |
| `Packages/ExperiencesRound03/SinewaveSculptor/Core/SinewaveSculptorCurriculum.swift` | new | agent D |
| `Packages/ExperiencesRound03/SinewaveSculptor/CoreTests/SinewaveSculptorCurriculumTests.swift` | new | agent D |
| `Packages/ExperiencesRound03/SinewaveSculptor/Core/SinewaveSculptorCurriculum+Authored.swift` | new | agent E |
| `Packages/ExperiencesRound03/SinewaveSculptor/CoreTests/SinewaveSculptorProbeTests.swift` | new | lead |
| `Packages/ExperiencesRound03/SinewaveSculptor/Core/Resources/SinewaveSculptorCurriculum.json` | new, generated | lead |
| `Packages/ExperiencesRound03/Package.swift` | modify (resources entry) | lead |
| `docs/api/visualcore-public-api.txt`, `Packages/VisualCore/README.md` | modify | lead |
| `README.md`, `docs/automatedtesting.md` | modify | lead |
| `.github/workflows/ci.yml` | none expected (SinewaveSculptor and StandingWaveGarden already in group c, line 312) | lead |

Interfaces: [contracts/curriculum.md](contracts/curriculum.md), [contracts/curriculum-ideas.md](
contracts/curriculum-ideas.md). Data: [data-model.md](data-model.md).

## Fail-closed paths and numeric stability

- **Integers only.** Samples are Σ a · C[(f · j + p) mod 24] over the pinned 24-entry table (R03-G11-01); windows,
  voids, half-widths, offsets and keys are integers; the only `Double` values are the variety record from the shared
  planner (stored as JSON numbers, as in every earlier curriculum).
- **Recipes.** Every drawn value lies inside the R03-G11-01 ranges; the level initializer validates it, and a refused
  recipe is `invalidLevel` (generated) or `.recipe(index:reason:)` with the level's reason code, for example
  `r3-g11.reach` (authored). Harmonic 0 has frequency 1; the other frequencies are distinct and nonzero.
- **Windows and voids.** Windows are boxes around target samples clamped to −512 … 512, so the target meets every
  window in order by construction; an aimed or repair void meets no target edge (`GridBox2.meetsSegment` checked on
  all 24 closed edges), so the target is never refuted; the target is then judged (`targetFails` otherwise) and must
  equal the witness target (`targetMatches`).
- **Uniqueness.** Accepted only with a certificate and a solution count of 1; the tests re-check every certificate
  with `SinewaveSculptorReplay.verifyCertificate`. The twin rule refuses renumbering and silent-phase twins at draw
  time; the repair rejects any remaining case it cannot separate as `ambiguous`.
- **Search bounds.** Solver budget 4,000,000 per solve; at most 16 repair rounds and 8 voids per candidate; at most 64
  start draws; enumeration of at most 4,096 settings per draft; attempts per level bounded by the shape (2,000 in the
  standard manifest, at most 10,000); certificates at most 65,536 entries (`uncertified` beyond).
- **Shared steps.** `isTaught` returns true for the empty set and false at the first late idea; `firstTwin` returns
  nil when no other setting shares the target's key and never returns the target.
- **Catalog.** Fewer than 100 accepted levels throws `.exhausted(band:level:rejections:)`; `load` refuses another
  schema, a wrong digest or any malformed field, level or witness, all with reason code `r3-g11.curriculum`.
- **Adoption.** Standing Wave Garden's resource is recompiled in its existing byte-equality and pinned-digest tests;
  any change of behaviour fails them.

## Memory budget

Bounded by the solver: one certificate of at most 65,536 entries lives during one acceptance (the band table bounds
the space at 4,096 settings, so in practice far fewer). Per draft, at most 4,096 sample lists of 24 points (under
2 MB transient) for the twin rule and the void aim; at most 192 key images per level, each O(harmonics + boxes). The
resource is estimated at under 400 KB (100 entries of at most about 3.5 KB: 5 harmonics with lists of 8, 8 windows,
8 voids, 12 moves, the contrast and the variety); one decoded catalog in memory. Certificates are not stored (the
tests recompute them).

## Tests and commands

All evidence: `python3 scripts/migration_ledger.py run-check --gate R03-G11-03 --name <check> -- <command>` with
relative paths only. Builds and app tests run in the foreground, each under 540 s.

| Check | Command |
|---|---|
| `baseline` | `git diff --exit-code --stat 21447c4ac -- Packages/VisualCore/Sources docs/api Packages/ExperiencesRound03/SinewaveSculptor/Core Packages/ExperiencesRound03/StandingWaveGarden/Core` |
| `host-ideas` | `swift test --package-path Packages/VisualCore --filter CurriculumIdeasTests` |
| `garden-unchanged` | `swift test --package-path Packages/ExperiencesRound03 --filter StandingWaveGardenCoreTests` (after the adoption; byte equality and pin unchanged) |
| `manifests` | `python3 scripts/check_package_manifest.py --experience <id>` for each of the 9 experiences with a manifest (none names a changed file) |
| `probe` | `swift test --package-path Packages/ExperiencesRound03 --filter SinewaveSculptorProbeTests` |
| `host-core`, `host-core-r2` | `swift test --package-path Packages/ExperiencesRound03 --filter SinewaveSculptorCoreTests` |
| `api` | `python3 scripts/check_public_api.py` |
| `documented-api-sim` | `python3 scripts/check_documented_api.py --sources Packages/VisualCore/Sources/VisualCoreSimulation` |
| `documented-api-core` | `python3 scripts/check_documented_api.py --sources Packages/ExperiencesRound03/SinewaveSculptor/Core` |
| `core-27`, `core-26` | `python3 scripts/xcodebuild_package.py --package Packages/ExperiencesRound03 --scheme ExperiencesRound03-Package --destination sim-27.2` (then `sim-26.5`) `--action test --only-testing SinewaveSculptorCoreTests --result-name r03g1103-core-27` (`-26`) |
| `garden-27` | the same with `--only-testing StandingWaveGardenCoreTests --result-name r03g1103-garden-27` |
| `sim-27`, `sim-26` | `python3 scripts/xcodebuild_package.py --package Packages/VisualCore --scheme VisualCore-Package --destination sim-27.2` (then `sim-26.5`) `--action test --only-testing VisualCoreSimulationTests --result-name r03g1103-sim-27` (`-26`) |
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
  `SinewaveSculptorLoop.setting(_:values:)` with `physicalJudge` and `PuzzleValidator.certify` on every level (at
  most 4,096 settings each); resource byte equality with a fresh compile, one band per test case.
- **Resource bootstrap:** until the first compile the resource holds `{}` in the working tree only (as R03-G10-03);
  the `Package.swift` entry is committed together with the generated file.
- **Simulator matrix:** `sim-27.2` and `sim-26.5` by runtime name, package tests only; the resource is loaded from
  `Bundle.module` and its digest equals the pin on both.
- **Device automation prepared but disabled:** none for this feature (pure logic; no device row, no `[device]`
  task). The later device campaign after ImplementationLock-100 needs nothing from it.
- **Type-check:** the new test files are scanned with `-warn-long-expression-type-checking` before pushing (loops,
  not nested literals).

## Rollback

Revert the commits. The Sinewave Sculptor change is additive; the shared lift is a new file; the Standing Wave Garden
adoption is proven by its unchanged resource and digest pin, and reverts on its own.

## Parallel work and ownership

- **The lead:** `Package.swift`, the probe test, the generated resource, tuning of the standard manifest's attempt
  limits after the first compile, the API baseline, the READMEs and documents, every
  run, pin, tick and commit.
- **Agent A:** `CurriculumIdeas.swift` and `CurriculumIdeasTests.swift` (contract curriculum-ideas.md).
- **Agent B:** the Standing Wave Garden adoption in its compiler (after agent A's draft is installed and green).
- **Agent C:** `SinewaveSculptorCompiler.swift` and `SinewaveSculptorCompilerTests.swift` (generation, twin rule,
  aimed voids, repair, acceptance, geometry key, ideas, compile, the three counterexamples).
- **Agent D:** `SinewaveSculptorCurriculum.swift` (ideas, recipe, band shape, manifest with the standard shapes,
  entry, error, catalog, digest, encoding, decode, load) and `SinewaveSculptorCurriculumTests.swift`.
- **Agent E:** `SinewaveSculptorCurriculum+Authored.swift`: the 10 authored recipes (`standardAuthored`), each checked
  on the lead's Python model of the loop (`.autonomy/private/g1103-model/`, built on the R03-G11-02 model that
  reproduces the committed pins) for one solving setting, a contrast and moves 1 … 60; the Swift tests are the
  evidence.

One writer per file; agents draft in scratchpad copies against the contracts, never build, test, commit or push; the
lead retests every draft before a task is ticked. Model files: `StandingWaveGardenCompiler.swift`,
`StandingWaveGardenCurriculum.swift`, `StandingWaveGardenCurriculum+Authored.swift` and their tests (R03-G10-03).

## Pre-mortem (wave mathematics as it bears on a compiler)

| Risk | What catches it |
|---|---|
| Two settings give the same 24 samples renumbered (counterexample 1), so no window or void separates them | The twin rule compares the least rotation of every setting's samples over the whole space and redraws (research D2); a remaining twin is rejected as `ambiguous` |
| A silent harmonic's phase changes no sample (counterexample 2) | The twin rule catches it by the same key; a target amplitude of 0 with an adjustable phase is never drawn |
| Windows drawn tight around the target decide alone, so voids are decoration | Windows are drawn generously and voids aimed at settings the windows admit (D3); the probe reports levels with voids and voids per band |
| A void meets the target's loop between two clear samples (an R03-G11-02 counterexample) | Every void is checked against the target's 24 closed edges, not its samples; `targetFails` catches any fault |
| A quarter-turned, mirrored or renumbered copy passes as a new level (counterexample 3) | The geometry key is the least fingerprint over 192 exact images with harmonics and voids sorted (D6) |
| Band 5 drafts exceed reach 16 (70 of 261 draws on the model) | Lower second-harmonic amplitudes with four or more harmonics; the probe counts `draft` redraws |
| Move counts cluster low so medians do not rise | The start draw aims at a drawn move count (D2); the probe checks strictly rising medians before the full compile |
| Loops too similar to tell apart at a glance (a later rendering concern) | Out of scope here: uniqueness is exact on integers; R03-G11-04/05 own the visual separation |
| A generated level uses an idea before its band teaches it | The band shape lists its allowed ideas; `untaught` through `CurriculumIdeas.isTaught` rejects any fault |
| The lift changes Standing Wave Garden's behaviour | Its byte-equality and pinned-digest tests (`garden-unchanged`) and its probe test |
| Band 5 exceeds the 30 s test class limit | One band per test case; the space is at most 4,096 settings; the probe measures before the full compile |

## Complexity Tracking

No constitution violation; nothing to justify.
