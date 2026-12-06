# Implementation Plan: R03-G07-03 — Bessel Fountain: procedural level compiler and authored curriculum

**Branch**: `r03-g07-03-procedural-level-compiler-and-autho` (spec directory only; work on `main`) |
**Date**: 2026-12-06 | **Spec**: [spec.md](spec.md)

## Summary

This feature adds:

- **`CurriculumBandAssembly` (VisualCoreSimulation, shared).** The band assembly copied in five compilers (spec
  clarification 5, second-pass clarification 3, research D1): band index and authored-count refusals, the band's
  authored recipes checked in order against one `seen` set, then `CurriculumBandFiller`, returning the authored values
  followed by the generated ones and the rejection totals. Gradient Locksmith, Color Alchemy Spires, Harmonic
  Archipelago, Prism Symphony and Ripple Clockwork adopt it with their stored curricula byte-identical.
- **`BesselFountainCompiler` (BesselFountainCore).** It turns a recipe (rings, limit, pump, slots with kinds, modes,
  target and start terms, crowns, lids) into an exact level, generates recipes constructively from a seeded random
  source within a band shape (research D2), repairs extra raising settings with a crown the first competitor misses
  (research D3), and accepts a level only when the R03-G07-02 solver proves it rises with exactly one setting and a
  certificate, within the band's step range and budget, with a contrast and a verifying witness.
- **`BesselFountainCurriculum` (BesselFountainCore).** The manifest (id, seed, 5 band shapes, 10 authored recipes),
  the catalog of 100 entries with its digest, and the stored JSON resource the app loads and verifies.

The design mirrors R03-G06-03 (Gradient Locksmith), which passed on 2026-12-05. No change to the R03-G07-01/02 files.

## Technical Context

- **Language/Version:** Swift 6 (strict concurrency; pure value types, `Sendable`).
- **Dependencies:** R03-G07-01/02 Core (`BesselFountainLevel`, `FountainSlot`, `FountainCrown`, `FountainLid`,
  `SlotKind`, `BesselFountainBasin` `heights`/`judge`/`domain`, `BesselFountainPuzzle.isBoard`, `BesselFountainSolver`
  `solve`/`stepCount`, `BesselFountainReplay`); VisualCoreSimulation (`SeededRandom`, `SeedDerivation`,
  `CurriculumBandFiller`, `CurriculumFillFailure`, `StoredJSONValue`, `PuzzleValidator`, `LevelVarietyPlanner`,
  `ProductRefutation`, `CurriculumText`, `CurriculumDocument`, `CanonicalJSON`); VisualCoreMath (`StableHash`,
  `RingTurns`, `DrumModes`, `DrumTerm`). No new package dependency.
- **Storage:** one bundled resource, `BesselFountain/Core/Resources/BesselFountainCurriculum.json` (schema 1).
- **Host testing:** `swift test --package-path Packages/ExperiencesRound03 --filter BesselFountainCoreTests`;
  `swift test --package-path Packages/VisualCore --filter CurriculumBandAssemblyTests`; adoptions with `--filter
  'GradientLocksmithCoreTests|ColorAlchemySpiresCoreTests|HarmonicArchipelagoCoreTests|PrismSymphonyCoreTests|
  RippleClockworkCoreTests'`.
- **Simulator testing:** `scripts/xcodebuild_package.py --package Packages/ExperiencesRound03 --scheme
  ExperiencesRound03-Package --destination sim-27.2|sim-26.5 --action test --only-testing BesselFountainCoreTests`,
  and `--package Packages/VisualCore --scheme VisualCore-Package --only-testing VisualCoreSimulationTests`.
- **XcodeGen target links:** none; the app links `BesselFountainCore` at the integration gate X-R03-G07.
- **Target platforms:** iOS 26+, macOS 15 host.
- **Performance goals:** measured, not asserted on CI. The planning probe (research D6) solved 300 rough basins of the
  band shapes in 0.19 s on the host (median work 6 … 86 nodes, largest certificate 537 entries). A full compile is
  expected well under 30 s; each test class stays under 30 s by compiling one band per test case; loading the resource
  well under 1 s.
- **Memory budget:** the resource under 1 MB (100 levels of at most about 1.5 KB each plus witnesses); one decoded
  catalog in memory. Certificates are not stored (the tests recompute them).
