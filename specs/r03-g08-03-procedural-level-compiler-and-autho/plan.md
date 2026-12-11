# Implementation Plan: R03-G08-03 — Phase Prism: procedural level compiler and authored curriculum

**Branch**: `r03-g08-03-procedural-level-compiler-and-autho` (spec directory only; work on `main`) |
**Date**: 2026-12-10 | **Spec**: [spec.md](spec.md)

## Summary

This feature adds:

- **`CurriculumAcceptance` (VisualCoreSimulation, shared).** The acceptance verdict that the round-three compilers
  repeat after the solve (spec clarification 5, second session; research D1): from a game-free summary of the solver's
  answer, the band's move range and slack and the largest budget, and a replay closure, it returns nil or the first
  `CurriculumRejection` in the fixed order trivial, unsolvable, undecided, uncertified, ambiguous, targetFails,
  outOfBand, overBudget, noContrast, unverified. Color Alchemy Spires, Harmonic Archipelago, Prism Symphony, Gradient
  Locksmith and Bessel Fountain adopt it with their stored curricula byte-identical.
- **`PhasePrismCompiler` (PhasePrismCore).** It turns a recipe (lanes, layers, chambers, packets with allowed lists,
  target and start phases and harmonics, beads, traps) into an exact level, generates recipes constructively from a
  seeded random source within a band shape under the twin exclusion (research D2), repairs extra solving settings
  with a bead or trap the first competitor misses (research D3), and accepts a level only when the R03-G08-02 solver
  proves it with exactly one solving setting and a certificate, within the band's move range and budget, with a
  contrast and a verifying witness.
- **`PhasePrismCurriculum` (PhasePrismCore).** The manifest (id, seed, 5 band shapes, 10 authored recipes), the
  catalog of 100 entries with its digest, and the stored JSON resource the app loads and verifies.

The design mirrors R03-G07-03 (Bessel Fountain), which passed on 2026-12-06. No change to the R03-G08-01/02 files.

## Technical Context

- **Language/Version:** Swift 6 (strict concurrency; pure value types, `Sendable`).
- **Dependencies:** R03-G08-01/02 Core (`PhasePrismLevel`, `PrismChamber`, `PrismPacket`, `PrismFacet`,
  `PrismSetting`, `PhasePrismCrystal` `readout`/`judge`/`physicalJudge`/`variables`/`domain`/`setting`/`dialSteps`,
  `PhasePrismPuzzle.isBoard`, `PhasePrismSolver.solve`, `PhasePrismReplay`); VisualCoreSimulation (`SeededRandom`,
  `SeedDerivation`, `CurriculumBandAssembly`, `CurriculumBandFiller`, `CurriculumCandidate`, `CurriculumRejection`,
  `CurriculumFillFailure`, `StoredJSONValue`, `PuzzleValidator`, `LevelVarietyPlanner`, `ProductRefutation`,
  `CurriculumText`, `CurriculumDocument`, `CanonicalJSON`); VisualCoreMath (`StableHash`, `RingTurns`, `OpticsReadout`).
  No new package dependency.
- **Storage:** one bundled resource, `PhasePrism/Core/Resources/PhasePrismCurriculum.json` (schema 1).
- **Host testing:** `swift test --package-path Packages/ExperiencesRound03 --filter PhasePrismCoreTests`;
  `swift test --package-path Packages/VisualCore --filter CurriculumAcceptanceTests`; adoptions with `--filter
  'ColorAlchemySpiresCoreTests|HarmonicArchipelagoCoreTests|PrismSymphonyCoreTests|GradientLocksmithCoreTests|
  BesselFountainCoreTests'`.
- **Simulator testing:** `scripts/xcodebuild_package.py --package Packages/ExperiencesRound03 --scheme
  ExperiencesRound03-Package --destination sim-27.2|sim-26.5 --action test --only-testing PhasePrismCoreTests`, and
  `--package Packages/VisualCore --scheme VisualCore-Package --only-testing VisualCoreSimulationTests`.
