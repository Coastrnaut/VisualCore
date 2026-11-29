# Implementation Plan: R02-G25-02 — Starlight Surveyors: level generator and solver witness

**Branch**: `542-starlight-surveyors-level-generator-and-solver-witness` (spec directory only; work on `main`) |
**Date**: 2026-11-29 | **Spec**: [spec.md](spec.md)

## Summary

Extend Starlight Surveyors' Core (feature 541) with its content pipeline on the pattern of feature 532, with no kernel
extension (feature 541's pose bounds, zoom list, turnable gimbals, checkpoints and the puzzle contract's fixed order
turn x −1 … z +1, zoom −1, zoom +1, lock already bound the move space): the 100-entry manifest; a seeded generator
drawing, per candidate, the turnable gimbals, the zoom list, the start pose and a plan of the band's length p (3, 4, 5,
6, 7) that never turns back (the emphasis fixing the first action), then the checkpoint poses along it, a lens and a
designated star per pair by feature 541's construction (research R18), bright decoys that glare one turn or zoom off a
checkpoint pose but at no locked pose of the plan, and plain stars; a breadth-first solver by turns and zooms over the
states (pose, checkpoints locked) with free locks taken only where the next checkpoint passes, a counted work bound of
486,031 and a nearest-miss ranking; difficulty metrics; witness files with per-action state digests, play
fingerprints, the terminal report (per locked checkpoint and pair: camera coordinates, u, v, reprojection residual and
aperture intersection error as reduced fractions) and the counterexample; the catalog digest and progression; an
independent check (`PuzzleValidator.certify` in bands 1–2, exhaustive enumeration in bands 3–5).
Research: [research.md](research.md). Data: [data-model.md](data-model.md). API: [contracts/api.md](contracts/api.md).
Quickstart: [quickstart.md](quickstart.md).

## Technical Context

