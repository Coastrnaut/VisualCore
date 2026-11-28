# Implementation Plan: R02-G23-02 — Erosion Painter: level generator and solver witness

**Branch**: `522-erosion-painter-level-generator-and-solver-witness` (spec directory only; work on `main`) |
**Date**: 2026-11-28 | **Spec**: [spec.md](spec.md)

## Summary

Extend Erosion Painter's Core (feature 521) with its content pipeline on the pattern of feature 512: optional rain
sites in the kernel (2 … 12 cells, not outlets or fixed rain; clouds elsewhere refused "not a rain site"; absent rain
sites keep feature 521's stored form and fingerprint); the 100-entry manifest; a seeded generator drawing, per
candidate, the grid, the table-land, the outlet, the editable cells, the rain sites, the parameters and a winning plan of
the band's length p (1, 2, 3, 3, 4), taking the canyon, ridges and basin from the winning run; a breadth-first solver
over arrangements by action count with a loss order, reachability checks and a counted work bound of 20 000; difficulty
metrics; witness files with per-action digests, the terminal erosion report (ledger and outlet graph) and the
counterexample; the catalog digest and progression.
Research: [research.md](research.md). Data: [data-model.md](data-model.md). API: [contracts/api.md](contracts/api.md).
Quickstart: [quickstart.md](quickstart.md).

## Technical Context

**Language/Version**: Swift 6. **Primary dependencies**: VisualCoreSimulation (`PuzzleRules`, `PuzzleCatalog`,
`ProgressionRule`, `SeedDerivation`, `SeededRandom`) and VisualCoreMath (`StableHash`), as feature 521. **Storage**: the
witness files `docs/games/erosion-painter/levels/NNN.witness.json`, written only with
`EROSION_PAINTER_WRITE_WITNESSES=1`. **Numbers**: integers only. **Testing**: `swift test --package-path
Packages/ExperiencesRound02 --filter ErosionPainter`. **Performance**: an erosion run is at most 10 epochs over at most
100 cells (band 5) — a few thousand integer steps; the solver judges at most 20 000 arrangements per candidate (band 5:
6 editable cells with three edit kinds and 4 rain sites give at most 22 moves from any arrangement, so within plan length
4 at most 1 + 22 + 22² + 22³ + 22⁴ ≈ 245 000 sequences but far fewer distinct arrangements — edits on one cell commute
and cancel — bounded as a guard at 20 000); the measured catalog (research R4) takes about 21 s with a candidate bound of 4 096, its slowest
group of five 2.54 s;
certification is split into 20 groups of 5 levels, each measured under 10 s locally (never asserted on CI); generated
levels are cached per process. **Constraints**: additive changes only; reason codes `r02-g23.*` (new `generation`,
`witness`); the new sources sit in `Core/Content/` so feature 521's source scans of `Core/` keep their file lists. **Scale/Scope**:
5 new sources, 5 new test files, 100 witness files. **CI**: no change (half b already holds `ErosionPainter`).

No NEEDS CLARIFICATION remains.

## Constitution Check

| Principle | Result |
|---|---|
| I Proven Renderer Only | PASS — no rendering. |
| II App-Neutral Public API | PASS — content stays in the experience package; R02-F24's catalog and progression are consumed, not copied. |
| II-a Preserve the Reference and Prove It | PASS — reference regression in two chunks. |
| III GPU Lifecycle | PASS — not applicable. |
| IV Host-Testable Domain Logic, Test-First | PASS — deterministic, seeded, counted work, independent brute-force check. |
| V Implementation Before Devices | PASS — no device work. |
| VI Evidence Over Assertion | PASS — run-check records; witnesses checked byte for byte. |
| VII Native, Accessible UI | PASS — no UI; levels named in words by the kernel. |
| VIII Public Apple APIs, Privacy | PASS — Foundation only. |
| IX Bounded Untrusted Input | PASS — witness schema 1, refused when damaged, edited or newer. |
| X Licensing and Provenance | PASS — the project's own manifest. |
| XI One App | PASS — experience R02-G23 only. |
| XII One Purchase, No Advertising | PASS — free tier. |
| XIII Code-Driven Visuals | PASS — no art. |

Post-design re-check: PASS.

## Project Structure

```text
Packages/ExperiencesRound02/ErosionPainter/Core/ErosionPainterError.swift        edit  + generation(Int), witness(String) (lead)
Packages/ExperiencesRound02/ErosionPainter/Core/ErosionPainterLevel.swift        edit  optional rain sites, refusals, stored form (lead)
Packages/ExperiencesRound02/ErosionPainter/Core/ErosionPainterPlay.swift         edit  "not a rain site" in changed (lead)
Packages/ExperiencesRound02/ErosionPainter/Core/ErosionPainterPuzzle.swift       edit  rains on rain sites only (lead)
Packages/ExperiencesRound02/ErosionPainter/Core/Content/ErosionPainterManifest.swift    new  100 entries (lead)
Packages/ExperiencesRound02/ErosionPainter/Core/Content/ErosionPainterDifficulty.swift  new  plan, difficulty (lead)
Packages/ExperiencesRound02/ErosionPainter/Core/Content/ErosionPainterSolver.swift      new  breadth-first search, loss, work (lead)
Packages/ExperiencesRound02/ErosionPainter/Core/Content/ErosionPainterJudge.swift       new  lean judge for the search (lead)
Packages/ExperiencesRound02/ErosionPainter/Core/Content/ErosionPainterGenerator.swift   new  profiles, candidates, catalog, digest (lead)
Packages/ExperiencesRound02/ErosionPainter/Core/Content/ErosionPainterWitness.swift     new  digests, terminal erosion report, counterexample (agent B)
Packages/ExperiencesRound02/ErosionPainter/CoreTests/ErosionPainterRainSitesTests.swift new  kernel extension (lead)
Packages/ExperiencesRound02/ErosionPainter/CoreTests/ErosionPainterJudgeTests.swift     new  judge equals the report (lead)
Packages/ExperiencesRound02/ErosionPainter/CoreTests/ErosionPainterSolverTests.swift    new  incl. independent enumeration (agent A)
Packages/ExperiencesRound02/ErosionPainter/CoreTests/ErosionPainterGeneratorTests.swift new (agent C)
Packages/ExperiencesRound02/ErosionPainter/CoreTests/ErosionPainterWitnessTests.swift   new (agent B)
Packages/ExperiencesRound02/ErosionPainter/CoreTests/ErosionPainterCatalogTests.swift   new  digest, progression, neighbours, witnesses, content and novelty boundaries (lead)
docs/games/erosion-painter/levels/001.witness.json … 100.witness.json                      new
docs/architecture/erosion-painter.md, Packages/ExperiencesRound02/README.md, docs/automatedtesting.md, README.md  edit (lead)
```

**Migration**: the stored level gains an optional `rainSites`, omitted when absent; witness schema 1 is new. **Rollback**:
revert the feature's commits.

## Implementation order

1. Baselines after R02-G23-01 is recorded. 2. Kernel extension with `ErosionPainterRainSitesTests` (a literal
fingerprint of a hand level recorded before the edit stays equal). 3. Manifest, difficulty, solver and generator, then
one measured catalog build in an isolated copy, results in research R4 (profile changes written back to spec, research,
data model and this plan in the same commit). 4. Witness (agent B). 5. Catalog tests and the 100 witness files.
6. Docs, chunks, chain, reference, script tests. 7. Converge.

## Parallel work

Lead: kernel extension, manifest, difficulty, solver, generator, catalog (shared files). Agents A (solver tests with the
independent enumeration), B (witness and its tests) and C (generator tests) in isolated copies after step 3.

## Complexity Tracking

None.