- **XcodeGen target links:** none; the app links `PhasePrismCore` at the integration gate X-R03-G08.
- **Target platforms:** iOS 26+, macOS 15 host.
- **Performance goals:** measured, not asserted on CI. The planning probe (research D6, a model of the committed light
  rule) needed at most 16,385 search nodes and a certificate of 12,288 entries for a band-5 draft, and filled 30
  drafts of each band; the Swift figures come from the first compile (Tuning). Each test class stays under 30 s by
  compiling one band per test case; loading the resource well under 1 s.
- **Memory budget:** the resource under 1 MB (100 levels of at most about 2 KB each plus witnesses); one decoded
  catalog in memory. Certificates are not stored (the tests recompute them); one certificate of at most 65,536
  entries lives during one acceptance.
- **Constraints:** deterministic; no clock, no system random source; integers only; no change to existing behaviour.
- **Scale/Scope:** 1 new shared source file and 1 new shared test file; 2 new game source files, 1 resource, 3 game
  test files (one the probe); five compilers forwarding to the shared verdict; a Package.swift resources entry.

## Constitution Check

| Principle | Check | Result |
|---|---|---|
| I One app | Game core module inside the shared package; no target, bundle id or scheme. | PASS |
| II Launch scope, no placeholders | A real compiler; every level proven by the solver and its certificate. | PASS |
| III Money | Unaffected; premium via the shared controller. | PASS |
| IV Visuals are code | No rendering; R03-G08-04 renders these levels from code. | PASS |
| V Implementation before devices | No device items; no device automation. | PASS |
| VI Owner-only actions | None. | PASS |
| IX Evidence | Witness replay, certificate re-check, brute force and certify on the small levels, digest on 3 platforms, resource byte equality, the five earlier resources unchanged. | PASS |
| X Completed work stays | R03-G08-01/02 files unchanged; earlier games' pins and resources unchanged. | PASS |
| XII Boundaries | No ProjectM type; public Apple APIs only (`Bundle.module`, `JSONEncoder`, `JSONDecoder`). | PASS |
| XIII Reuse | The shared band assembly, filler, document, stored JSON value, curriculum text, optics readout and variety planner reused; the acceptance verdict lifted and used by six games. | PASS |

Post-design re-check: unchanged (pass).

## Architecture

```text
PrismCurriculumManifest.standard (id "phase-prism", seed, 5 PrismBandShape, 10 PrismRecipe)
  └─ PhasePrismCompiler.compile(manifest)
       per band b: CurriculumBandAssembly.assemble(band, shapeCount 5, perBand 20, authored 2, attempts, seed,
                     check: authored recipe i → level(from:id:budget:) → accept(...) or throw .recipe
                     candidate: {
                       recipe = generate(shape, &random) ?? reject "noCandidate"     (research D2, twin exclusion)
                       level  = level(from: recipe, id: "pp-key", budget: 60) ?? reject "invalidLevel"
                       while > 1 solving setting: repair(recipe, competitor) (≤ 16 rounds)  (research D3)
                       start  = drawStart(recipe, shape.moves, &random) ?? reject "noCandidate"
                       accept(level, target, shape.moves, slack) → rejection | witness
                       ideas ⊄ introduced by band b → reject "untaught"
                       fingerprint or geometry key in seen → reject "duplicate"
                     })
                   → authored values, then generated sorted by (moves, fingerprint); ids pp-001 …;
                     rebuilt with final id and budget
       entries + LevelVarietyPlanner.planCurriculum → PrismCurriculum (digest via CurriculumText.catalogDigest)
  PrismCurriculum.encoded() ⇄ CurriculumDocument ⇄ Resources/PhasePrismCurriculum.json ⇄ load()
accept: board and judge(target) solved? (targetFails) → solve(level, budget 4,000,000) (invalidLevel on throw)
        → CurriculumAcceptance.verdict(summary, moves range, slack, 60, replays: PhasePrismReplay.verify on the
          level with its final budget)
        verdict order: trivial → unsolvable → undecided → uncertified → ambiguous → targetFails → outOfBand
                       → overBudget → noContrast → unverified
```

