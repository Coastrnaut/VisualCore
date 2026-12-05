# Implementation Plan: R03-G06-03 — Gradient Locksmith: procedural level compiler and authored curriculum

**Branch**: `r03-g06-03-procedural-level-compiler-and-autho` (spec directory only; work on `main`) |
**Date**: 2026-12-05 | **Spec**: [spec.md](spec.md)

## Summary

This feature adds:

- **`CurriculumDocument` (VisualCoreSimulation, shared).** The stored-catalog envelope copied in five games (spec
  clarification 5, second-pass clarification 3, research D1): schema, id, seed, entries, rejections and digest, with
  encoding through the caller's encoder plus one LF and a checked decoding that returns a `Result`. Harmonic Helix,
  Ripple Clockwork, Prism Symphony, Harmonic Archipelago and Color Alchemy Spires adopt it with their stored curricula
  byte-identical.
- **`GradientLocksmithCompiler` (GradientLocksmithCore).** It turns a recipe (sectors, paintings, kinds, drivers,
  signs, a hidden target, pins, a start) into an exact level, generates recipes constructively from a seeded random
  source within a band shape (research D2), repairs extra opening settings with a pin the first competitor breaks
  (research D3), and accepts a level only when the R03-G06-02 solver proves it opens with exactly one setting and a
  certificate, within the band's turn range and budget, with a contrast and a verifying witness. Bands are filled by
  the existing `CurriculumBandFiller`.
- **`GradientLocksmithCurriculum` (GradientLocksmithCore).** The manifest (id, seed, 5 band shapes, 10 authored
  recipes), the catalog of 100 entries with its digest, and the stored JSON resource the app loads and verifies.

The design mirrors R03-G05-03 (Color Alchemy Spires), which passed on 2026-12-04. No change to the R03-G06-01/02
files.

## Technical Context

- **Language/Version:** Swift 6 (strict concurrency; pure value types, `Sendable`).
- **Dependencies:** R03-G06-01/02 Core (`GradientLocksmithLevel`, `LockWheel`, `LockPin`, `GradientLocksmithLock`
  `shown`/`judge`/`prefixOffsets`, `GradientLocksmithPuzzle.isBoard`, `GradientLocksmithSolver`,
  `GradientLocksmithReplay`); VisualCoreSimulation (`SeededRandom`, `SeedDerivation`, `CurriculumBandFiller`,
  `StoredJSONValue`, `PuzzleValidator`, `LevelVarietyPlanner`, `ProductRefutation`, `CurriculumText`,
  `CanonicalJSON`); VisualCoreMath (`StableHash`, `HueStep`, `RingTurns`). No new package dependency.
- **Storage:** one bundled resource, `GradientLocksmith/Core/Resources/GradientLocksmithCurriculum.json` (schema 1).
- **Host testing:** `swift test --package-path Packages/ExperiencesRound03 --filter GradientLocksmithCoreTests`;
  `swift test --package-path Packages/VisualCore --filter VisualCoreSimulationTests`; adoptions with `--filter
  HarmonicHelixCoreTests`, `RippleClockworkCoreTests`, `PrismSymphonyCoreTests`, `HarmonicArchipelagoCoreTests`,
  `ColorAlchemySpiresCoreTests`.
- **Simulator testing:** `scripts/xcodebuild_package.py --package Packages/ExperiencesRound03 --scheme
  ExperiencesRound03-Package --destination sim-27.2|sim-26.5 --action test --only-testing GradientLocksmithCoreTests`,
  and `--package Packages/VisualCore --scheme VisualCore-Package --only-testing VisualCoreSimulationTests`.
- **XcodeGen target links:** none; the app links `GradientLocksmithCore` at the integration gate X-R03-G06.
- **Target platforms:** iOS 26+, macOS 15 host.
- **Performance goals:** measured, not asserted on CI. The planning probe (research D6) solved 300 rough locks of the
  band shapes in 0.19 s on the host (median work 6 … 37 nodes, largest certificate 201 entries). A full compile is
  expected well under 30 s; each test class stays under 30 s by compiling one band per test case; loading the
  resource well under 1 s.
