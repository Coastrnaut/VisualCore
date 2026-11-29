# Implementation Plan: R02-G24-02 — Crystal Quarry: level generator and solver witness

**Branch**: `532-crystal-quarry-level-generator-and-solver-witness` (spec directory only; work on `main`) |
**Date**: 2026-11-29 | **Spec**: [spec.md](spec.md)

## Summary

Extend Crystal Quarry's Core (feature 531) with its content pipeline on the pattern of feature 522, with no kernel
extension (feature 531's cleavage set and piece names already bound the move space): the 100-entry manifest; a seeded
generator drawing, per candidate, the seeds on the band's lattice, the bedrock, the cleavage planes and a winning plan
of the band's length p (2, 2, 3, 3, 4), then taking the targets, the other gem nodes, the seams, the critical parts and
the energy from what that plan cuts, lifts and exposes; a breadth-first solver over plans by action count with a loss
order, reachability checks and a counted work bound of 50 000; difficulty metrics; witness files with per-action
digests, the terminal commit report (exposed seam count, chunk grid and adjacency, pieces and support graph) and the
counterexample; the catalog digest and progression.
Research: [research.md](research.md). Data: [data-model.md](data-model.md). API: [contracts/api.md](contracts/api.md).
Quickstart: [quickstart.md](quickstart.md).

## Technical Context

**Language/Version**: Swift 6. **Primary dependencies**: VisualCoreSimulation (`PuzzleRules`, `PuzzleCatalog`,
`ProgressionRule`, `SeedDerivation`, `SeededRandom`) and VisualCoreMath (`StableHash`), as feature 531; Synchronization
(`Mutex`) for the per-process cache, as feature 522. **Storage**: the witness files
`docs/games/crystal-quarry/levels/NNN.witness.json`, written only with `CRYSTAL_QUARRY_WRITE_WITNESSES=1`.
**Numbers**: integers only. **Testing**: `swift test --package-path Packages/ExperiencesRound02 --filter
CrystalQuarry`. **Performance**: one commit report is a few thousand integer steps (at most 8 × 6 = 48 cells, 6 seeds,
4 splits); the solver judges at most 50 000 plans per candidate (band 5: one bedrock chunk leaves 5 liftable pieces and
each split adds one, so with 4 planes a plan of d actions offers at most 5 · (5 + d) moves — 25, 30, 35 — and the
sequences below p = 4 number at most 1 + 25 + 25 · 30 + 25 · 30 · 35 = 27 026, far fewer distinct plans since lifts
commute and a plane crosses only some pieces; bands 3 and 4 at most 1 + 20 + 500 = 521 below p = 3; bands 1 and 2 at
most 1 + 12 = 13 below p = 2; the guard leaves room for the depth-p layer up to its first win); the catalog's measured
figures (research R4) are recorded at the first implementation task; certification is split into 20 groups of 5
levels, each measured under 10 s locally (never asserted on CI); generated levels are cached per process.
**Constraints**: additive changes only; reason codes `r02-g24.*` (new `generation`, `witness`); the new sources sit in
`Core/Content/` so feature 531's source scans of `Core/` keep their file lists; the target's path `CrystalQuarry/Core`
already takes the subfolder (no `Package.swift` change). **Scale/Scope**: 6 new sources, 5 new test files, 100 witness
files. **CI**: no change (half b already holds `CrystalQuarry`); local chunk `round02-host-1` already holds it too.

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
| VII Native, Accessible UI | PASS — no UI; levels, pieces and failures named in words by the kernel. |
| VIII Public Apple APIs, Privacy | PASS — Foundation and Synchronization only. |
| IX Bounded Untrusted Input | PASS — witness schema 1, refused when damaged, edited or newer. |
| X Licensing and Provenance | PASS — the project's own manifest. |
| XI One App | PASS — experience R02-G24 only. |
| XII One Purchase, No Advertising | PASS — free tier. |
| XIII Code-Driven Visuals | PASS — no art. |

Post-design re-check: PASS.

## Project Structure

```text
Packages/ExperiencesRound02/CrystalQuarry/Core/CrystalQuarryError.swift                  edit  + generation(Int), witness(String) (lead)
Packages/ExperiencesRound02/CrystalQuarry/Core/Content/CrystalQuarryManifest.swift        new   100 entries, provenance (lead)
Packages/ExperiencesRound02/CrystalQuarry/Core/Content/CrystalQuarryDifficulty.swift      new   solution, difficulty (lead)
Packages/ExperiencesRound02/CrystalQuarry/Core/Content/CrystalQuarrySolver.swift          new   breadth-first search, loss, work (lead)
Packages/ExperiencesRound02/CrystalQuarry/Core/Content/CrystalQuarryGenerator.swift       new   band profiles, candidates, skip reasons (lead)
Packages/ExperiencesRound02/CrystalQuarry/Core/Content/CrystalQuarryCatalog.swift         new   cached catalog, digest, progression (lead)
Packages/ExperiencesRound02/CrystalQuarry/Core/Content/CrystalQuarryWitness.swift         new   digests, terminal commit report, counterexample (agent B)
Packages/ExperiencesRound02/CrystalQuarry/CoreTests/CrystalQuarryManifestTests.swift      new   (agent C)
Packages/ExperiencesRound02/CrystalQuarry/CoreTests/CrystalQuarryGeneratorTests.swift     new   (agent C)
Packages/ExperiencesRound02/CrystalQuarry/CoreTests/CrystalQuarrySolverTests.swift        new   incl. independent brute force, 2 levels per band (agent A)
Packages/ExperiencesRound02/CrystalQuarry/CoreTests/CrystalQuarryWitnessTests.swift       new   (agent B)
Packages/ExperiencesRound02/CrystalQuarry/CoreTests/CrystalQuarryCatalogTests.swift       new   digest, progression, neighbours, 20 groups, witness files, content and novelty boundaries (lead)
docs/games/crystal-quarry/levels/001.witness.json … 100.witness.json                         new   (lead only)
docs/architecture/crystal-quarry.md, Packages/ExperiencesRound02/README.md, docs/automatedtesting.md, README.md  edit (lead)
```

**Migration**: none for feature 531's stored level, play records or fingerprints (no kernel change); witness schema 1
is new. **Rollback**: revert the feature's commits.

## Implementation order

1. Baselines after R02-G24-01 is recorded. 2. The two error cases, then manifest, difficulty, solver, generator and
catalog, then one measured catalog build in an isolated copy, results in research R4 (profile changes written back to
spec, research, data model and this plan in the same commit). 3. Witness (agent B). 4. Solver tests (agent A),
manifest and generator tests (agent C). 5. Catalog tests and the 100 witness files, written by the lead in the repo.
6. Docs, chunks, chain, reference, script tests. 7. Converge.

## Parallel work

Lead: error cases, manifest, difficulty, solver, generator, catalog and catalog tests (shared files), and the witness
files. Agents A (solver tests with the independent brute force), B (witness and its tests) and C (manifest and
generator tests) in isolated copies after step 2; none sets `CRYSTAL_QUARRY_WRITE_WITNESSES`. An isolated copy's
`docs` is a symlink to the repository's, so a stray write would land in `docs/games/crystal-quarry/levels/`: the lead
checks `git status --short docs/` after every agent run and writes the 100 files only in step 5.

## Complexity Tracking

None.