Package graph: unchanged (`PhasePrismCore` → VisualCoreMath, VisualCoreSimulation). `Package.swift` gains
`resources: [.copy("Resources/PhasePrismCurriculum.json")]` for `PhasePrismCore`.

Context lifecycle: none (no GL). CPU renderer isolation: the compiler reads only the crystal rules, the solver and
the replay; later renderer features portray its levels. Swift/GLSL boundary: none in this feature.

## Project Structure

```text
Packages/VisualCore/Sources/VisualCoreSimulation/CurriculumAcceptance.swift                      new (agent A)
Packages/VisualCore/Tests/VisualCoreSimulationTests/CurriculumAcceptanceTests.swift              new (agent A)
Packages/ExperiencesRound03/Package.swift                                                        modify (lead)
Packages/ExperiencesRound03/{ColorAlchemySpires,HarmonicArchipelago,PrismSymphony}/Core/*Compiler.swift
                                                                                                 modify (agent D)
Packages/ExperiencesRound03/{GradientLocksmith,BesselFountain}/Core/*Compiler.swift              modify (agent E)
Packages/ExperiencesRound03/PhasePrism/Core/PhasePrismCompiler.swift                             new (agent B)
Packages/ExperiencesRound03/PhasePrism/Core/PhasePrismCurriculum.swift                           new (agent C)
Packages/ExperiencesRound03/PhasePrism/Core/Resources/PhasePrismCurriculum.json                  new (lead, generated)
Packages/ExperiencesRound03/PhasePrism/CoreTests/PhasePrismCompilerTests.swift                   new (agent B)
Packages/ExperiencesRound03/PhasePrism/CoreTests/PhasePrismCurriculumTests.swift                 new (agent C)
Packages/ExperiencesRound03/PhasePrism/CoreTests/PhasePrismProbeTests.swift                      new (lead)
docs/api/visualcore-public-api.txt, Packages/VisualCore/README.md, README.md, docs/automatedtesting.md,
docs/apps/<game>/package-manifest.json of the adopting games                                     lead
```

Interfaces: [contracts/curriculum.md](contracts/curriculum.md). Data: [data-model.md](data-model.md).

## Fail-closed paths and numeric stability

- **Recipes:** every derived value (lanes, layers, chambers, arms, phases, packets, allowed lists, beads, traps) is
  an integer within the level ranges; the level initializer validates it, and a refused recipe is `invalidLevel`
  (generated) or `.recipe(index:reason:)` (authored).
- **Targets:** beads are full and traps dark at the target by construction (research D2); the target is then judged
  (`targetFails` otherwise) and must equal the witness target, so no generator fault can admit a level that solves
  elsewhere. Intensities are exact integers over 4^k (k ≤ 8, so at most 65,536); no floating point.
- **Uniqueness:** accepted only with a certificate and a solution count of 1; the tests re-check every certificate
  with `PhasePrismReplay.verifyCertificate`. Stacked dials, dark dials, dials below every judged facet and harmonic
  dials without a fixed odd-arm chamber are never drawn (research D2); the repair rejects any other twin it cannot
  separate as `ambiguous`.
- **Search:** solver work budget 4,000,000 per candidate; at most 16 repair rounds per candidate; attempts per level
  bounded by the shape (≤ 10,000); at most 64 crystal draws and 64 start draws.
- **Catalog:** fewer than 100 accepted levels throws `.exhausted(band:level:rejections:)`; a resource with another
  schema or a wrong digest is refused by `load`.
- **Adoptions:** each earlier game's resource is recompiled in its existing byte-equality and pinned digest tests;
  any change fails them.

## Tests and commands

- **Run-checks:** `probe`, `host-sim` (the shared verdict), `api`, `host-adopt` (the five earlier core suites),
  `host-core` (repeated `-r2` …), `core-27`, `core-26`, `sim-27`, `sim-26`, `ci-mirror-a`, `ci-mirror-b`,
  `baseline-host`,
  `documented-api`, `manifest-<game>` for the adopting games, `reference-1`, `reference-2`,
  `script-tests`, `docs`, `catalog` (last).