- **Constraints:** deterministic; no clock, no system random source; integers only; no change to existing behaviour.
- **Scale/Scope:** 1 new shared source file and 1 new shared test file; 2 new game source files, 1 resource, 3 game
  test files (one the probe, already written); five compilers forwarding to the shared assembly; a Package.swift
  resources entry.

## Constitution Check

| Principle | Check | Result |
|---|---|---|
| I One app | Game core module inside the shared package; no target, bundle id or scheme. | PASS |
| II Launch scope, no placeholders | A real compiler; every level proven by the solver and its certificate. | PASS |
| III Money | Unaffected; premium via the shared controller. | PASS |
| IV Visuals are code | No rendering; R03-G07-04 renders these levels from code. | PASS |
| V Implementation before devices | No device items; no device automation. | PASS |
| VI Owner-only actions | None. | PASS |
| IX Evidence | Witness replay, certificate re-check, brute force and certify on the small levels, digest on 3 platforms, resource byte equality, the five earlier resources unchanged. | PASS |
| X Completed work stays | R03-G07-01/02 files unchanged; earlier games' pins and resources unchanged. | PASS |
| XII Boundaries | No ProjectM type; public Apple APIs only (`Bundle.module`, `JSONEncoder`, `JSONDecoder`). | PASS |
| XIII Reuse | The shared band filler, document, stored JSON value, curriculum text and variety planner reused; the band assembly lifted and used by six games. | PASS |

Post-design re-check: unchanged (pass).

## Architecture

```text
FountainCurriculumManifest.standard (id "bessel-fountain", seed, 5 FountainBandShape, 10 FountainRecipe)
  └─ BesselFountainCompiler.compile(manifest)
       per band b: CurriculumBandAssembly.assemble(band, shapeCount 5, perBand 20, authored 2, attempts, seed,
                     check: authored recipe i → level(from:id:budget:) → accept(...) or throw .recipe
                     candidate: {
                       recipe = generate(shape, &random) ?? reject "noCandidate"              (research D2)
                       level  = level(from: recipe, id: "bf-key", budget: 60) ?? reject "invalidLevel"
                       while > 1 raising setting: repair(recipe, competitor) (crown cap)     (research D3)
                       accept(level, target, shape.moves, slack) → rejection | witness
                       ideas ⊄ introduced by band b → reject "untaught"
                       fingerprint or geometry key in seen → reject "duplicate"
                     })
                   → authored values, then generated sorted by (steps, fingerprint); ids bf-001 …;
                     rebuilt with final id and budget
       entries + LevelVarietyPlanner.planCurriculum → FountainCurriculum (digest via CurriculumText.catalogDigest)
  FountainCurriculum.encoded() ⇄ CurriculumDocument ⇄ Resources/BesselFountainCurriculum.json ⇄ load()
accept: judge(target) rises? (targetFails) → solve(level, budget 2,000,000) → solved? (trivial, unsolvable,
        undecided) → certificate? (uncertified) → raisingSettings == 1? (ambiguous) → witness target? (targetFails)
        → steps in band range? (outOfBand) → steps + slack ≤ 60? (overBudget) → contrast? (noContrast)
        → BesselFountainReplay.verify on the level with its final budget? (unverified)
```

Package graph: unchanged (`BesselFountainCore` → VisualCoreMath, VisualCoreSimulation). `Package.swift` gains
`resources: [.copy("Resources/BesselFountainCurriculum.json")]` for `BesselFountainCore`.

Context lifecycle: none (no GL). CPU renderer isolation: the compiler reads only the basin rules, the solver and the
replay; later renderer features portray its levels. Swift/GLSL boundary: none in this feature.

## Project Structure

