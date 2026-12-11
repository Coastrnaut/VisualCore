# Implementation Plan: R03-G09-03 — Polar Waveglass: procedural level compiler and authored curriculum

**Branch**: `r03-g09-03-procedural-level-compiler-and-autho` (spec directory only; work on `main`) |
**Date**: 2026-12-11 | **Spec**: [spec.md](spec.md)

**Input**: the feature specification (specify and clarify sessions of 2026-12-11) and the committed sources at
c79af7508.

## Summary

This feature adds:

- **`CurriculumDraw` (VisualCoreSimulation, shared).** The two game-free compiler steps that Phase Prism's compiler
  holds privately and Polar Waveglass would copy (spec clarification 6, clarify session Q2; research D1): the start
  draw on domain-index vectors (`start(target:sizes:halfWidths:moves:tries:random:distance:solves:)`) and the
  competitor pick (`competitor(goal:solutions:)`). Phase Prism's `drawStart` and `competitor` forward to them with
  their signatures, draw order and stored curriculum unchanged.
- **`PolarWaveglassCompiler` (PolarWaveglassCore).** It turns a recipe (base, lenses with start values and allowed
  lists, gates, shards, hidden target) into an exact level, generates recipes from a hidden target within a band
  shape under the twin exclusion (research D2), repairs extra solving settings by narrowing a window or adding a shard
  the first competitor crosses (research D3), and accepts a level only through the shared
  `CurriculumAcceptance.verdict` with every check after the R03-G09-02 solver proves one solving setting with a
  certificate (clarify Q1).
- **`PolarWaveglassCurriculum` (PolarWaveglassCore).** The manifest (id, seed, 5 band shapes, 10 authored recipes),
  the catalog of 100 entries with its digest, world, tier and variety, and the stored JSON resource
  `PolarWaveglassCurriculum.json` that the app loads and verifies (clarify Q4).

The design mirrors R03-G08-03 (Phase Prism), which passed on 2026-12-10. No change to the R03-G09-01/02 files.

## Technical Context

- **Language/Version:** Swift 6 (strict concurrency; pure value types, `Sendable`; typed throws).
- **Primary Dependencies:** R03-G09-01/02 Core (`PolarWaveglassLevel` with `Lens`, `Gate`, `Shard`,
  `startSetting`, `settingCount`, `canonicalData`, `fingerprint`, `decode`; `PolarSetting.line`;
  `PolarWaveglassRim` `radii`/`readout`/`judge`/`physicalJudge`/`variables`/`domain`/`setting(_:values:)`/
  `dialSteps`; `PolarVariable.controlID`; `PolarJudgement.canonicalText`; `PolarWaveglassPuzzle.isBoard`;
  `PolarWaveglassSolver.solve` with `defaultBudget` 4,000,000 and `certificateLimit` 65,536; `PolarWaveglassReplay`
  `verify`/`verifyCertificate`); VisualCoreSimulation (`SeededRandom` `int`/`partialShuffle`, `SeedDerivation`,
  `CurriculumAcceptance`, `CurriculumSolveSummary`, `CurriculumBandAssembly`, `CurriculumBandFiller`,
  `CurriculumCandidate`, `CurriculumRejection`, `CurriculumFillFailure`, `CurriculumManifestCheck`, `CurriculumText`,
  `CurriculumDocument`, `CanonicalJSON`, `StoredJSONValue`, `PuzzleValidator`, `LevelVarietyPlanner`,
  `ProductRefutation`); VisualCoreMath (`StableHash`, `RingTurns`, `CyclicProfile`). No new package dependency.