- **Fixtures:** recipes in code; the seed fixed (`PrismCurriculumManifest.standard.seed`); a test-only small manifest
  for refusal and exhaustion cases; the three spec counterexamples as fixed crystals. No placeholder levels. Pinned
  values follow the "RECORD" rule (pin after two agreeing host runs).
- **References:** the solver and an independent certificate re-check on all 100; an in-test brute force with the
  public judgement and `PuzzleValidator.certify` on the levels of at most 4,096 settings; resource byte equality with
  a fresh compile, one band per test case.
- **Simulator matrix:** iOS 27.2 and 26.5 simulators, package tests only; the resource is loaded from `Bundle.module`.
- **Device automation prepared but disabled:** none for this feature (pure logic).

## Rollback

Revert the commits. The game change is additive; the adoptions are proven by unchanged resources and pins.

## Parallel work and ownership

- **The lead:** Package.swift, the probe test, the generated resource, tuning of the standard manifest's attempt
  limits after the first compile, the API baseline, the package manifests, the READMEs and documents, every run, pin,
  tick and commit.
- **Agent A:** `CurriculumAcceptance.swift` and `CurriculumAcceptanceTests.swift`.
- **Agent B:** `PhasePrismCompiler.swift` and `PhasePrismCompilerTests.swift`.
- **Agent C:** `PhasePrismCurriculum.swift` (types, standard manifest, 10 authored recipes, encoding, digest, load)
  and `PhasePrismCurriculumTests.swift`.
- **Agent D:** the Color Alchemy Spires, Harmonic Archipelago and Prism Symphony compilers (verdict adoption only).
- **Agent E:** the Gradient Locksmith and Bessel Fountain compilers (verdict adoption only).

One writer per file; agents draft in scratchpad copies against the contract, never build or commit. Model files: the
Bessel Fountain compiler and curriculum of R03-G07-03. Agent C may check authored recipes on the lead's Python model
of the light rule (`.autonomy/private/lead-scripts/pp_model.py`), which agreed with the Swift solver on the 24
R03-G08-02 fixtures; the Swift tests are the evidence.

## Pre-mortem (wave mathematics)

| Risk | What catches it |
|---|---|
| Two chambers stacked on one lane pair act only through the sum of their phases, so a crystal solves several ways no facet can tell apart | The generator never stacks adjustable chambers (research D2); the whole-space count finds any left and the repair rejects them as `ambiguous` |
| A harmonic change is cancelled by adjustable dials (seen phase h · arm + dial), so a harmonic dial has a twin | A harmonic dial needs a fixed odd-arm chamber in its light (research D2) |
| Phases 1 and 3 give equal intensities after one split, so a competitor differs only in phase, not in light | Only later interference shows it; the repair adds the first differing full or dark facet, and rejects the candidate when none exists |
| A generated crystal uses an idea before its band teaches it | Every producible idea is introduced in its band or earlier; `untaught` rejects a fault |
| A band-5 space grows past what a short test can certify | Band 5 narrowed to 4–5 adjustable chambers (research D6); certificates are bounded by 65,536 and `uncertified` rejects more |
| The lifted verdict changes an earlier catalog | Each earlier game's byte-equality and pinned digest tests run after adoption (`host-adopt`) |

## Analysis amendments (`/speckit-analyze`, 2026-12-10)

- **A1 (run-check names):** the plan named one `ci-mirror` check; tasks T-017 runs the two round-three CI halves
  separately. The plan now names `ci-mirror-a` and `ci-mirror-b` (filters as in `.github/workflows/ci.yml`: half a
  `BesselFountain|GradientLocksmith|ColorAlchemySpires|HarmonicArchipelago`, half b
  `HarmonicHelix|PrismSymphony|RippleClockwork|PhasePrism`).
- **A2 (package manifests):** `docs/apps/` has no Phase Prism manifest yet (it is written at the experience gate,
  as Bessel Fountain's was); the plan no longer lists one. The five adopting games' manifests exist and are rewritten
  in T-007.
- **A3 (probe timing):** the planning probe ran on the model (research D6); the Swift probe test calls the compiler
  and therefore runs after it (T-011). The spec's file list now says so.

## Complexity Tracking

No constitution violation; nothing to justify.