**Language/Version**: Swift 6. **Primary dependencies**: VisualCoreSimulation (`PuzzleRules`, `PuzzleValidator` in
tests, `PuzzleCatalog`, `ProgressionRule`, `SeedDerivation`, `SeededRandom`) and VisualCoreMath (`StableHash`), as
feature 541; Synchronization (`Mutex`) for the per-process cache, as feature 532; `Int128` for exact error sums
(research R5; the package floor macOS 15 / iOS 26 admits it). **Storage**: the witness files
`docs/games/starlight-surveyors/levels/NNN.witness.json`, written only with `STARLIGHT_SURVEYORS_WRITE_WITNESSES=1`.
**Numbers**: integers and exact reduced fractions only; no platform floating point or trigonometry. **Testing**:
`swift test --package-path Packages/ExperiencesRound02 --filter StarlightSurveyors`. **Performance** (arithmetic;
the real figures are measured at the first implementation task and recorded in research R4): one checkpoint report
costs one basis (two exact 3 × 3 products) plus at most 2 pair projections and 3 bright stars × 2 lenses; taken here as
at most 10 µs on a debug host build, a settled solver state (one pass check, at most 8 successors, one hash insert) as
at most 15 µs. The solver settles at most the poses within p of the start times the lock counts: by band at most 38,
91, 489, 968 and 1,791 poses (start zoom in the middle of the band's 2, 3, 3, 4, 5 settings; 2, 2, 3, 3, 3 gimbals),
so at most 114, 364, 1,956, 4,840 and 8,955 states with `commit alignment`'s extra checkpoint, inside the spec's
11,195 and far inside `workBound` 486,031; worst case about 0.17 s per band-5 candidate (11,195 × 15 µs), a candidate
skipped for a shorter plan stopping by depth p − 1 (at most 1,097 · 5 = 5,485 states, about 0.08 s). The independent
check: `PuzzleValidator` over full positions (pose, locked poses, actions spent) to p + checkpoints discovers at most
316 / 1,515 positions in band 1 (1 / 2 checkpoints) and 7,316 / 34,770 in band 2 (2 / 3), far below the node budget
1,000,000, about 0.7 s per band-2 level at 20 µs a position; the enumeration of p − 1 turns and zooms has at most 8⁴ =
4,096, 8⁵ = 32,768 and 8⁶ = 262,144 sequences in bands 3, 4, 5 (4,681, 37,449 and 299,593 tree nodes with prefixes),
judged through a memo of the kernel's pass verdict per (checkpoint, pose) (at most 1,097 poses within 6 of the start
× 4 checkpoints = 4,388 reports, about 0.05 s) so a band-5 level costs about 1 s at 3 µs a node; without the memo it
would cost about 4 s a level, so the memo is required and the test runs per band. Certification is split into 20
groups of 5 levels (each group: 5 fresh solver runs one depth short, at most 5 × 0.08 s, and 5 witness verifications,
each re-deriving one candidate and solving it, at most 5 × 0.2 s; well under 10 s); the catalog build is a shared
per-process fixture paid once by the first test that touches it (estimated 15–20 s at an assumed 5 candidates a level,
as feature 532's 14–16 s; measured locally, never asserted on CI). **Constraints**: additive changes only; reason codes
`r02-g25.*` (new `generation`, `witness`); the new sources sit in `Core/Content/` so feature 541's source scan of
`Core/` (non-recursive, `StarlightSurveyorsInvariantTests`) keeps its file list; the target's path
`StarlightSurveyors/Core` already takes the subfolder (no `Package.swift` change). **Scale/Scope**: 6 new sources, 5
new test files, 100 witness files. **CI**: no change (half b's filter already ends `CrystalQuarry|StarlightSurveyors`,
`.github/workflows/ci.yml`); local chunk `round02-host-1` already holds it too
(`VoxelOrigami|MyceliumArchitect|ErosionPainter|CrystalQuarry|StarlightSurveyors`, since feature 541).

No NEEDS CLARIFICATION remains.

## Constitution Check

| Principle | Result |
|---|---|
| I Proven Renderer Only | PASS — no rendering. |
| II App-Neutral Public API | PASS — content stays in the game; shared validator, catalog, progression consumed. |
| II-a Preserve the Reference and Prove It | PASS — reference regression in two chunks. |
| III GPU Lifecycle | PASS — not applicable. |
| IV Host-Testable Domain Logic, Test-First | PASS — deterministic, seeded, counted work, independent check. |
| V Implementation Before Devices | PASS — no device work. |
| VI Evidence Over Assertion | PASS — run-check records; witnesses checked byte for byte. |
| VII Native, Accessible UI | PASS — no UI; levels, checkpoints and failures named in words by the kernel. |
| VIII Public Apple APIs, Privacy | PASS — Foundation and Synchronization only. |
| IX Bounded Untrusted Input | PASS — witness schema 1, refused when damaged, edited or newer. |
| X Licensing and Provenance | PASS — the project's own manifest. |
| XI One App | PASS — experience R02-G25 only. |
| XII One Purchase, No Advertising | PASS — free tier. |
| XIII Code-Driven Visuals | PASS — no art. |

Post-design re-check: PASS.

## Project Structure

Paths below are under `Packages/ExperiencesRound02/StarlightSurveyors/` unless they start with `docs/` or `README`.

```text
Core/StarlightSurveyorsError.swift                 edit  + generation(Int), witness(String) (lead)
Core/Content/StarlightSurveyorsManifest.swift      new   100 entries, provenance (lead)
Core/Content/StarlightSurveyorsDifficulty.swift    new   loss, solution, difficulty (lead)
Core/Content/StarlightSurveyorsSolver.swift        new   breadth-first search, free locks, work (lead)
Core/Content/StarlightSurveyorsGenerator.swift     new   band profiles, candidates, skip reasons (lead)
Core/Content/StarlightSurveyorsCatalog.swift       new   cached catalog, digest, progression (lead)
Core/Content/StarlightSurveyorsWitness.swift       new   digests, terminal report, counterexample (agent B)
CoreTests/StarlightSurveyorsManifestTests.swift    new   (agent C)
CoreTests/StarlightSurveyorsGeneratorTests.swift   new   (agent C)
CoreTests/StarlightSurveyorsSolverTests.swift      new   incl. validator (bands 1–2), enumeration (3–5) (agent A)
CoreTests/StarlightSurveyorsWitnessTests.swift     new   (agent B)
CoreTests/StarlightSurveyorsCatalogTests.swift     new   digest, progression, neighbours, 20 groups, witness files,
                                                         content and novelty boundaries (lead)
docs/games/starlight-surveyors/levels/001.witness.json … 100.witness.json   new   (lead only)
docs/architecture/starlight-surveyors.md, Packages/ExperiencesRound02/README.md, docs/automatedtesting.md,
README.md                                                                    edit  (lead)
```

**Migration**: none for feature 541's stored level, play records or fingerprints (no kernel change); witness schema 1
is new. **Rollback**: revert the feature's commits.

## Implementation order

1. Baselines after R02-G25-01 is recorded (chunk 1 already with `StarlightSurveyors`). 2. The two error cases, then
manifest, difficulty, solver, generator and catalog, then one measured catalog build in an isolated copy, results in
research R4 (profile changes written back to spec, research, data model and this plan in the same commit). 3. Witness
(agent B). 4. Solver tests (agent A), manifest and generator tests (agent C). 5. Catalog tests and the 100 witness
files, written by the lead in the repo (`--no-parallel`, feature 532's lesson). 6. Docs, chunks, chain, reference,
script tests. 7. Converge.

## Parallel work

Lead: error cases, manifest, difficulty, solver, generator, catalog and catalog tests (shared files), and the witness
files. Agents A (solver tests with the validator and the enumeration), B (witness and its tests) and C (manifest and
generator tests) in isolated copies after step 2; none sets `STARLIGHT_SURVEYORS_WRITE_WITNESSES`. An isolated copy's
`docs` is a symlink to the repository's, so a stray write would land in `docs/games/starlight-surveyors/levels/`: the
lead checks `git status --short docs/` after every agent run and writes the 100 files only in step 5.

## Complexity Tracking

None.