- **Memory budget:** the resource under 1 MB (100 levels of at most about 2 KB each plus witnesses); one decoded
  catalog in memory. Certificates are not stored (the tests recompute them).
- **Constraints:** deterministic; no clock, no system random source; integers only; no change to existing behaviour.
- **Scale/Scope:** 1 new shared source file and 1 new shared test file; 2 new game source files, 1 resource, 3 game
  test files (one the probe); five games' curricula forwarding to the shared envelope; a Package.swift resources
  entry.

## Constitution Check

| Principle | Check | Result |
|---|---|---|
| I One app | Game core module inside the shared package; no target, bundle id or scheme. | PASS |
| II Launch scope, no placeholders | A real compiler; every level proven by the solver and its certificate. | PASS |
| III Money | Unaffected; premium via the shared controller. | PASS |
| IV Visuals are code | No rendering; R03-G06-04 renders these levels from code. | PASS |
| V Implementation before devices | No device items; no device automation. | PASS |
| VI Owner-only actions | None. | PASS |
| IX Evidence | Witness replay, certificate re-check, brute force and certify on the small levels, digest on 3 platforms, resource byte equality, the five earlier resources unchanged. | PASS |
| X Completed work stays | R03-G06-01/02 files unchanged; earlier games' pins and resources unchanged. | PASS |
| XII Boundaries | No ProjectM type; public Apple APIs only (`Bundle.module`, `JSONEncoder`, `JSONDecoder`). | PASS |
| XIII Reuse | The shared band filler, stored JSON value, curriculum text and variety planner reused; the envelope lifted and used by six games. | PASS |

Post-design re-check: unchanged (pass).

## Architecture

```text
LockCurriculumManifest.standard (id "gradient-locksmith", seed, 5 LockBandShape, 10 LockRecipe)
  └─ GradientLocksmithCompiler.compile(manifest)
       per band b: authored recipes (2) → level(from:id:budget:) → accept(...) or throw .recipe
                   generated (18): CurriculumBandFiller.fill(band, perBand 20, authored 2, attempts, seed, seen) {
                       recipe = generate(shape, &random) ?? reject "noCandidate"           (research D2)
                       level  = level(from: recipe, id: "gl-key", budget: 60) ?? reject "invalidLevel"
                       up to 3 rounds: solve → >1 opening → repair(recipe, competitor)      (research D3)
                       accept(level, target, shape.moves, slack) → rejection | witness
                       ideas ⊄ introduced by band b → reject "untaught"
                       fingerprint or geometry key in seen → reject "duplicate"
                   } → sorted by (turns, fingerprint); ids gl-001 …; rebuilt with final id and budget
       entries + LevelVarietyPlanner.planCurriculum → LockCurriculum (digest via CurriculumText.catalogDigest)
  LockCurriculum.encoded() ⇄ CurriculumDocument ⇄ Resources/GradientLocksmithCurriculum.json ⇄ load() (schema, digest)
accept: judge(target) opens? (targetFails) → solve(level, budget 1,000,000) → solved? (trivial, unsolvable,
        undecided) → certificate? (uncertified) → openingSettings == 1? (ambiguous) → witness target? (targetFails)
        → turns in band range? (outOfBand) → turns + slack ≤ 60? (overBudget) → contrast? (noContrast)
        → GradientLocksmithReplay.verify on the level with its final budget? (unverified)
```

Package graph: unchanged (`GradientLocksmithCore` → VisualCoreMath, VisualCoreSimulation). `Package.swift` gains
`resources: [.copy("Resources/GradientLocksmithCurriculum.json")]` for `GradientLocksmithCore`.

Context lifecycle: none (no GL). CPU renderer isolation: the compiler reads only the lock rules, the solver and the
replay; later renderer features portray its levels. Swift/GLSL boundary: none in this feature.

## Project Structure

