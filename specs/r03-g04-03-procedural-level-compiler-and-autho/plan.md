# Implementation Plan: R03-G04-03 — Harmonic Archipelago: procedural level compiler and authored curriculum

**Branch**: `r03-g04-03-procedural-level-compiler-and-autho` (spec directory only; work on `main`) |
**Date**: 2026-12-04 | **Spec**: [spec.md](spec.md)

## Summary

This feature adds:

- **`CurriculumText` (VisualCoreSimulation, shared).** The game-free curriculum text helpers of spec clarification 5:
  slug check, seed hex and its parsing, joined integers and the catalog digest. Harmonic Helix, Ripple Clockwork and
  Prism Symphony forward their private copies to it with their stored curricula byte-identical.
- **`HarmonicArchipelagoCompiler` (HarmonicArchipelagoCore).** It turns a recipe (islands, bridges, stones, volumes,
  clearance, drift, a hidden target) into an exact level, generates recipes constructively from a seeded random source
  within a band shape (research D2), repairs extra solutions with an added stone or storm volume (research D3), and
  accepts a level only when the R03-G04-02 solver proves it solvable with exactly one solving setting and a
  certificate, within the band's tune range and budget, with a contrast and a verifying witness. Bands are filled by
  the existing `CurriculumBandFiller`.
- **`HarmonicArchipelagoCurriculum` (HarmonicArchipelagoCore).** The manifest (id, seed, 5 band shapes, 10 authored
  recipes), the catalog of 100 entries with its digest, and the stored JSON resource the app loads and verifies.

The design mirrors R03-G03-03 (Prism Symphony), R03-G02-03 (Ripple Clockwork) and R03-G01-03 (Harmonic Helix), which
passed on 2026-12-03. No change to the R03-G04-01/02 files.

## Technical Context

- **Language/Version:** Swift 6 (strict concurrency; pure value types, `Sendable`).
- **Dependencies:** R03-G04-01/02 Core (`HarmonicArchipelagoLevel`, `Field.samples`/`judge`, `Play`, `Puzzle`,
  `Solver`, `Replay`); VisualCoreSimulation (`SeededRandom`, `SeedDerivation`, `CurriculumBandFiller`,
  `StoredJSONValue`, `PuzzleValidator`, `LevelVarietyPlanner`, `ProductRefutation`); VisualCoreMath (`StableHash`,
  `GridPoint`, `StandingMode`, `RingTurns`). No new package dependency.
- **Storage:** one bundled resource, `HarmonicArchipelago/Core/Resources/HarmonicArchipelagoCurriculum.json`
  (schema 1).
- **Host testing:** `swift test --package-path Packages/ExperiencesRound03 --filter HarmonicArchipelagoCoreTests`;
  `swift test --package-path Packages/VisualCore --filter VisualCoreSimulationTests`; adoptions with `--filter
  HarmonicHelixCoreTests`, `RippleClockworkCoreTests`, `PrismSymphonyCoreTests`.
- **Simulator testing:** `scripts/xcodebuild_package.py --package Packages/ExperiencesRound03 --scheme
  ExperiencesRound03-Package --destination sim-27.2|sim-26.5 --action test --only-testing HarmonicArchipelagoCoreTests`,
  and `--package Packages/VisualCore --scheme VisualCore-Package --only-testing VisualCoreSimulationTests`.
- **XcodeGen target links:** none; the app links `HarmonicArchipelagoCore` at the integration gate X-R03-G04.
- **Target platforms:** iOS 26+, macOS 15 host.
- **Performance goals:** measured, not asserted on CI. R03-G04-02's 89 core tests (22 small brute-forced levels,
  early-deciding versus plain enumeration) run in 3.5 s on the host. A band-5 level has at most 20,736 settings,
  inside the 1,000,000 solver budget (at most about 1.1 × settings nodes); its wall time is measured first
  (T-R03G0403-002, research D6) with a prepared fallback. A full compile is expected under 120 s; each test class
  stays under 30 s by compiling one band per test case; loading the resource well under 1 s.