```text
Packages/VisualCore/Sources/VisualCoreSimulation/CurriculumBandAssembly.swift                    new (agent A)
Packages/VisualCore/Tests/VisualCoreSimulationTests/CurriculumBandAssemblyTests.swift            new (agent A)
Packages/ExperiencesRound03/Package.swift                                                        modify (lead)
Packages/ExperiencesRound03/{GradientLocksmith,ColorAlchemySpires,HarmonicArchipelago}/Core/*Compiler.swift
                                                                                                 modify (agent D)
Packages/ExperiencesRound03/{PrismSymphony,RippleClockwork}/Core/*Compiler.swift                 modify (agent E)
Packages/ExperiencesRound03/RippleClockwork/Core/RippleClockworkCurriculum.swift                 modify (agent E)
Packages/ExperiencesRound03/BesselFountain/Core/BesselFountainCompiler.swift                     new (agent B)
Packages/ExperiencesRound03/BesselFountain/Core/BesselFountainCurriculum.swift                   new (agent C)
Packages/ExperiencesRound03/BesselFountain/Core/Resources/BesselFountainCurriculum.json          new (lead, generated)
Packages/ExperiencesRound03/BesselFountain/CoreTests/BesselFountainCompilerTests.swift           new (agent B)
Packages/ExperiencesRound03/BesselFountain/CoreTests/BesselFountainCurriculumTests.swift         new (agent C)
Packages/ExperiencesRound03/BesselFountain/CoreTests/BesselFountainProbeTests.swift              new (lead, planning)
docs/api/visualcore-public-api.txt, Packages/VisualCore/README.md, README.md, docs/automatedtesting.md,
docs/apps/<game>/package-manifest.json of the adopting games                                     lead
```

Interfaces: [contracts/curriculum.md](contracts/curriculum.md). Data: [data-model.md](data-model.md).

## Fail-closed paths and numeric stability

- **Recipes:** every derived value (kinds, modes, terms, crowns, lids, pump) is an integer within the level ranges;
  the level initializer validates it, and a refused recipe is `invalidLevel` (generated) or `.recipe(index:reason:)`
  (authored).
- **Targets:** every crown window contains the target height and every lid sits above it by construction (research
  D2); the target is then judged (`targetFails` otherwise) and must equal the witness target, so no generator fault
  can admit a level that rises elsewhere. Heights are exact integers (|h| ≤ 12,288); windows and ceilings are clipped
  to that range.
- **Uniqueness:** accepted only with a certificate and a raising count of 1; the tests re-check every certificate
  with `BesselFountainReplay.verifyCertificate`. Twins with the target's profile (a full slot at level 0, two
  adjustable slots sharing a mode) cannot be separated by any crown, so the generator never draws them (research D2
  step 2) and the repair rejects any that remain as `ambiguous`.
- **Search:** solver work budget 2,000,000 per candidate; at most the band's crown maximum of repairs per candidate;
  attempts per level bounded by the shape (≤ 10,000); at most 64 start draws.
- **Catalog:** fewer than 100 accepted levels throws `.exhausted(band:level:rejections:)`; a resource with another
  schema or a wrong digest is refused by `load`.
- **Adoptions:** each earlier game's resource is recompiled in its existing byte-equality and pinned digest tests;
  any change fails them.

## Tests and commands

- **Run-checks:** `probe` (done, `-r2`), `host-sim` (the shared assembly), `api`, `host-adopt` (the five earlier core
  suites), `host-core` (repeated `-r2` …), `core-27`, `core-26`, `sim-27`, `sim-26`, `ci-local-a`, `ci-local-b`,
  `baseline-host`, `documented-api`, `manifest-<game>` for the adopting games, `reference-1`, `reference-2`,
  `script-tests`, `docs`, `catalog` (last).
- **Fixtures:** recipes in code; the seed fixed (`FountainCurriculumManifest.standard.seed`); a test-only small
  manifest for refusal and exhaustion cases. No placeholder levels. Pinned values follow the "RECORD" rule (pin after
  two agreeing host runs).
- **References:** the solver and an independent certificate re-check on all 100; an in-test brute force with the
  public judgement and `PuzzleValidator.certify` on the levels of at most 4,096 settings; resource byte equality with
  a fresh compile, one band per test case.
- **Simulator matrix:** iOS 27.2 and 26.5 simulators, package tests only; the resource is loaded from `Bundle.module`.
- **Device automation prepared but disabled:** none for this feature (pure logic).

## Rollback

Revert the commits. The game change is additive; the adoptions are proven by unchanged resources and pins.

## Parallel work and ownership

- **The lead:** Package.swift, the probe, the generated resource, tuning of the standard manifest's attempt limits
  after the first compile, the API baseline, the package manifests, the READMEs and documents, every run, pin, tick
  and commit.
- **Agent A:** `CurriculumBandAssembly.swift` and `CurriculumBandAssemblyTests.swift`.
- **Agent B:** `BesselFountainCompiler.swift` and `BesselFountainCompilerTests.swift`.
- **Agent C:** `BesselFountainCurriculum.swift` (types, standard manifest, 10 authored recipes, encoding, digest,
  load) and `BesselFountainCurriculumTests.swift`.
