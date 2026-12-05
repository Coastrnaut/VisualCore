# Implementation Plan: R03-G05-03 — Color Alchemy Spires: procedural level compiler and authored curriculum

**Branch**: `r03-g05-03-procedural-level-compiler-and-autho` (spec directory only; work on `main`) |
**Date**: 2026-12-04 | **Spec**: [spec.md](spec.md)

## Summary

This feature adds:

- **Lifted curriculum helpers (VisualCoreSimulation, shared).** `CurriculumText.levelID(prefix:index:)`,
  `isWithin(_:_:)`, `resourceData(bundle:name:)` and `LevelVarietyPlanner.planCurriculum(_:seed:bands:perBand:)`
  (spec clarification 5). Harmonic Helix, Ripple Clockwork, Prism Symphony and Harmonic Archipelago forward their
  private copies to them with their stored curricula byte-identical.
- **`ColorAlchemySpiresCompiler` (ColorAlchemySpiresCore).** It turns a recipe (board, rocks, fixed spires, tray,
  beams, a hidden target and a start) into an exact level, generates recipes constructively from a seeded random
  source within a band shape (research D2), repairs extra solutions with a tighter tray, a rock or an added beam
  (research D3), and accepts a level only when the R03-G05-02 solver proves it solvable with exactly one solving
  stacking and a certificate, within the band's move range and budget, with a contrast and a verifying witness. Bands
  are filled by the existing `CurriculumBandFiller`.
- **`ColorAlchemySpiresCurriculum` (ColorAlchemySpiresCore).** The manifest (id, seed, 5 band shapes, 10 authored
  recipes), the catalog of 100 entries with its digest, and the stored JSON resource the app loads and verifies.

The design mirrors R03-G04-03 (Harmonic Archipelago) and its three predecessors, which passed on 2026-12-03 and
2026-12-04. No change to the R03-G05-01/02 files.

## Technical Context

- **Language/Version:** Swift 6 (strict concurrency; pure value types, `Sendable`).
- **Dependencies:** R03-G05-01/02 Core (`ColorAlchemySpiresLevel`, `Field.judge`/`trace`/`trayLeft`, `Play`,
  `Puzzle`, `Solver`, `Replay`); VisualCoreSimulation (`SeededRandom`, `SeedDerivation`, `CurriculumBandFiller`,
  `StoredJSONValue`, `PuzzleValidator`, `LevelVarietyPlanner`, `ProductRefutation`, `CurriculumText`); VisualCoreMath
  (`StableHash`, `CellGrid`, `HueStep`, `BoundedStacks`). No new package dependency.
- **Storage:** one bundled resource, `ColorAlchemySpires/Core/Resources/ColorAlchemySpiresCurriculum.json` (schema 1).
- **Host testing:** `swift test --package-path Packages/ExperiencesRound03 --filter ColorAlchemySpiresCoreTests`;
  `swift test --package-path Packages/VisualCore --filter VisualCoreSimulationTests`; adoptions with `--filter
  HarmonicHelixCoreTests`, `RippleClockworkCoreTests`, `PrismSymphonyCoreTests`, `HarmonicArchipelagoCoreTests`.
- **Simulator testing:** `scripts/xcodebuild_package.py --package Packages/ExperiencesRound03 --scheme
  ExperiencesRound03-Package --destination sim-27.2|sim-26.5 --action test --only-testing ColorAlchemySpiresCoreTests`,
  and `--package Packages/VisualCore --scheme VisualCore-Package --only-testing VisualCoreSimulationTests`.
- **XcodeGen target links:** none; the app links `ColorAlchemySpiresCore` at the integration gate X-R03-G05.
- **Target platforms:** iOS 26+, macOS 15 host.
- **Performance goals:** measured, not asserted on CI. The planning probe (research D6) solved 100 levels of the kept
  band shapes in 2.5 s on the host (median work 115 … 8,366 nodes, largest certificate 26,731 entries). A full
  compile is expected well under 120 s; each test class stays under 30 s by compiling one band per test case; loading
  the resource well under 1 s.
- **Memory budget:** the resource under 1 MB (100 levels of at most about 2 KB each plus witnesses); one decoded
  catalog in memory. Certificates are not stored in the resource (they are recomputed by the tests).
- **Constraints:** deterministic; no clock, no system random source; integers only; no change to existing behaviour.
- **Scale/Scope:** 2 shared source files changed and 1 new shared test file; 2 new game source files, 1 resource,
  3 game test files (one the probe); four games' curricula forwarding to the shared helpers; a Package.swift
  resources entry.