- **Memory budget:** the resource under 1 MB (100 levels of at most about 3 KB each plus witnesses); one decoded
  catalog in memory. Certificates are not stored in the resource (they are recomputed by the tests).
- **Constraints:** deterministic; no clock, no system random source; integers only; no change to existing behaviour.
- **Scale/Scope:** 1 shared source file and its tests; 2 new game source files, 1 resource, 2 game test files; three
  curricula forwarding to the shared text; a Package.swift resources entry.

## Constitution Check

| Principle | Check | Result |
|---|---|---|
| I One app | Game core module inside the shared package; no target, bundle id or scheme. | PASS |
| II Launch scope, no placeholders | A real compiler; every level proven by the solver and its certificate. | PASS |
| III Money | Unaffected; premium via the shared controller. | PASS |
| IV Visuals are code | No rendering; R03-G04-04 renders these levels from code. | PASS |
| V Implementation before devices | No device items; no device automation. | PASS |
| VI Owner-only actions | None. | PASS |
| IX Evidence | Witness replay, certificate re-check, brute force and certify on bands 1–4, digest on 3 platforms, resource byte equality, the three earlier resources unchanged. | PASS |
| X Completed work stays | R03-G04-01/02 files unchanged; earlier games' pins and resources unchanged. | PASS |
| XII Boundaries | No ProjectM type; public Apple APIs only (`Bundle.module`). | PASS |
| XIII Reuse | The shared band filler and stored JSON value reused; curriculum text lifted and used by four games. | PASS |

Post-design re-check: unchanged (pass).

## Architecture

```text
ArchipelagoCurriculumManifest.standard (id "harmonic-archipelago", seed, 5 ArchipelagoBandShape, 10 ArchipelagoRecipe)
  └─ HarmonicArchipelagoCompiler.compile(manifest)
       per band b: authored recipes (2) → level(from:id:budget:) → accept(...) or throw .recipe
                   generated (18): CurriculumBandFiller.fill(band, perBand 20, authored 2, attempts, seed, seen) {
                       recipe = generate(shape, &random) ?? reject "noCandidate"         (research D2)
                       level  = level(from: recipe, id: "ha-key", budget: 50) ?? reject "invalidLevel"
                       repaired = repair(recipe, shape) → level(from: repaired, ...)     (research D3)
                       accept(level, target, shape.tunes, slack) → rejection | witness
                       fingerprint or geometry key in seen → reject "duplicate"
                   } → sorted by (tunes, fingerprint); ids ha-001 …; rebuilt with final id and budget
       entries + LevelVarietyPlanner.plan → ArchipelagoCurriculum (digest via CurriculumText.catalogDigest)
  ArchipelagoCurriculum.encoded() ⇄ Resources/HarmonicArchipelagoCurriculum.json ⇄ load() (schema, digest)
accept: judge(target) solves? (targetFails) → solve(level, budget 1,000,000) → solved? (trivial, unsolvable,
        undecided) → certificate? (uncertified) → solvingSettings == 1? (ambiguous) → tunes in band range?
        (outOfBand) → tunes + slack ≤ 50? (overBudget) → contrast? (noContrast) → HarmonicArchipelagoReplay.verify
        on the level with its final budget? (unverified) → fingerprint and geometry key unseen? (duplicate)
```

Package graph: unchanged (`HarmonicArchipelagoCore` → VisualCoreMath, VisualCoreSimulation). `Package.swift` gains
`resources: [.copy("Resources/HarmonicArchipelagoCurriculum.json")]` for `HarmonicArchipelagoCore`.

Context lifecycle: none (no GL). CPU renderer isolation: the compiler reads only `HarmonicArchipelagoField`, the
solver and the replay; later renderer features portray its levels. Swift/GLSL boundary: none in this feature.

## Project Structure

