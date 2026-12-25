# Implementation Plan: R03-G14-03 — Surface Sonata: procedural level compiler and authored curriculum

**Branch**: `r03-g14-03-procedural-level-compiler-and-autho` (spec directory only; work on `main`) |
**Date**: 2026-12-25 | **Spec**: [spec.md](spec.md)

**Input**: the feature specification (specify and clarify sessions of 2026-12-25) and the committed sources at
84e0ba440.

## Summary

This feature adds:

- **Two shared steps (VisualCore).** `CyclicProfile.rests(_:)` in VisualCoreMath (the rest map of a cyclic profile, spec
  clarify Q1) and `CurriculumBandFiller.fillOne(band:perBand:position:attempts:seed:seen:candidate:)` in
  VisualCoreSimulation (one generated position of the shared filler, which `fill` then calls for each position; research
  D5). The second lets a test recompile one band-5 level from the stored earlier levels, so band 5's recompilation
  splits into 18 parallel test cases. `fill`'s behaviour is unchanged; every earlier curriculum's pinned digest proves
  it.
- **`SurfaceSonataCompiler` (SurfaceSonataCore).** It turns a recipe (amplitudes, hidden target, pinned patches,
  beads, cradles, start) into an exact level; generates recipes from a hidden target within a band shape (spec
  clarification 2: distinct turnable amplitudes, constructive bead draw, cradles around the target rests); runs the
  shared `CurriculumRepair` with a fast exact *screen* as its probe (research D3: the first solving setting other than
  the target in odometer order, or none); draws the start with the shared `CurriculumDraw.start`; keys levels by the
  reflection-and-order-free geometry key (clarify Q3); and accepts a level only through the shared
  `CurriculumAcceptance.accept` after the R03-G14-02 solver proves one solving setting with a certificate.
- **`SurfaceSonataCurriculum` (SurfaceSonataCore).** The manifest (id "surface-sonata", seed 0x0000ee33507247b6,
  5 band shapes, 10 authored recipes of clarify Q5), the catalog of 100 entries with its digest, world, tier and
  variety, and the stored JSON resource `SurfaceSonataCurriculum.json` that the app loads and verifies.

The design mirrors R03-G13-03 (Spectrum Garden). No change to the R03-G14-01/02 files.

## Technical Context

- **Language/Version:** Swift 6 (strict concurrency; pure value types, `Sendable`; typed throws).
- **Primary Dependencies:** R03-G14-01/02 Core (`SurfaceSonataLevel` with its validating initializer
  `init(version:id:amplitudes:frequencies:phases:pinned:beads:cradleStarts:cradleLengths:budget:certifiedImpossible:)`,
  `turnablePatches`, `startSetting`, `settingCount`, `fingerprint`, `canonicalData`, `decode`; `SonataSetting`
  (`frequencies`, `phases`, `line`); `SurfaceSonataMembrane` `heights`, `rolls`, `physicalJudge`, `judge`,
  `variables`, `setting(_:values:)`, `dialID`, `control(_:id:)`; `SonataJudgement.canonicalText`;
  `SurfaceSonataSolver.solve(_:start:budget:)`, `defaultBudget` 4,000,000, certificate limit 131,072;
  `SonataWitness`, `SonataContrast`, the solver result and error; `SurfaceSonataReplay`
  `verify`/`verifyCertificate`/`actions(for:in:)`); VisualCoreSimulation (`SeededRandom`, `SeedDerivation`,
  `CurriculumAcceptance`, `CurriculumSolveSummary`, `CurriculumBandAssembly` with `joinBands`, `CurriculumBandFiller`,
  `CurriculumRejection`, `CurriculumManifestCheck`, `CurriculumText`, `CurriculumDocument` with `decodeCatalog`,
  `CurriculumRepair` with `CurriculumProbe`, `CurriculumDraw` (`start`, `competitor`), `CurriculumIdeas`
  (`isTaught`), `CanonicalJSON` with `leastFingerprint`, `PuzzleValidator`, `LevelVarietyPlanner`,
  `ProductRefutation`); VisualCoreMath (`CyclicProfile` `descent`, `harmonicSum`, `DialTurn`, `RingTurns`,
  `StableHash`). No new package dependency.