- **Agent D:** the Gradient Locksmith, Color Alchemy Spires and Harmonic Archipelago compilers (assembly adoption
  only).
- **Agent E:** the Prism Symphony and Ripple Clockwork compilers and Ripple Clockwork's `CurriculumFillFailure`
  conformance (assembly adoption only).

One writer per file; agents draft in scratchpad copies against the contract, never build or commit. Model files: the
Gradient Locksmith compiler and curriculum of R03-G06-03.

## Pre-mortem (wave mathematics)

| Risk | What catches it |
|---|---|
| Two settings give the same crest (a full slot at level 0, or two slots of one mode whose levels trade off), so a basin rises two ways no crown can tell apart | The generator never draws them (research D2 step 2); the whole-space count finds any left and the repair rejects them as `ambiguous` |
| A competitor differs from the target only at rings without crowns | The repair adds or narrows a crown at the first differing ring (research D3) |
| Large modes alias on 8 rings, so a crest looks smooth to the player but differs by little | Windows are at least 64 wide in bands 4–5 and tightened only by the repair; the renderer (R03-G07-04) portrays the exact integers |
| A binding pump makes the target unreachable in a pump-safe order | The solver's steps are pump-safe by construction (R03-G07-02) and `verify` replays them |
| A generated basin uses an idea before its band teaches it | Every producible idea is introduced in its band or earlier; `untaught` rejects a fault |
| The lifted assembly changes an earlier catalog | Each earlier game's byte-equality and pinned digest tests run after adoption (`host-adopt`) |

## Analysis amendments (`/speckit-analyze`, 2026-12-06)

Checked against the source at 01171475d: `BesselFountainBasin.judge` (`reason` nil when the fountain rises),
`FountainSolverResult`'s four cases, `FountainSolverError`'s `budget` and `start`, `FountainWitness` (`stepCount`,
`raisingSettings`, `contrast`, `certificate`), `BesselFountainReplay.verify(_:witness:)`, `actions(for:)` and
`verifyCertificate(_:_:) throws(RefutationError) -> Int`, `DrumTerm` and `DrumModes.profile(rings:terms:)` in
VisualCoreMath (already a dependency of `BesselFountainCore`), `CurriculumText.catalogDigest` (both the `lines:` and
the `entries:line:` forms exist), `CurriculumFillFailure`, and the five adopters' `compileDetailed` bodies. No blocker;
coverage 12/12 FR and 8/8 SC; no constitution conflict (pure logic, no GL, no device, no purchase, no network).

- **A1 (research D2).** The generator's signature is `generate(_:band:random:)`, as the contract states.
- **A2 (contract §Compiler).** A thrown `FountainSolverError` is rejected `invalidLevel`; the candidate closure checks
  `untaught` before `duplicate`, the order of the architecture diagram; the filler only grows `seen`.
- **A3 (research D5).** The stored contrast reason is the judgement digest's text, `crown.<ring>` or
  `lid.<lid>.<ring>` (`FountainReason` cases `crownUnmet` and `lidContact`); decode maps any other text to `resource`.
- **A4 (T-R03G0703-007).** Ripple Clockwork's `authoredPerBand` is a static of its compiler, not of its manifest, and
  its authored values are tuples; the adoption passes that static and keeps the tuple shape. Its hand-written mapping
  of `CurriculumFillError` equals the generic `as:` mapping (`exhausted` unchanged, `shape(r)` → `shape(band:reason:)`),
  so the stored bytes cannot change.
- **A5 (T-R03G0703-008).** Bessel Fountain has no package manifest yet (`docs/apps` holds none); only the five
  adopters' manifests are rewritten. Gradient Locksmith now has one (written at R03-G06).

- **A6 (spec clarification 2, implement, 2026-12-06).** The repair text now states research D3's rule, the one the
  probe measured and the compiler implements: the crown at the first differing ring is replaced or added (below the
  crown maximum), not added at the first uncrowned differing ring; at most 17 rounds (the most crowns a level holds).

Stale assumptions to verify before execution: the baseline commit of T-001 is R03-G07-02's record; the probe figures
(research D6) are from the debug host build and are not re-run unless the band table changes.

## Complexity Tracking

None.