```text
Packages/VisualCore/Sources/VisualCoreSimulation/CurriculumText.swift                          new (agent A)
Packages/VisualCore/Tests/VisualCoreSimulationTests/CurriculumTextTests.swift                  new (agent A)
Packages/ExperiencesRound03/Package.swift                                                      modify (lead)
Packages/ExperiencesRound03/{HarmonicHelix,RippleClockwork,PrismSymphony}/Core/*Curriculum.swift
                                                                                               modify (lead)
Packages/ExperiencesRound03/HarmonicArchipelago/Core/HarmonicArchipelagoCompiler.swift         new (agent B)
Packages/ExperiencesRound03/HarmonicArchipelago/Core/HarmonicArchipelagoCurriculum.swift       new (agent C)
Packages/ExperiencesRound03/HarmonicArchipelago/Core/Resources/HarmonicArchipelagoCurriculum.json
                                                                                               new (lead, generated)
Packages/ExperiencesRound03/HarmonicArchipelago/CoreTests/HarmonicArchipelagoCompilerTests.swift new (agent B)
Packages/ExperiencesRound03/HarmonicArchipelago/CoreTests/HarmonicArchipelagoCurriculumTests.swift new (agent C)
Packages/ExperiencesRound03/HarmonicArchipelago/CoreTests/HarmonicArchipelagoProbeTests.swift    new (lead)
docs/api/visualcore-public-api.txt, Packages/VisualCore/README.md, README.md, docs/automatedtesting.md,
docs/apps/{harmonic-helix,ripple-clockwork,prism-symphony}/package-manifest.json                lead
```

Interfaces: [contracts/curriculum.md](contracts/curriculum.md). Data: [data-model.md](data-model.md).

## Fail-closed paths and numeric stability

- **Recipes:** every derived value (anchors, amplitudes, modes, phases, stone centres and radii, volumes, clearance,
  drift) is an integer within the level ranges; the level initializer validates it, and a refused recipe is
  `invalidLevel` (generated) or `.recipe(index:reason:)` (authored).
- **Walkways:** stone and volume positions are read from `HarmonicArchipelagoField.samples` of the target, so they use
  the judge's own integer field; the target is then judged over all 7 ticks (`targetFails` otherwise), so no
  approximation of the generator can admit an unwinnable level.
- **Mirror ties:** phase offsets keep a residue of 1,024 … 7,168 modulo 8,192 (research D2), so no two steps of one
  island give the same walkway at drift 0; remaining ties are found by the certificate.
- **Uniqueness:** accepted only with a certificate and a solving count of 1; the tests re-check every certificate
  with `HarmonicArchipelagoReplay.verifyCertificate`.
- **Search:** solver work budget 1,000,000 per candidate; at most 3 repairs per candidate; attempts per level bounded
  by the shape (≤ 10,000); at most 64 start draws and 16 draws per volume.
- **Catalog:** fewer than 100 accepted levels throws `.exhausted(band:level:rejections:)`; a resource with another
  schema or a wrong digest is refused by `load`.
- **Adoptions:** each earlier game's resource is recompiled or re-decoded in its existing byte-equality and pinned
  digest tests; any change fails them.

## Tests and commands

- **Run-checks:** `host-sim` (curriculum text), `api`, `host-adopt` (the three earlier core suites), `probe` (band-5
  solve cost, T-R03G0403-002), `host-core` (repeated `-r2` …), `core-27`, `core-26`, `sim-27`, `sim-26`, `adopt-27`,
  `ci-local`, `baseline-host`, `documented-api`, `manifest-helix`, `manifest-ripple`, `manifest-prism`,
  `reference-1`, `reference-2`, `script-tests`, `docs`.
- **Fixtures:** recipes in code; the seed fixed (`ArchipelagoCurriculumManifest.standard.seed`); a test-only small
  manifest for refusal and exhaustion cases. No placeholder levels. Pinned values follow the "RECORD" rule (pin after
  two agreeing host runs).
- **References:** the solver and an independent certificate re-check on all 100; an in-test brute force with the
  public judge and `PuzzleValidator.certify` on bands 1–4; resource byte equality with a fresh compile, one band per
  test case.