- **Storage:** one bundled resource, `SurfaceSonata/Core/Resources/SurfaceSonataCurriculum.json` (schema 1), the
  first resource of `SurfaceSonataCore`.
- **Testing:** Swift Testing on the host and on the iOS 27.2 and 26.5 simulators (package tests only). Swift Testing
  runs test cases and parameterized arguments in parallel, which the split of research D5 relies on.
- **Target Platform:** iOS 26+, macOS 15 host.
- **Project Type:** a pure-logic module inside the shared experience package of the one app (ADR-0009).
- **Performance Goals:** measured, not asserted on CI. Model: 1.8 … 57.3 attempts per accepted level (spec
  grounding); one three-patch solve takes about 2.5 s in the debug test build (R03-G14-02 §Tuning). Budget: every test
  case under 30 s on the host, band 5's recompilation as 18 parallel cases (research D4, D5); the Swift figures go to
  research §Tuning after the probe test runs. Loading the resource well under 1 s.
- **Constraints:** deterministic; no clock, no system random source, no file input to the compiler; integers only;
  no change to existing behaviour (the R03-G14-01/02 pins and every earlier curriculum digest unchanged).
- **Scale/Scope:** 1 new shared source file, 1 modified shared source file, 2 shared test files; 3 new game source
  files (compiler, curriculum, authored recipes), 1 resource, 3 new game test files (one the probe); a
  `Package.swift` resources entry; API baseline lines for the two shared steps only.

## Constitution Check

*GATE: passed before Phase 0 research; re-checked after Phase 1 design (unchanged).*

| Principle | Check | Result |
|---|---|---|
| I Proven renderer only | No rendering and no GL; R03-G14-04/05 render these levels on the existing ANGLE path. | PASS |
| II App-neutral public API | `CyclicProfile.rests` and `CurriculumBandFiller.fillOne` are game-free, with `///` docs, in the baseline. | PASS |
| II-a Preserve the reference | No ProjectM type; the seven-step reference regression runs in two chunks. | PASS |
| III GPU lifecycle | Not applicable: pure CPU logic, no context, no thread ownership. | PASS |
| IV Host-testable, test-first | Every new function has host tests written before it; the counterexamples are fixed fixtures. | PASS |
| V Implementation before devices | No device items, no device automation; nothing waits for ImplementationLock-100. | PASS |
| VI Evidence over assertion | Witness replay, certificate re-check, brute force and `certify`, screen = solver, digest on 3 platforms, resource byte equality; model figures labelled as model. | PASS |
| VII Native, accessible UI | No UI in this feature (teaching notes are data for later features). | PASS |
| VIII Public Apple APIs | `Bundle.module`, `JSONEncoder`, `JSONDecoder` only; nothing collected or sent. | PASS |
| IX Bounded untrusted input | The resource is decoded with every level re-validated by the level initializer, the schema and the digest; refusals `r3-g14.curriculum`. | PASS |
| X Licensing and provenance | Levels are generated by code from a fixed seed or written as recipes checked on the lead's model; no external content. | PASS |
| XI One app, stable identity | Extends `SurfaceSonataCore`; no target, bundle id, scheme or store listing. | PASS |
| XII One purchase, no advertising | Unaffected; premium via the shared purchase controller. | PASS |
| XIII Code-driven visuals | Level data only; the variety record feeds code-only visuals later. | PASS |

CLAUDE.md rule 13 (reuse): the rest map is lifted and the filler's per-position loop is exposed, not copied; every
other step uses the committed shared assembly, filler, repair, draw, competitor pick, idea gate, manifest check, key,
text, document and acceptance.

## ADR statement

No new ADR. The feature adds a game-free helper to an existing shared module and exposes one step of an existing
shared loop without changing its results, the same kind of lift as R03-G12-03 and R03-G13-03, within ADR-0009 and
ADR-0010.