## Constitution Check

| Principle | Check | Result |
|---|---|---|
| I One app | Game core module inside the shared package; no target, bundle id or scheme. | PASS |
| II Launch scope, no placeholders | A real compiler; every level proven by the solver and its certificate. | PASS |
| III Money | Unaffected; premium via the shared controller. | PASS |
| IV Visuals are code | No rendering; R03-G05-04 renders these levels from code. | PASS |
| V Implementation before devices | No device items; no device automation. | PASS |
| VI Owner-only actions | None. | PASS |
| IX Evidence | Witness replay, certificate re-check, brute force and certify on the small levels, digest on 3 platforms, resource byte equality, the four earlier resources unchanged. | PASS |
| X Completed work stays | R03-G05-01/02 files unchanged; earlier games' pins and resources unchanged. | PASS |
| XII Boundaries | No ProjectM type; public Apple APIs only (`Bundle.module`, `Bundle`). | PASS |
| XIII Reuse | The shared band filler, stored JSON value and curriculum text reused; four helpers lifted and used by five games. | PASS |

Post-design re-check: unchanged (pass).

## Architecture

```text
SpireCurriculumManifest.standard (id "color-alchemy-spires", seed, 5 SpireBandShape, 10 SpireRecipe)
  └─ ColorAlchemySpiresCompiler.compile(manifest)
       per band b: authored recipes (2) → level(from:id:budget:) → accept(...) or throw .recipe
                   generated (18): CurriculumBandFiller.fill(band, perBand 20, authored 2, attempts, seed, seen) {
                       recipe = generate(shape, &random) ?? reject "noCandidate"         (research D2)
                       level  = level(from: recipe, id: "cas-key", budget: 50) ?? reject "invalidLevel"
                       up to 3 rounds: solve → >1 solving → repair(recipe, competitor)   (research D3)
                       accept(level, target, shape.moves, slack) → rejection | witness
                       ideas ⊄ introduced by band b → reject "untaught"
                       fingerprint or geometry key in seen → reject "duplicate"
                   } → sorted by (moves, fingerprint); ids cas-001 …; rebuilt with final id and budget
       entries + LevelVarietyPlanner.planCurriculum → SpireCurriculum (digest via CurriculumText.catalogDigest)
  SpireCurriculum.encoded() ⇄ Resources/ColorAlchemySpiresCurriculum.json ⇄ load() (schema, digest)
accept: judge(target) solves? (targetFails) → solve(level, budget 1,000,000) → solved? (trivial, unsolvable,
        undecided) → certificate? (uncertified) → solvingStackings == 1? (ambiguous) → moves in band range?
        (outOfBand) → moves + slack ≤ 50? (overBudget) → contrast? (noContrast) → ColorAlchemySpiresReplay.verify
        on the level with its final budget? (unverified)
```

Package graph: unchanged (`ColorAlchemySpiresCore` → VisualCoreMath, VisualCoreSimulation). `Package.swift` gains
`resources: [.copy("Resources/ColorAlchemySpiresCurriculum.json")]` for `ColorAlchemySpiresCore`.

Context lifecycle: none (no GL). CPU renderer isolation: the compiler reads only `ColorAlchemySpiresField`, the
solver and the replay; later renderer features portray its levels. Swift/GLSL boundary: none in this feature.

## Project Structure

```text
Packages/VisualCore/Sources/VisualCoreSimulation/CurriculumText.swift                            modify (agent A)
Packages/VisualCore/Sources/VisualCoreSimulation/LevelVariety.swift                              modify (agent A)
Packages/VisualCore/Tests/VisualCoreSimulationTests/CurriculumHelpersTests.swift                 new (agent A)
Packages/ExperiencesRound03/Package.swift                                                        modify (lead)
Packages/ExperiencesRound03/{HarmonicHelix,RippleClockwork}/Core/*Compiler.swift, *Curriculum.swift
                                                                                                 modify (agent D)
Packages/ExperiencesRound03/{PrismSymphony,HarmonicArchipelago}/Core/*Compiler.swift, *Curriculum.swift
                                                                                                 modify (agent E)
Packages/ExperiencesRound03/ColorAlchemySpires/Core/ColorAlchemySpiresCompiler.swift             new (agent B)
Packages/ExperiencesRound03/ColorAlchemySpires/Core/ColorAlchemySpiresCurriculum.swift           new (agent C)
Packages/ExperiencesRound03/ColorAlchemySpires/Core/Resources/ColorAlchemySpiresCurriculum.json  new (lead, generated)
Packages/ExperiencesRound03/ColorAlchemySpires/CoreTests/ColorAlchemySpiresCompilerTests.swift   new (agent B)
Packages/ExperiencesRound03/ColorAlchemySpires/CoreTests/ColorAlchemySpiresCurriculumTests.swift new (agent C)
Packages/ExperiencesRound03/ColorAlchemySpires/CoreTests/ColorAlchemySpiresProbeTests.swift      new (lead, planning)
docs/api/visualcore-public-api.txt, Packages/VisualCore/README.md, README.md, docs/automatedtesting.md,
docs/apps/<game>/package-manifest.json of the four adopting games                                lead
```