- **Simulator matrix:** iOS 27.2 and 26.5 simulators, package tests only; the resource is loaded from `Bundle.module`.
- **Device automation prepared but disabled:** none for this feature (pure logic).

## Rollback

Revert the commits. The game change is additive; the adoptions are proven by unchanged resources and pins.

## Parallel work and ownership

- **The lead:** Package.swift, the three adoptions, the generated resource, the probe and tuning of the standard
  manifest after the first compile, the API baseline, the package manifests, the READMEs and documents, every run,
  pin, tick and commit.
- **Agent A:** `CurriculumText.swift` and `CurriculumTextTests.swift` (including the exact outputs the three earlier
  games' helpers give today, as fixed vectors).
- **Agent B:** `HarmonicArchipelagoCompiler.swift` and `HarmonicArchipelagoCompilerTests.swift`.
- **Agent C:** `HarmonicArchipelagoCurriculum.swift` (types, standard manifest, 10 authored recipes, encoding, digest,
  load) and `HarmonicArchipelagoCurriculumTests.swift`.

One writer per file; agents draft in scratchpad copies against the contract, never build or commit. Model files: the
Prism Symphony compiler and curriculum of R03-G03-03.

## Pre-mortem (Wave mathematics visual complexity)

| Risk | What catches it |
|---|---|
| Random oscillators rarely pass stones, so acceptance collapses | Stones are placed on the target's own walkway samples (research D2), so the target passes them by construction; rejection counts are reported |
| Many settings give nearly the same walkway, so levels are ambiguous | Phase residues avoid exact mirror ties; stones sit on raised samples; the repair adds a stone or a storm the competitor breaks (research D3); `ambiguous` otherwise |
| Band-5 solves are too slow for a 30 s test class | The probe measures one band-5 solve first; fallback: 8 segments per bridge in band 5 (research D6) |
| Drift moves the walkway off a stone between ticks | Stone centres are the mean of the 7 ticks' positions with a radius covering all; the target is judged over all 7 ticks |
| Waves that differ only slightly are hard to see later | Stones sit where the target's lift is at least a quarter unit; the renderer features prove legibility; not in scope here |
| The lifted text helpers change an earlier catalog | Each earlier game's byte-equality and pinned digest tests run after adoption (`host-adopt`) |

## Complexity Tracking

None.

## Analysis amendments (`/speckit-analyze`, 2026-12-04)

- **A1 (MEDIUM, tasks T-R03G0403-002).** The lead-owned probe file `HarmonicArchipelagoProbeTests.swift` was missing
  from §Project Structure; it is listed now.
- **A2 (MEDIUM, stale assumption, SC-R03G0403-008).** `round03-host-tests` in `ci.yml` runs the whole
  `ExperiencesRound03` package without a filter, so the new suites join CI with no workflow change. Its last
  successful run took 16 minutes of the 45-minute limit; the curriculum adds an estimated 6 minutes at CI's speed (3 ×
  the host). To verify after the first push of the resource: the job's duration with `gh run view`. If it nears the
  limit, the job is split by test target, as round02-host-tests was.
- **A3 (LOW, contract).** `ArchipelagoRecipe.islands` uses `ArchipelagoIsland(anchor:amplitude:modes:startMode:steps:
  startStep:phase:)`; stones are `ArchipelagoStone(bridge:order:centre:radius:)` with orders by sample index;
  generated volumes are spheres `ArchipelagoVolume(a: c, b: c, radius:)`.
- **A4 (LOW, prompt items).** This feature has no shader, GLES version, texture or mesh memory, thread affinity or
  device identity. Game identity: experience `r03-g04.harmonic-archipelago` in the single app. Its one gameplay
  mechanic is tuning the islands' standing-wave modes and phases so that every membrane bridge passes its stones in
  order. The shader signature (glowing membranes) belongs to R03-G04-04.
- **Re-run:** no CRITICAL or HIGH finding remains; 12 of 12 functional requirements and 8 of 8 success criteria map to
  tasks.