## Architecture

```text
SonataCurriculumManifest.standard (id "surface-sonata", seed 0x0000ee33507247b6, 5 SonataBandShape,
                                   10 SonataRecipe)
  └─ SurfaceSonataCompiler.compile(manifest)
       CurriculumBandAssembly.joinBands(bandCount 5, band: compileDetailed, key: geometryKey, position)
       per band b: CurriculumBandAssembly.assemble(...,
                     check: authored recipe i → repaired (0 rounds) → level → accept(..., moves 1...27)
                            → taught? → unseen? or .recipe(index:reason:)
                     candidate (random from the filler, one slot via CurriculumBandFiller.fillOne): {
                       draft = generate(shape, &random)
                         P, m; turnable amplitudes distinct (→ "twin"); pinned amplitudes; target (f, p) per patch;
                         beads at settled unused target rests (CyclicProfile.rests; → "crowded");
                         cradle lengths and windows containing the target rests
                       CurriculumRepair.repaired(draft, maxRounds 8,
                         probe: screen(draft) → settled | ambiguous(goal, [first other solution]),
                         repair: shrink the first wide cradle the competitor leaves, else add a separating bead
                                 while beads < mostBeads, else nil)
                       start = CurriculumDraw.start(target, sizes [4, 12] per turnable patch,
                                 halfWidths [h, 6], moves n…n, tries 64,
                                 distance: line + ring distance, solves: physicalJudge == .solved)  → "noCandidate"
                       level = level(from: recipe, "ss-key", 60) ?? "invalidLevel"
                       accept(level, target, shape.moves, slack) → rejection | witness; moves ≠ n → "turnsMismatch"
                       CurriculumIdeas.isTaught(ideas, band b, introduction) false → "untaught"
                       fingerprint or geometry key in seen → "duplicate"
                     })
                   → authored values, then generated sorted by (moveCount, fingerprint); ids ss-001 …;
                     rebuilt with final id and budget = moves + slack; world, tier, variety, slot, attempt per entry
       entries → SurfaceSonataCurriculum (digest via CurriculumText.catalogDigest)
  catalog.encoded() ⇄ CurriculumDocument<StoredEntry> ⇄ Resources/SurfaceSonataCurriculum.json
                    ⇄ load() = CurriculumDocument.decodeCatalog(data, schema 1, as: SonataCurriculumError.self, ...)
accept: physicalJudge(target) == .solved? (targetFails) → SurfaceSonataSolver.solve(level, start: nil,
        budget 4,000,000) (a thrown solver error is invalidLevel)
        → CurriculumAcceptance.accept(witness, kind, summary, moves, slack, largestBudget 60,
          replays: SurfaceSonataReplay.verify on the level rebuilt with budget moves + slack)
```

The screen (research D3) enumerates every setting of the turnable dials in the solver's entry order (patch 0's
frequency outermost, the last turnable patch's phase innermost) on precomputed per-patch height tables and stops at the
first solving setting other than the target. It only steers the repair: a level is accepted on the solver's count and
certificate alone, and the tests require screen and solver to agree on every catalog level and fixture.

### Call and data flow

1. The test target (never the app) calls `compile`, `compileBand` or `compileSlot`; the shared filler hands each
   attempt a `SeededRandom` seeded from the manifest seed, the global level index and the attempt index.
2. `generate` draws only from that source, in the fixed order of spec clarification 2.
3. `CurriculumRepair.repaired` alternates the screen probe and the repair; the competitor comes from
   `CurriculumDraw.competitor` over the screen's one solution as domain indices (frequency − 1, phase).
4. The start is drawn by `CurriculumDraw.start` on the turnable patches' target indices.
5. `accept` builds the `CurriculumSolveSummary` through `CurriculumAcceptance.accept` and returns the witness or the
   first rejection; the move count must equal the drawn n.
6. The filler sorts and deduplicates; `finalEntries` rebuilds the levels with ids and budgets, adds world, tier,
   variety, slot and attempt; `joinBands` refuses a key repeated across bands; `encoded()` writes the resource when
   `VC_WRITE_CURRICULUM` is set in the test.