Interfaces: [contracts/curriculum.md](contracts/curriculum.md). Data: [data-model.md](data-model.md).

## Fail-closed paths and numeric stability

- **Recipes:** every derived value (cells, kinds, stacks, beams, hues, tray counts) is an integer within the level
  ranges; the level initializer validates it, and a refused recipe is `invalidLevel` (generated) or
  `.recipe(index:reason:)` (authored).
- **Targets:** beam targets are the arrivals of the target's trace by the field's own integer rule; the target is then
  judged (`targetFails` otherwise), so no fault of the generator can admit an unwinnable level.
- **Uniqueness:** accepted only with a certificate and a solving count of 1; the tests re-check every certificate
  with `ColorAlchemySpiresReplay.verifyCertificate`. Hue wrap-around and spare discs (spec counterexamples 1 and 2)
  are counted by the whole-space search and repaired or rejected.
- **Search:** solver work budget 1,000,000 per candidate; at most 3 repairs per candidate; attempts per level bounded
  by the shape (≤ 10,000); at most 8 draws per stack and 64 start draws.
- **Catalog:** fewer than 100 accepted levels throws `.exhausted(band:level:rejections:)`; a resource with another
  schema or a wrong digest is refused by `load`.
- **Adoptions:** each earlier game's resource is recompiled or re-decoded in its existing byte-equality and pinned
  digest tests; any change fails them.

## Tests and commands

- **Run-checks:** `probe`, `host-sim` (lifted helpers), `api`, `host-adopt` (the four earlier core suites),
  `host-core` (repeated `-r2` …), `core-27`, `core-26`, `sim-27`, `sim-26`, `adopt-27`, `ci-local`,
  `baseline-host`, `documented-api`, `manifest-<game>` for the adopting games, `reference-1`, `reference-2`,
  `script-tests`, `docs`, `catalog` (last).
- **Fixtures:** recipes in code; the seed fixed (`SpireCurriculumManifest.standard.seed`); a test-only small manifest
  for refusal and exhaustion cases. No placeholder levels. Pinned values follow the "RECORD" rule (pin after two
  agreeing host runs).
- **References:** the solver and an independent certificate re-check on all 100; an in-test brute force with the
  public judge and `PuzzleValidator.certify` on the levels of at most 4,096 boards; resource byte equality with a
  fresh compile, one band per test case.
- **Simulator matrix:** iOS 27.2 and 26.5 simulators, package tests only; the resource is loaded from `Bundle.module`.
- **Device automation prepared but disabled:** none for this feature (pure logic).

## Rollback

Revert the commits. The game change is additive; the adoptions are proven by unchanged resources and pins.

## Parallel work and ownership

- **The lead:** Package.swift, the probe, the generated resource, tuning of the standard manifest's attempt limits
  after the first compile, the API baseline, the package manifests, the READMEs and documents, every run, pin, tick
  and commit.