- **Storage:** one bundled resource, `PolarWaveglass/Core/Resources/PolarWaveglassCurriculum.json` (schema 1).
- **Testing:** Swift Testing on the host and on the iOS 27.2 and 26.5 simulators (package tests only).
- **Target Platform:** iOS 26+, macOS 15 host.
- **Project Type:** a pure-logic module inside the shared experience package of the one app (ADR-0009).
- **Performance Goals:** measured, not asserted on CI. The specify-time model (spec band table) bounds the largest
  band space at 5,184 settings, so a solve visits fewer than 1 + 2 · 5,184 = 10,369 nodes and its certificate stays
  far below 65,536 entries. The Swift figures come from the probe test (Tuning). Each test class stays under 30 s by
  compiling one band per test case; loading the resource well under 1 s.
- **Constraints:** deterministic; no clock, no system random source, no file input to the compiler; integers only in
  the rules; no change to existing behaviour (Phase Prism's resource and digest byte-identical).
- **Scale/Scope:** 1 new shared source file and 1 new shared test file; 3 new game source files (compiler,
  curriculum, authored recipes), 1 resource, 3 new game test files (one the probe); Phase Prism's compiler forwarding
  two steps; a `Package.swift` resources entry; 3 new lines in the API baseline.

## Constitution Check

*GATE: passed before Phase 0 research; re-checked after Phase 1 design (unchanged).*

| Principle | Check | Result |
|---|---|---|
| I Proven renderer only | No rendering and no GL; R03-G09-04/05 render these levels on the existing ANGLE path. | PASS |
| II App-neutral public API | `CurriculumDraw` is game-free (integer vectors and closures), documented with `///`, in the baseline. | PASS |
| II-a Preserve the reference | No ProjectM type; the seven-step reference regression runs in two chunks. | PASS |
| III GPU lifecycle | Not applicable: pure CPU logic, no context, no thread ownership. | PASS |
| IV Host-testable, test-first | Every new function has host tests written before it; the counterexamples are fixed fixtures. | PASS |
| V Implementation before devices | No device items, no device automation; nothing waits for ImplementationLock-100. | PASS |
| VI Evidence over assertion | Witness replay, certificate re-check, brute force and `certify` on small levels, digest on 3 platforms, resource byte equality, Phase Prism's resource unchanged; model figures labelled as model. | PASS |
| VII Native, accessible UI | No UI in this feature (teaching notes are data for later features). | PASS |
| VIII Public Apple APIs | `Bundle.module`, `JSONEncoder`, `JSONDecoder` only; nothing collected or sent. | PASS |
| IX Bounded untrusted input | The resource is decoded with every level re-checked by `PolarWaveglassLevel.decode` (canonical bytes), the schema and the digest; refusals `r3-g09.curriculum`. | PASS |
| X Licensing and provenance | Levels are generated by code from a fixed seed or written by the lead's agents; no external content. | PASS |
| XI One app, stable identity | Extends `PolarWaveglassCore`; no target, bundle id, scheme or store listing; experience id unchanged. | PASS |
| XII One purchase, no advertising | Unaffected; premium via the shared purchase controller. | PASS |
| XIII Code-driven visuals | Level data only; the variety record feeds code-only visuals later. | PASS |

CLAUDE.md rule 13 (reuse): the start draw and competitor pick are lifted, not copied; every other step uses the
committed shared assembly, filler, manifest check, text, document and verdict. Post-design re-check: unchanged (pass).

## ADR statement

No new ADR. The feature adds a game-free helper to an existing shared module, the same kind of lift as
`CurriculumAcceptance` (R03-G08-03) and `CurriculumBandAssembly` (R03-G07-03), and stays within ADR-0009 (one app,
experiences in shared packages) and ADR-0010 (constitution 2.0.0). Nothing changes a target, a dependency direction,
the renderer, the purchase model or the device policy.

## Architecture

```text
PolarCurriculumManifest.standard (id "polar-waveglass", seed, 5 PolarBandShape, 10 PolarRecipe)
  └─ PolarWaveglassCompiler.compile(manifest)
       per band b: CurriculumBandAssembly.assemble(band, shapeCount 5, perBand 20, authored 2, attempts, seed,
                     check: authored recipe i → level(from:id:"pw-key", budget 60) → accept(..., moves 1...60)
                            → ideas taught? → key/fingerprint unseen? or throw .recipe(index:reason:)
                     candidate (random from the filler: derive(seed, index: global) → derive(·, index: attempt)): {
                       recipe = generate(shape, &random) ?? reject "noCandidate"        (research D2)
                         draft: lenses, target, base, gates = target crests, shards clear of the target
                         start: CurriculumDraw.start(target vector, sizes, halfWidths, shape.moves, 64, ...)
                       level  = level(from: recipe, "pw-key", 60) ?? reject "invalidLevel"
                       repaired(recipe): while solutionCount > 1 (≤ 16 rounds):         (research D3)
                         rival = CurriculumDraw.competitor(goal, certificate.solutions)
                         narrow the lowest differing gate window, else add a shard on the rival's excess
                       accept(level, target, shape.moves, slack) → rejection | witness
                       ideas ⊄ introduced by band b → reject "untaught"
                       fingerprint or geometry key in seen → reject "duplicate"
                     })
                   → authored values, then generated sorted by (moves, fingerprint); ids pw-001 …;
                     rebuilt with final id and budget = moves + slack; world, tier, variety per entry
       entries → PolarCurriculum (digest via CurriculumText.catalogDigest; a key repeated across bands throws)
  PolarCurriculum.encoded() ⇄ CurriculumDocument<StoredEntry> ⇄ Resources/PolarWaveglassCurriculum.json ⇄ load()
accept: isBoard(target) and judge(target) == .solved? (targetFails) → PolarWaveglassSolver.solve(level, budget
        4,000,000) (a thrown PolarSolverError is invalidLevel) → CurriculumAcceptance.verdict(summary, moves, slack,
        largestBudget 60, replays: PolarWaveglassReplay.verify on the level rebuilt with budget moves + slack)
        verdict order: trivial → unsolvable → undecided → uncertified → ambiguous → targetFails → outOfBand
                       → overBudget → noContrast → unverified
```

### Call and data flow

1. The test target (never the app) calls `compile` or `compileBand`; the shared filler hands each attempt a
   `SeededRandom` seeded from the manifest seed, the global level index and the attempt index (research D4).
2. `generate` draws only from that source, in the fixed order of research D2, and calls `CurriculumDraw.start` with
   closures over `PolarWaveglassRim.dialSteps` (distance) and `PolarWaveglassRim.judge` (solves).
3. `repaired` alternates solve and repair; `CurriculumDraw.competitor` picks the rival vector, which
   `PolarWaveglassRim.setting(_:values:)` turns into a setting.
4. `accept` builds the `CurriculumSolveSummary` (clarify Q1) and returns the witness or the first rejection.
5. The filler sorts and deduplicates; `finalEntries` rebuilds the levels with ids and budgets, adds world, tier and
   variety; `PolarCurriculum.encoded()` writes the resource when `VC_WRITE_CURRICULUM` is set in the test.
6. The app (a later feature) calls `PolarCurriculum.load()`: resource bytes, schema, every level's canonical decode,
   digest; any refusal is `PolarCurriculumError` with reason code `r3-g09.curriculum`.

### Package dependency graph

```text
VisualCoreMath ◄── VisualCoreSimulation (+ CurriculumDraw, new file; no new dependency)
      ▲                     ▲
      └──── PolarWaveglassCore (+ compiler, curriculum, authored recipes, resource) ◄── PolarWaveglassCoreTests
                            ▲
PhasePrismCore (compiler forwards two steps to CurriculumDraw; VisualCoreExperience dependency unchanged)
```

`Package.swift` gains `resources: [.copy("Resources/PolarWaveglassCurriculum.json")]` for `PolarWaveglassCore`
(`Packages/ExperiencesRound03/Package.swift:64-67` declares the target without resources today). No product, target
or test target is added.

### XcodeGen

No change. `project.yml` links `PhasePrismCore`, `PhasePrismScene` and `PhasePrismExperience` (lines 373-378) and
does not link `PolarWaveglassCore`; Polar Waveglass is linked at its integration gate X-R03-G09. Because the app links
`PhasePrismCore`, the Phase Prism adoption reaches the app binary; its proof is the unchanged stored curriculum,
digest pin and package-manifest curriculum digest (`docs/apps/phase-prism/package-manifest.json`).

### Context lifecycle and CPU/renderer isolation

None: no GL context, no `EAGLContext`, no Metal, no threads. The compiler reads only the rim rules, the solver and the
replay; the scene compiler (R03-G09-04) and lighting (R03-G09-05) later portray its levels from the stored resource.
No Swift/GLSL boundary in this feature.

## Project Structure

### Documentation (this feature)

```text
specs/r03-g09-03-procedural-level-compiler-and-autho/
├── spec.md, plan.md, research.md, data-model.md, quickstart.md
├── contracts/curriculum.md          # the Polar Waveglass compiler and curriculum
├── contracts/curriculum-draw.md     # the shared lift and Phase Prism's adoption
├── checklists/
└── tasks.md                         # /speckit-tasks
```

### Source Code (repository root) and file ownership

| File | Change | Owner |
|---|---|---|
| `Packages/VisualCore/Sources/VisualCoreSimulation/CurriculumDraw.swift` | new | agent A |
| `Packages/VisualCore/Tests/VisualCoreSimulationTests/CurriculumDrawTests.swift` | new | agent A |
| `Packages/ExperiencesRound03/PolarWaveglass/Core/PolarWaveglassCompiler.swift` | new | agent B |
| `Packages/ExperiencesRound03/PolarWaveglass/CoreTests/PolarWaveglassCompilerTests.swift` | new | agent B |
| `Packages/ExperiencesRound03/PolarWaveglass/Core/PolarWaveglassCurriculum.swift` | new | agent C |
| `Packages/ExperiencesRound03/PolarWaveglass/CoreTests/PolarWaveglassCurriculumTests.swift` | new | agent C |
| `Packages/ExperiencesRound03/PolarWaveglass/Core/PolarWaveglassCurriculum+Authored.swift` | new | agent D |
| `Packages/ExperiencesRound03/PolarWaveglass/CoreTests/PolarWaveglassProbeTests.swift` | new | lead |
| `Packages/ExperiencesRound03/PolarWaveglass/Core/Resources/PolarWaveglassCurriculum.json` | new, generated | lead |
| `Packages/ExperiencesRound03/PhasePrism/Core/PhasePrismCompiler.swift` | modify (forward two steps) | lead |
| `Packages/ExperiencesRound03/Package.swift` | modify (resources entry) | lead |
| `docs/api/visualcore-public-api.txt`, `Packages/VisualCore/README.md` | modify | lead |
| `docs/apps/phase-prism/package-manifest.json` | rewrite (`--write`, compiler hash only) | lead |
| `README.md`, `docs/automatedtesting.md` | modify | lead |
| `.github/workflows/ci.yml` | none expected (PolarWaveglass already in half b, line 295) | lead |
| Gradient Locksmith and Bessel Fountain compilers (competitor pick) | optional, only if admitted at analyze | agent E |

Interfaces: [contracts/curriculum.md](contracts/curriculum.md), [contracts/curriculum-draw.md](
contracts/curriculum-draw.md). Data: [data-model.md](data-model.md).

## Fail-closed paths and numeric stability

- **Integers only.** Radii are base + Σ amplitude · C[(petals · j − twist) mod 24] over the pinned table
  (`PolarWaveglassRim.swift:149`); windows, shards, bases, offsets and keys are integers; the only `Double` values are
  the variety record from the shared planner (stored as JSON numbers, as in every earlier curriculum).
- **Recipes.** Every drawn value lies inside the R03-G09-01 ranges; the level initializer validates it, and a refused
  recipe is `invalidLevel` (generated) or `.recipe(index:reason:)` with the level's reason code, for example
  `r3-g09.window` (authored).
- **Bases.** base = 16 · Σ largest allowed amplitude + 8 … 32, so the radius floor holds; above 255: redraw. The
  largest radius is at most 224 + 192 = 416 ≤ 511 in every band.
- **Targets.** Gates are exactly the target's crests and every shard lies clear of the target's sweep, so the target
  solves by construction; it is then judged (`targetFails` otherwise) and must equal the witness target
  (`targetMatches`), so no generator fault can admit a level that solves elsewhere.
- **Uniqueness.** Accepted only with a certificate and a solution count of 1; the tests re-check every certificate
  with `PolarWaveglassReplay.verifyCertificate`. The two twin rules (distinct target petals; no swap) refuse
  identical-rim twins at draw time; the repair rejects any other twin it cannot separate as `ambiguous`.
- **Search bounds.** Solver budget 4,000,000 per solve; at most 16 repair rounds per candidate; at most 64 crystal
  draws and 64 start draws; attempts per level bounded by the shape (2,000 in the standard manifest, at most
  10,000); certificates at most 65,536 entries (`uncertified` beyond).
- **Shared draw.** `CurriculumDraw.start` returns nil, before any random draw, for mismatched lengths, a size below 1,
  a negative half width, a target index outside its size or tries below 1; `competitor` returns nil when every
  solution is the goal.
- **Catalog.** Fewer than 100 accepted levels throws `.exhausted(band:level:rejections:)`; a geometry key repeated
  across bands throws `.exhausted` with `["duplicate": 1]`; `load` refuses another schema (`schema(n)`), a wrong
  digest (`digest`) or any malformed field or level (`resource`), all with reason code `r3-g09.curriculum`.
- **Adoption.** Phase Prism's resource is recompiled in its existing byte-equality and pinned-digest tests; any change
  of draw order fails them.

## Memory budget

Bounded by the solver: one certificate of at most 65,536 entries lives during one acceptance (the band table bounds
the space at 5,184 settings, so in practice far fewer). One level, its readout (24 radii) and at most 48 key images
(research D5) per candidate. The resource is estimated at under 250 KB (100 entries of at most about 2 KB: 4 lenses,
12 gates, 8 shards, 12 moves, the contrast and the variety); one decoded catalog in memory. Certificates are not
stored (the tests recompute them).

## Tests and commands

All evidence: `python3 scripts/migration_ledger.py run-check --gate R03-G09-03 --name <check> -- <command>` with
relative paths only. Builds and app tests run in the foreground, each under 540 s.

| Check | Command |
|---|---|
| `baseline` | `git diff --exit-code --stat 5cab74a38 -- Packages/VisualCore/Sources docs/api Packages/ExperiencesRound03/PolarWaveglass/Core Packages/ExperiencesRound03/PhasePrism/Core` |
| `host-draw` | `swift test --package-path Packages/VisualCore --filter CurriculumDrawTests` |
| `phase-prism-unchanged` | `swift test --package-path Packages/ExperiencesRound03 --filter PhasePrismCoreTests` (after the adoption; byte equality and pin unchanged) |
| `manifest-phase-prism` | `python3 scripts/check_package_manifest.py --experience r03-g08.phase-prism` (after `--write`) |
| `probe` | `swift test --package-path Packages/ExperiencesRound03 --filter PolarWaveglassProbeTests` |
| `host-core`, `host-core-r2` | `swift test --package-path Packages/ExperiencesRound03 --filter PolarWaveglassCoreTests` |
| `api` | `python3 scripts/check_public_api.py` |
| `documented-api-sim` | `python3 scripts/check_documented_api.py --sources Packages/VisualCore/Sources/VisualCoreSimulation` |
| `documented-api-core` | `python3 scripts/check_documented_api.py --sources Packages/ExperiencesRound03/PolarWaveglass/Core` |
| `core-27`, `core-26` | `python3 scripts/xcodebuild_package.py --package Packages/ExperiencesRound03 --scheme ExperiencesRound03-Package --destination sim-27.2` (then `sim-26.5`) `--action test --only-testing PolarWaveglassCoreTests --result-name r03g0903-core-27` (`-26`) |
| `sim-27`, `sim-26` | `python3 scripts/xcodebuild_package.py --package Packages/VisualCore --scheme VisualCore-Package --destination sim-27.2` (then `sim-26.5`) `--action test --only-testing VisualCoreSimulationTests --result-name r03g0903-sim-27` (`-26`) |
| `ci-mirror-b` | `swift test --package-path Packages/ExperiencesRound03 --filter 'HarmonicHelix\|PrismSymphony\|RippleClockwork\|PhasePrism\|PolarWaveglass'` |
| `baseline-host` | `swift test --package-path Packages/VisualCore` |
| `reference-1` | `python3 scripts/release_check.py --only reference-engine-xcframework reference-build-projectm-ios-sim reference-clean` |
| `reference-2` | `python3 scripts/release_check.py --only reference-test-anglerendering-ios27 reference-test-anglerendering-ios26 projectm-reference-ios27 projectm-reference-ios26` |
| `script-tests` | `python3 scripts/test_scripts.py` (alone; no run-check or tick meanwhile) |
| `docs` | `python3 scripts/validate_docs.py` |
| `catalog` | `python3 scripts/build_catalog.py --check` (last, before seal and record) |

Half a of the round-three CI job (`BesselFountain|GradientLocksmith|ColorAlchemySpires|HarmonicArchipelago`) is not
touched unless agent E's optional adoption is admitted; then `ci-mirror-a` and `host-adopt` (those two core suites)
and their `manifest-<game>` checks are added.

- **Fixtures:** recipes in code; the standard seed; a test-only small manifest for refusals and exhaustion; the three
  spec counterexamples as fixed levels with their numbers from the spec (base 100 each). No placeholder levels. Pins
  follow the "RECORD" rule (pin after the writing run and two agreeing host runs).
- **References:** the solver and an independent certificate re-check on all 100 levels; an in-test brute force over
  `PolarWaveglassRim.setting(_:values:)` with `physicalJudge` and `PuzzleValidator.certify` on the levels of at most
  4,096 settings; resource byte equality with a fresh compile, one band per test case.
- **Resource bootstrap:** until the first compile the resource holds `{}` in the working tree only (as R03-G08-03
  T-008); the `Package.swift` entry is committed together with the generated file.
- **Simulator matrix:** `sim-27.2` and `sim-26.5` by runtime name, package tests only; the resource is loaded from
  `Bundle.module` and its digest equals the pin on both.
- **Device automation prepared but disabled:** none for this feature (pure logic; no device row, no
  `[device]` task). The later device campaign after ImplementationLock-100 needs nothing from it.
- **Type-check:** the new test files are scanned with `-warn-long-expression-type-checking` before pushing (loops, not
  nested literals; memory note on CI type-check time).

## Rollback

Revert the commits. The Polar Waveglass change is additive; the shared lift is new; the Phase Prism adoption is
proven by its unchanged resource, digest pin and package-manifest curriculum digest, and reverts on its own.

## Parallel work and ownership

- **The lead:** `Package.swift`, the Phase Prism adoption (two forwarding bodies), the probe test, the generated
  resource, tuning of the standard manifest's attempt limits after the first compile, the API baseline, the package
  manifest of Phase Prism, the READMEs and documents, every run, pin, tick and commit.
- **Agent A:** `CurriculumDraw.swift` and `CurriculumDrawTests.swift` (contract curriculum-draw.md).
- **Agent B:** `PolarWaveglassCompiler.swift` and `PolarWaveglassCompilerTests.swift` (generation, twin rules,
  repair, acceptance, geometry key, ideas, compile, the three counterexamples).
- **Agent C:** `PolarWaveglassCurriculum.swift` (ideas, recipe, band shape, manifest with the standard shapes, entry,
  error, catalog, digest, encoding, decode, load) and `PolarWaveglassCurriculumTests.swift`.
- **Agent D:** `PolarWaveglassCurriculum+Authored.swift`: the 10 authored recipes (`standardAuthored`), each checked
  on the lead's Python model of the rim (`.autonomy/private/lead-scripts/g0903/pw_model.py`, which reproduces the
  R03-G09-01/02 fixtures) for one solving setting, a contrast and moves 1 … 60; the Swift tests are the evidence.