7. The app (a later feature) calls `SurfaceSonataCurriculum.load()`: resource bytes, schema, every level's validating
   decode, every witness row, digest; any refusal is `SonataCurriculumError` with reason code `r3-g14.curriculum`.

### Package dependency graph

```text
VisualCoreMath (+ CyclicProfile+Rests) ◄── VisualCoreSimulation (CurriculumBandFiller + fillOne)
      ▲                                          ▲
      └──── SurfaceSonataCore (+ compiler, curriculum, authored recipes, resource) ◄── its CoreTests
```

`Package.swift` gains `resources: [.copy("Resources/SurfaceSonataCurriculum.json")]` for `SurfaceSonataCore`
(`Packages/ExperiencesRound03/Package.swift:214` declares the target without resources today). No product, target or
test target is added.

### XcodeGen

No change. `project.yml` does not link `SurfaceSonataCore`; it is linked at the integration gate X-R03-G14.

### Context lifecycle and CPU/renderer isolation

None: no GL context, no Metal, no threads of its own (Swift Testing's parallel cases each compile their own slot on
value types). The scene compiler (R03-G14-04) and lighting (R03-G14-05) later portray its levels from the stored
resource. No Swift/GLSL boundary in this feature.

## Project Structure

### Documentation (this feature)

```text
specs/r03-g14-03-procedural-level-compiler-and-autho/
├── spec.md, plan.md, research.md, data-model.md, quickstart.md
├── contracts/curriculum.md         # the Surface Sonata compiler and curriculum
├── contracts/shared-steps.md       # CyclicProfile.rests and CurriculumBandFiller.fillOne
├── checklists/
└── tasks.md                        # /speckit-tasks
```

### Source Code (repository root) and file ownership

| File | Change | Owner |
|---|---|---|
| `Packages/VisualCore/Sources/VisualCoreMath/CyclicProfile+Rests.swift` | new | agent A |
| `Packages/VisualCore/Tests/VisualCoreMathTests/CyclicProfileRestsTests.swift` | new | agent A |
| `Packages/VisualCore/Sources/VisualCoreSimulation/CurriculumBandFiller.swift` | modify (`fillOne`; `fill` calls it) | agent B |
| `Packages/VisualCore/Tests/VisualCoreSimulationTests/CurriculumBandFillerOneTests.swift` | new | agent B |
| `Packages/ExperiencesRound03/SurfaceSonata/Core/SurfaceSonataCompiler.swift` | new | agent C |
| `Packages/ExperiencesRound03/SurfaceSonata/CoreTests/SurfaceSonataCompilerTests.swift` | new | agent C |
| `Packages/ExperiencesRound03/SurfaceSonata/Core/SurfaceSonataCurriculum.swift` | new | agent D |
| `Packages/ExperiencesRound03/SurfaceSonata/CoreTests/SurfaceSonataCurriculumTests.swift` | new | agent D |
| `Packages/ExperiencesRound03/SurfaceSonata/Core/SurfaceSonataCurriculum+Authored.swift` | new | agent E |
| `Packages/ExperiencesRound03/SurfaceSonata/CoreTests/SurfaceSonataProbeTests.swift` | new | lead |
| `Packages/ExperiencesRound03/SurfaceSonata/Core/Resources/SurfaceSonataCurriculum.json` | new, generated | lead |
| `Packages/ExperiencesRound03/Package.swift` | modify (resources entry) | lead |
| `docs/api/visualcore-public-api.txt`, `Packages/VisualCore/README.md` | modify | lead |
| `README.md`, `docs/automatedtesting.md` | modify | lead |
| `.github/workflows/ci.yml` | none expected (SurfaceSonata already in round-three group c, line 312) | lead |

## Fail-closed paths and numeric stability

- **Integers only.** Heights are integer sums of the pinned cosine table (at most 4 · 4 · 16 = 256 in magnitude),
  phases mod 12, samples mod 24, keys canonical JSON; the only `Double` values are the variety record from the shared
  planner.