```text
Packages/VisualCore/Sources/VisualCoreSimulation/CurriculumDocument.swift                        new (agent A)
Packages/VisualCore/Tests/VisualCoreSimulationTests/CurriculumDocumentTests.swift                new (agent A)
Packages/ExperiencesRound03/Package.swift                                                        modify (lead)
Packages/ExperiencesRound03/{HarmonicHelix,RippleClockwork}/Core/*Curriculum.swift               modify (agent D)
Packages/ExperiencesRound03/{PrismSymphony,HarmonicArchipelago,ColorAlchemySpires}/Core/*Curriculum.swift
                                                                                                 modify (agent E)
Packages/ExperiencesRound03/GradientLocksmith/Core/GradientLocksmithCompiler.swift               new (agent B)
Packages/ExperiencesRound03/GradientLocksmith/Core/GradientLocksmithCurriculum.swift             new (agent C)
Packages/ExperiencesRound03/GradientLocksmith/Core/Resources/GradientLocksmithCurriculum.json    new (lead, generated)
Packages/ExperiencesRound03/GradientLocksmith/CoreTests/GradientLocksmithCompilerTests.swift     new (agent B)
Packages/ExperiencesRound03/GradientLocksmith/CoreTests/GradientLocksmithCurriculumTests.swift   new (agent C)
Packages/ExperiencesRound03/GradientLocksmith/CoreTests/GradientLocksmithProbeTests.swift        new (lead, planning)
docs/api/visualcore-public-api.txt, Packages/VisualCore/README.md, README.md, docs/automatedtesting.md,
docs/apps/<game>/package-manifest.json of the adopting games                                     lead
```

Interfaces: [contracts/curriculum.md](contracts/curriculum.md). Data: [data-model.md](data-model.md).

## Fail-closed paths and numeric stability

- **Recipes:** every derived value (offsets, hues, kinds, drivers, signs, pins) is an integer within the level
  ranges; the level initializer validates it, and a refused recipe is `invalidLevel` (generated) or
  `.recipe(index:reason:)` (authored).
- **Targets:** every seam place of the target shows two different hues by construction (research D2 step 3) and the
  pins take the target's δ; the target is then judged (`targetFails` otherwise) and must equal the witness target, so
  no fault of the generator can admit a level that opens elsewhere.
- **Uniqueness:** accepted only with a certificate and an opening count of 1; the tests re-check every certificate
  with `GradientLocksmithReplay.verifyCertificate`. Hue wrap-around (δ sums past 12) and free outer seams (spec
  counterexample 1) are counted by the whole-space search and repaired or rejected.
- **Search:** solver work budget 1,000,000 per candidate; at most 3 repairs per candidate; attempts per level bounded
  by the shape (≤ 10,000); at most 8 draws per painting and 64 start draws.
- **Catalog:** fewer than 100 accepted levels throws `.exhausted(band:level:rejections:)`; a resource with another
  schema or a wrong digest is refused by `load`.
- **Adoptions:** each earlier game's resource is recompiled or re-decoded in its existing byte-equality and pinned
  digest tests; any change fails them.

## Tests and commands

- **Run-checks:** `probe`, `host-sim` (the shared document), `api`, `host-adopt` (the five earlier core suites),
  `host-core` (repeated `-r2` …), `core-27`, `core-26`, `sim-27`, `sim-26`, `adopt-27`, `ci-local`,
  `baseline-host`, `documented-api`, `manifest-<game>` for the adopting games, `reference-1`, `reference-2`,
  `script-tests`, `docs`, `catalog` (last).
- **Fixtures:** recipes in code; the seed fixed (`LockCurriculumManifest.standard.seed`); a test-only small manifest
  for refusal and exhaustion cases. No placeholder levels. Pinned values follow the "RECORD" rule (pin after two
  agreeing host runs).
- **References:** the solver and an independent certificate re-check on all 100; an in-test brute force with the
  public judgement and `PuzzleValidator.certify` on the levels of at most 4,096 free settings; resource byte equality
  with a fresh compile, one band per test case.