- **Agent E (optional):** the competitor-pick adoption in Gradient Locksmith and Bessel Fountain (research D7), only
  if `/speckit-analyze` admits it; otherwise not started.

One writer per file; agents draft in scratchpad copies against the contracts, never build, test, commit or push; the
lead retests every draft before a task is ticked. Model files: `PhasePrismCompiler.swift`,
`PhasePrismCurriculum.swift` and their tests (R03-G08-03).

## Pre-mortem (wave mathematics as it bears on a compiler)

| Risk | What catches it |
|---|---|
| Two lenses of one petal count trade amplitude and twist with an identical rim (twists 12 apart, amplitudes 3, 1 against 4, 2), so no gate or shard separates them | Target petals are drawn distinct (research D2); a twin among other settings is found by the whole-space count and rejected as `ambiguous` when no separator exists |
| Two lenses can swap their values (counterexample 1): 2 solutions with identical radii | The swap rule refuses the draft; the compiler test reproduces both forms (fixed twists, 2 twist dials) |
| An even petal count at an odd twist gives equal neighbours, a plateau, not a strict crest; a flat rim has no crest | Gates are the target's strict crests; 0 or more than 12 crests redraws |
| A neighbouring twist or amplitude stays inside a generous window (counterexample 2) | The repair narrows the lowest differing gate's window; the test replays the 4 rounds from w = 16 to 146 … 159 |
| A mirror-symmetric gate set admits the reflected twist (counterexample 3) | Windows cannot separate it; the repair adds the sector-0 shard 164 … 169 |
| Even-petal-only rims repeat every 12 spokes, so a rotated copy of a level looks new | The geometry key takes the smallest image over the reflection and the admitted rotations (research D5) |
| A rotation admitted for a lens whose petal dial changes p · k | The admission rule checks p · k mod 24 for every allowed petal count; a wrongly admitted rotation could only merge keys (an extra `duplicate`), never accept a bad level; a test pins both cases |
| Rims too similar to tell apart at a glance (a later rendering concern) | Out of scope here: uniqueness is exact on integers; R03-G09-04/05 own the visual separation |
| A generated level uses an idea before its band teaches it (band 1 petal dial) | The band shape lists its dial kinds (band 1: amplitude and twist); `untaught` rejects any fault |
| The lifted start draw changes Phase Prism's draw order | Phase Prism's byte-equality and pinned-digest tests (`phase-prism-unchanged`) and its probe test |
| Band 5 exceeds the 30 s test class limit | One band per test case; the space is at most 5,184 settings; the probe measures before the full compile |

## Complexity Tracking

No constitution violation; nothing to justify.

## Analyze decisions (2026-12-11)

- `host-core` may be split by `--filter` into `host-core-a` (`PolarWaveglassCompilerTests|PolarWaveglassProbeTests`)
  and `host-core-b` (`PolarWaveglassCurriculumTests` and the R03-G09-01/02 suites) when one run nears 540 s.
- `compile` = the concatenation of its 5 `compileBand` calls is proven on a test-only manifest of five small shapes
  (one lens each), so the standard band 5 is compiled once per process only.
- The standard manifest seed is chosen by agent C at T-R03G0903-015 and frozen when the digest is pinned
  (T-R03G0903-028).
- Agent E is not admitted: adopting `CurriculumDraw.competitor` in Gradient Locksmith and Bessel Fountain would
  change two other games' compiler sources and package manifests outside this feature; their copies stay, recorded
  in research C4 for a later reuse feature.