- **Recipes.** Every drawn value lies inside the R03-G14-01 ranges; the level initializer validates it; a refused
  recipe is `invalidLevel` (generated) or `.recipe(index:reason:)` with the level's reason code (authored).
- **Uniqueness.** Accepted only with a certificate and a solution count of 1 from the solver; the screen never
  accepts; the tests re-check every certificate with `SurfaceSonataReplay.verifyCertificate` and compare the screen.
- **Reachability.** The start is the target moved by drawn offsets; the solver's witness proves the fewest turns.
- **Search bounds.** Solver budget 4,000,000 per solve; screen at most 110,592 settings per call; at most 8 repair
  rounds; 64 start tries; attempts per level bounded by the shape (2,000 in the standard manifest, at most 10,000);
  2 key images per level.
- **Shared steps.** `rests` returns `[]` for fewer than 3 values; `fillOne` throws `exhausted` exactly as `fill` does
  for that position.
- **Catalog.** Fewer than 100 accepted levels throws `.exhausted(band:level:rejections:)`; `load` refuses another
  schema, a wrong digest or any malformed field, level or witness row, with reason code `r3-g14.curriculum`.

## Memory budget

Bounded by the solver: at most 131,072 certificate entries per solve (110,592 at most here). The screen holds per
turnable patch 48 · 24 heights (1,152 Int) and one 24-sample sum; per candidate at most 4 beads and 2 key images.
The resource is estimated at under 300 KB (100 entries of at most about 2.5 KB); one decoded catalog in memory;
certificates are not stored.

## Tests and commands

All evidence: `python3 scripts/migration_ledger.py run-check --gate R03-G14-03 --name <check> -- <command>` with
relative paths only. Builds and app tests run in the foreground, each under 540 s.

| Check | Command |
|---|---|
| `baseline` | `git diff --exit-code --stat 84e0ba440 -- Packages/ExperiencesRound03/SurfaceSonata/Core` (before agents install) |
| `host-math` | `swift test --package-path Packages/VisualCore --filter 'CyclicProfileRestsTests\|CurriculumBandFiller'` |
| `probe` | `swift test --package-path Packages/ExperiencesRound03 --filter SurfaceSonataProbeTests` |
| `host-core`, `host-core-r2` | `swift test --package-path Packages/ExperiencesRound03 --filter SurfaceSonataCoreTests` |
| `api` | `python3 scripts/check_public_api.py` |
| `documented-api-math` | `python3 scripts/check_documented_api.py --sources Packages/VisualCore/Sources/VisualCoreMath` |
| `documented-api-sim` | `python3 scripts/check_documented_api.py --sources Packages/VisualCore/Sources/VisualCoreSimulation` |
| `documented-api-core` | `python3 scripts/check_documented_api.py --sources Packages/ExperiencesRound03/SurfaceSonata/Core` |
| `core-27`, `core-26` | `python3 scripts/xcodebuild_package.py --package Packages/ExperiencesRound03 --scheme ExperiencesRound03-Package --destination sim-27.2` (then `sim-26.5`) `--action test --only-testing SurfaceSonataCoreTests --result-name r03g1403-core-27` (`-26`) |
| `vc-27`, `vc-26` | `python3 scripts/xcodebuild_package.py --package Packages/VisualCore --scheme VisualCore-Package --destination sim-27.2` (then `sim-26.5`) `--action test --only-testing VisualCoreMathTests --only-testing VisualCoreSimulationTests --result-name r03g1403-vc-27` (`-26`) |
| `ci-mirror-c` | `swift test --package-path Packages/ExperiencesRound03 --filter` with group c's filter from `ci.yml` line 312 |
| `baseline-host` | `swift test --package-path Packages/VisualCore` (every earlier curriculum test that uses the filler) |
| `round03-curricula` | `swift test --package-path Packages/ExperiencesRound03 --filter 'Curriculum'` (earlier digests under the refactored filler) |
| `reference-1`, `reference-2` | the reference regression in two chunks (`release_check.py --only …`) |
| `script-tests` | `python3 scripts/test_scripts.py` in its three parts (alone) |
| `docs` | `python3 scripts/validate_docs.py` |
| `catalog` | `python3 scripts/build_catalog.py --check` (last, before seal and record) |