- **Simulator matrix:** iOS 27.2 and 26.5 simulators, package tests only; the resource is loaded from `Bundle.module`.
- **Device automation prepared but disabled:** none for this feature (pure logic).

## Rollback

Revert the commits. The game change is additive; the adoptions are proven by unchanged resources and pins.

## Parallel work and ownership

- **The lead:** Package.swift, the probe, the generated resource, tuning of the standard manifest's attempt limits
  after the first compile, the API baseline, the package manifests, the READMEs and documents, every run, pin, tick
  and commit.
- **Agent A:** `CurriculumDocument.swift` and `CurriculumDocumentTests.swift` (including a fixture taken byte for
  byte from today's encoding shape).
- **Agent B:** `GradientLocksmithCompiler.swift` and `GradientLocksmithCompilerTests.swift`.
- **Agent C:** `GradientLocksmithCurriculum.swift` (types, standard manifest, 10 authored recipes, encoding, digest,
  load) and `GradientLocksmithCurriculumTests.swift`.
- **Agent D:** the Harmonic Helix and Ripple Clockwork curriculum files (envelope adoption only).
- **Agent E:** the Prism Symphony, Harmonic Archipelago and Color Alchemy Spires curriculum files (envelope adoption
  only).

One writer per file; agents draft in scratchpad copies against the contract, never build or commit. Model files: the
Color Alchemy Spires compiler and curriculum of R03-G05-03.

## Pre-mortem (chromatic logic)

| Risk | What catches it |
|---|---|
| An outer free wheel with no pin on its seams stops anywhere, so most locks open several ways | The whole-space count finds it; the repair pins a place the competitor breaks (research D3); `ambiguous` counted |
| Hue wrap-around (two δ steps summing past 12) lets a wrong turn show the right difference | The judgement works on the hue ring; the certificate counts every setting |
| A rotated or repainted twin enters the catalog | The geometry key over S rotations × 12 hue shifts (spec clarification 4) |
| A generated level uses an idea before its band teaches it | Every producible idea is introduced in its band or earlier; `untaught` rejects a fault |
| Gear chains make the start drift from the target in a way the band range does not show | Turns are the witness's, not the drawn ones; `outOfBand` rejects |
| The lifted envelope changes an earlier catalog | Each earlier game's byte-equality and pinned digest tests run after adoption (`host-adopt`) |

## Complexity Tracking

None.

## Analysis amendments (`/speckit-analyze`, 2026-12-05)

Checked against the source: the five envelopes (`Probe`, `StoredCurriculum`, `<Game>Level.encoder`, seed round
trip), `LockReason`'s two cases, `CurriculumCandidate.key` and the filler's `seen`, `GradientLocksmithReplay.actions`
(turns then `commit(control: "commit")`), `PuzzleValidator.certify` as the R03-G06-02 tests use it, and that Gradient
Locksmith has no package manifest yet. No blocker; coverage 12/12 FR and 8/8 SC.

- **A1 (research D5).** The stored contrast is `{move: [wheel, direction], reason: text}` with the judgement digest's
  text, `pin.<seam>.<spoke>` or `conflict.<seam>.<spoke>`; an internal parse maps any other text to `resource`.
- **A2 (contract §Compiler).** The band filler only grows `seen`; the candidate closure rejects `duplicate` itself
  when the candidate's fingerprint or geometry key is in `seen`.
- **A3 (spec §Proposed files).** The planning probe `GradientLocksmithProbeTests.swift` is listed.
- **A4 (T-R03G0603-012).** The witness is played through `GradientLocksmithReplay.actions(for:)`.
- **A5 (research D5).** An entry stores `level` as the `StoredJSONValue` of `canonicalData()` (as Color Alchemy
  Spires), `target` as the offsets array and `turns` as `[wheel, direction]` rows; decode rebuilds the level through
  `GradientLocksmithLevel.decode` of the value's canonical bytes.