- **Agent A:** `CurriculumText.swift`, `LevelVariety.swift` (additions only) and `CurriculumHelpersTests.swift`
  (including the exact outputs the earlier games' helpers give today, as fixed vectors).
- **Agent B:** `ColorAlchemySpiresCompiler.swift` and `ColorAlchemySpiresCompilerTests.swift`.
- **Agent C:** `ColorAlchemySpiresCurriculum.swift` (types, standard manifest, 10 authored recipes, encoding, digest,
  load) and `ColorAlchemySpiresCurriculumTests.swift`.
- **Agent D:** the Harmonic Helix and Ripple Clockwork compiler and curriculum files (forwards only).
- **Agent E:** the Prism Symphony and Harmonic Archipelago compiler and curriculum files (forwards only).

One writer per file; agents draft in scratchpad copies against the contract, never build or commit. Model files: the
Harmonic Archipelago compiler and curriculum of R03-G04-03.

## Pre-mortem (chromatic logic)

| Risk | What catches it |
|---|---|
| Spare discs and unreached plinths give second solutions, so acceptance collapses | Tight trays from band 3 on, beams over every target disc (research D2), the repair of research D3; rejection counts reported |
| Hue wrap-around (transfers summing to 12) hides a disc pair | The whole-space count finds it; the repair adds a beam the competitor fails or the level is rejected |
| Late bands exceed the certificate limit | Narrowed by the probe to 2 kinds over 2 heights and 3–4 rocks in band 5 (research D6); `uncertified` rejections counted |
| A generated level uses an idea before its band teaches it | Every producible idea is introduced in its band or earlier; `untaught` rejects a fault |
| The lifted helpers change an earlier catalog | Each earlier game's byte-equality and pinned digest tests run after adoption (`host-adopt`) |

## Complexity Tracking

None.

## Analysis amendments (`/speckit-analyze`, 2026-12-04)

- **A1 (MEDIUM, stale assumption, SC-R03G0503-008).** `round03-host-tests` in `ci.yml` runs the whole
  `ExperiencesRound03` package without a filter, so the new suites (probe, compiler, curriculum) join CI with no
  workflow change. To verify after the first push of the resource: the job's duration with `gh run view`; if it nears
  its limit, the job is split by test target, as round02-host-tests was.
- **A2 (MEDIUM, adoption exactness, T-R03G0503-006).** Harmonic Helix plans its variety over `ordered.count` levels
  inside `finalEntries`, which `compile` calls only after all `shapes.count` bands filled (an unfilled band throws
  first), so `ordered.count == shapes.count · perBand` and `planCurriculum(spec, seed:, bands: manifest.shapes.count,
  perBand:)` gives the same array. Agent D uses exactly that call; the byte-equality tests prove it.
- **A3 (MEDIUM, test feasibility, T-R03G0503-003).** `VisualCoreSimulationTests` has no bundled resource, so
  `Bundle.module` is unavailable there. The `resourceData` test writes `<name>.json` into a fresh directory under
  `FileManager.default.temporaryDirectory`, opens it with `Bundle(path:)` and checks the bytes, a missing name (nil)
  and an unreadable entry (a directory named `<name>.json`, nil); the directory is removed afterwards.
- **A4 (LOW, terminology).** The data model's `SpireRecipe` "cells (kind and target stack per cell)" is the contract's
  `kinds` plus `target`; the contract is authoritative for field names.
- **A5 (LOW, code facts).** `CurriculumBandFiller.fill(band:perBand:authored:attempts:seed:seen:candidate:)` derives
  each attempt's `SeededRandom` from `derive(derive(seed, index), attempt)`; `ColorAlchemySpiresReplay.verify` already
  replays the witness's actions on a fresh `ColorAlchemySpiresPlay` and requires `solved`, so T-R03G0503-012's play
  check is that call plus the budget comparison. `check_public_api.py` skips `Packages/Experiences*`, so only the
  four VisualCoreSimulation helpers reach the baseline (SC-R03G0503-008).
- **A6 (LOW, prompt items).** This feature has no shader, GLES version, texture or mesh memory, thread affinity or
  device identity. Game identity: experience `r03-g05.color-alchemy-spires` in the single app; its one mechanic is
  stacking hue-turning discs on plinths so every beam arrives at its target hue without same-height neighbours. The
  shader signature (luminous glass spires and light tubes) belongs to R03-G05-04.
- **A7 (implementation, reuse, 2026-12-04).** Agent B's compiler needed the front Fisher–Yates pass that Prism
  Symphony and Harmonic Archipelago already copied (a third copy). Under the reuse rule it is lifted as a fifth helper,
  `SeededRandom.partialShuffle(_:count:)` in `SeededRandom+Choice.swift`, drawing `int(i … n − 1)` exactly like the
  copies; the three compilers forward to it and their pinned digests are unchanged (`host-adopt-r2`). Binary Gardens'
  `partialShuffle` draws with `index(below:)`, a different mapping, so it keeps its own.
- **Re-run:** no CRITICAL or HIGH finding; 12 of 12 functional requirements and 8 of 8 success criteria map to tasks
  (FR-001…004, 011 → T-010…015; FR-005…007 → T-010, T-011, T-012; FR-008 → T-012, T-013; FR-009 → T-011, T-012;
  FR-010 → T-012, T-013, T-015, T-016; FR-012 → T-003…009, T-011; SC-001…007 → T-012, T-016; SC-008 → T-008,
  T-016…018).