- **Fixtures:** recipes in code; the standard seed; a test-only small manifest for refusals and exhaustion; the three
  spec counterexamples as fixed recipes or levels. No placeholder levels. Pins follow the "RECORD" rule.
- **References:** the solver and an independent certificate re-check on all 100 levels (one parameterized case per
  band-5 level); `PuzzleValidator.certify` and an in-test brute force over every setting with `physicalJudge` on every
  level of bands 1 … 4 and on 4 levels of band 5; the screen against the solver's count; resource byte equality with
  a fresh compile: bands 1 … 4 one case each, band 5 one parameterized case per generated slot (research D5).
- **Resource bootstrap:** until the first compile the resource holds `{}` in the working tree only; the
  `Package.swift` entry is committed together with the generated file.
- **Simulator matrix:** `sim-27.2` and `sim-26.5` by runtime name, package tests only.
- **Device automation prepared but disabled:** none for this feature.
- **Type-check:** the new test files are scanned with `-warn-long-expression-type-checking` before pushing.

## Rollback

Revert the commits. The change is additive except `fill`, whose results the earlier curricula pin.

## Parallel work and ownership

- **The lead:** `Package.swift`, the probe test, the generated resource, tuning of the standard manifest's attempt
  limits, the API baseline, the READMEs and documents, every run, pin, tick and commit.
- **Agent A:** `CyclicProfile+Rests.swift` and its tests; **Agent B:** `fillOne` in `CurriculumBandFiller.swift`
  and its tests (contract shared-steps.md).
- **Agent C:** `SurfaceSonataCompiler.swift` and its tests (generation, twin, crowded, screen, repair, start,
  acceptance, geometry key, ideas, compile and compileSlot, the three counterexamples).
- **Agent D:** `SurfaceSonataCurriculum.swift` (ideas, recipe, band shape, manifest, entry, error, catalog, digest,
  encoding, decode, load) and its tests.
- **Agent E:** `SurfaceSonataCurriculum+Authored.swift`: the 10 authored recipes of spec clarify Q5 (checked on the
  model, `g1403/auth.py`); the Swift tests are the evidence.

One writer per file; agents draft in scratchpad copies, never build, test, commit or push; the lead retests every
draft before a task is ticked. Model files: `SpectrumGardenCompiler.swift`, `SpectrumGardenCurriculum.swift`,
`SpectrumGardenCurriculum+Authored.swift` and their tests (R03-G13-03).

## Pre-mortem (wave mathematics as it bears on a compiler)

| Risk | What catches it |
|---|---|
| Two turnable patches of equal amplitude swap (counterexample 1): no bead separates them | Distinct turnable amplitudes (`twin`) |
| A hidden target: another setting has the same rest map (counterexample 3) | The screen finds the competitor; the repair finds no bead; `ambiguous` |
| A mirrored copy with its patches reordered passes as new (counterexample 2) | The geometry key over 2 images with sorted patches (clarify Q3) |
| Interference makes most drafts ambiguous (about 80 % in band 5) and each solve costs 2.5 s | The screen steers the repair; the solver runs once per surviving candidate; the probe measures |
| Band 5's recompilation exceeds the 30 s test-case limit | One parameterized case per generated slot through `fillOne` (research D5) |
| A shimmering membrane hides which sample a bead rests on ("wave mathematics visual complexity") | Out of scope for the rules: rests are exact on integers; R03-G14-04/05 mark beads and cradles |
| Generated levels use an idea before its band (`clash` before band 5) | `untaught` through `CurriculumIdeas.isTaught` |
| The refactored filler changes an earlier curriculum | Every earlier curriculum test pins its digest (`round03-curricula`, `baseline-host`) |

## Complexity Tracking

No constitution violation; nothing to justify.
