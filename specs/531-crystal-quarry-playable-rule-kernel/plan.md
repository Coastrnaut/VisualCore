# Implementation Plan: R02-G24-01 — Crystal Quarry: playable rule kernel

**Branch**: `531-crystal-quarry-playable-rule-kernel` (spec directory only; work on `main`) | **Date**: 2026-11-29 |
**Spec**: [spec.md](spec.md)

**Input**: Feature specification from `specs/531-crystal-quarry-playable-rule-kernel/spec.md`

## Summary

Add Crystal Quarry's pure rule kernel, `CrystalQuarryCore`, to `Packages/ExperiencesRound02` on the pattern of Erosion
Painter's (feature 521) and Mycelium Architect's (feature 511): a W × H lattice cross-section of rock (W 4 … 12, H
4 … 10) whose cells belong to the nearest of 3 … 12 seeds (squared distance, ties to the lower seed index; every chunk
edge-connected; 0 … 3 seeds marked bedrock, the quarry floor); 2 … 16 cleavage planes (horizontal r < k, vertical
c < k, rising c + r < k, falling c − r < k, all between cell centres); 2 … 16 gem nodes, 1 … 8 of them targets (all
critical) plus other critical nodes, joined by 1 … 24 seams (Chebyshev distance 1 … 3), some critical; the player
selects and rotates planes, plans splits (a piece named by one of its cells, split by the selected plane; both sides
non-empty; cost = the piece's edge-adjacent cell pairs the plane separates) and lifts (a non-bedrock piece after the
splits), one action each (budget 1 … 24); `commit` spends nothing and ends the level: splits in plan order fail
`energy` (cost above the energy left, energy 1 … 99) or `gem` (a split separating the two nodes of a critical seam),
lifts fail `gem` (a lifted piece holding a critical node), then `collapse` (a remaining piece neither holding a bottom
row cell nor edge-adjacent to a supported remaining piece), then `buried` (a target node with no open neighbour: north
of row 0 or a lifted cell); otherwise won. Pieces are named by their first cell in (row, column) order; an immutable,
fingerprinted level with a JSON schema 1 stored form; the play state machine with records, full undo, redo and replay;
the commit report after every action (pieces, energy, lifts, support graph, exposed nodes and seams, first failure,
predicted outcome) with words for each; and the rules as an R02-F23 `PuzzleRules` over plans. Research:
[research.md](research.md). Data: [data-model.md](data-model.md). API: [contracts/api.md](contracts/api.md).
Quickstart: [quickstart.md](quickstart.md).

## Technical Context

**Language/Version**: Swift 6 (strict concurrency). **Primary dependencies**: VisualCoreSimulation (`PuzzleRules`,
`SeededRandom`) and VisualCoreMath (`StableHash`), exactly the two products `ErosionPainterCore` depends on. No GPU,
UIKit, Objective-C++ or GLSL code in this feature; no new package; one new target pair. **Package**:
`Packages/ExperiencesRound02/Package.swift` gains the product `CrystalQuarryCore`, the target `CrystalQuarryCore`
(path `CrystalQuarry/Core`) and the test target `CrystalQuarryCoreTests` (path `CrystalQuarry/CoreTests`), both
depending on VisualCoreSimulation and VisualCoreMath. **Storage**: none in this feature (the stored form is `Data`).
**Numbers**: `Int` (64-bit) throughout; at most 120 cells and 218 edge pairs, so a split costs at most 218 and the
energy at most 99; squared distances at most 11² + 9² = 202; no platform floating point decides anything. **Testing**:
XCTest and Swift Testing through `swift test --package-path Packages/ExperiencesRound02 --filter CrystalQuarry`.
**Target platform**: macOS host for tests; iOS 26.0+ for the app later. **Project type**: SwiftPM library target inside
the experience collection package of the single app (ADR-0009 D-06). **Performance**: a commit applies at most 24
splits and lifts over ≤ 120 cells (a flood fill per support check, about 24 · 120 · 4 ≈ 12 000 integer steps); a
puzzle move list holds at most 120 · 16 splits + 120 lifts + removals; a 500-run test stays well under 10 s.
**Constraints**: additive (no existing module changes); reason codes `r02-g24.*`; denylisted names (ProjectM,
PresetLibrary, MilkDrop …) avoided; the filter word `CrystalQuarry` matches no other game's names. **Scale/Scope**: 5
source files, 6 test files, about 45 tests. **Seed convention**: a level's seed is a `UInt64` stored in the level and in
its records; nothing in the kernel draws random numbers; fixtures use `SeededRandom(seed: 2_531)`, neighbouring-input
checks seed 2_536. **CPU reference**: the commit report is the CPU reference the renderer of R02-G24-03 will consume;
no shader interface in this feature. **Dependency graph**: `CrystalQuarryCore` → {VisualCoreSimulation,
VisualCoreMath}; `CrystalQuarryCoreTests` → {CrystalQuarryCore, VisualCoreSimulation, VisualCoreMath}; no other game,
no rendering, no ProjectM. **CI**: the `round02-host-tests` job's half b filter gains `|CrystalQuarry` after
`ErosionPainter` (research). **Local round-two filters**: `CrystalQuarry` joins chunk 1, so its filter becomes
`VoxelOrigami|MyceliumArchitect|ErosionPainter|CrystalQuarry`; the baselines run with the unchanged five filters on the
committed tree before the targets exist.

No NEEDS CLARIFICATION remains.

## Constitution Check

*GATE: Must pass before Phase 0 research. Re-check after Phase 1 design.*

| Principle | Result |
|---|---|
| I Proven Renderer Only | PASS — no GPU code; nothing renders in this feature. |
| II App-Neutral Public API | PASS — game rules stay in the experience package; VisualCore API unchanged; puzzle contract, seeded random and SHA-256 consumed from VisualCore. All components belong to `CrystalQuarryCore`. |
| II-a Preserve the Reference and Prove It | PASS — no shared seam changes; the seven-step reference regression runs in two chunks. |
| III Explicit GPU Lifecycle and Thread Ownership | PASS — not applicable. |
| IV Host-Testable Domain Logic, Test-First | PASS — pure Core with host tests; deterministic commits, explicit seeds, no floating point, bounded loops (≤ 24 plan steps over ≤ 120 cells), an independent reference implementation in the tests. |
| V Implementation Before Devices | PASS — no device work. |
| VI Evidence Over Assertion | PASS — every task verified by a `run-check` record; agent reports retested by the lead. |
| VII Native, Accessible UI | PASS — no UI here; every cell, chunk, piece, gem node, seam and plane named in words (FR-R02G2401-013). |
| VIII Public Apple APIs, Privacy and Truthful Capabilities | PASS — Foundation only; no network or data collection. |
| IX Bounded Untrusted Input | PASS — every level value is a bounded integer range; versioned stored form re-checked on decode. |
| X Licensing and Provenance | PASS — the project's own archived design; original code; no third-party data. |
| XI One App and Stable Experience Identity | PASS — experience R02-G24 (`r02-g24.crystal-quarry`) inside the single app; no app target. |
| XII One Purchase and No Advertising | PASS — free tier; no store, ads or tracking code. |
| XIII Code-Driven Visuals | PASS — no art; the report is the data the renderer will draw. |

Post-design re-check: PASS (no violations; Complexity Tracking empty).

## Project Structure

### Documentation (this feature)

```text
specs/531-crystal-quarry-playable-rule-kernel/
├── spec.md, plan.md, research.md, data-model.md, quickstart.md, contracts/api.md
├── checklists/
└── tasks.md            (/speckit-tasks)
```

### Source Code (repository root)

```text
Packages/ExperiencesRound02/Package.swift                                              edit  + product, Core and test targets (lead)
Packages/ExperiencesRound02/CrystalQuarry/Core/CrystalQuarryError.swift                new   reason codes r02-g24.* (lead)
Packages/ExperiencesRound02/CrystalQuarry/Core/CrystalQuarryRock.swift                 new   lattice, chunks, planes, splits, exposure, support, report, judge (lead)
Packages/ExperiencesRound02/CrystalQuarry/Core/CrystalQuarryLevel.swift                new   level, ranges, refusals, words, stored form (lead)
Packages/ExperiencesRound02/CrystalQuarry/Core/CrystalQuarryPlay.swift                 new   stages, actions, records, undo, redo, replay (B)
Packages/ExperiencesRound02/CrystalQuarry/Core/CrystalQuarryPuzzle.swift               new   R02-F23 PuzzleRules (C)
Packages/ExperiencesRound02/CrystalQuarry/CoreTests/CrystalQuarryFixtures.swift        new   seeded levels with known winning plans (lead)
Packages/ExperiencesRound02/CrystalQuarry/CoreTests/CrystalQuarryLevelTests.swift      new   ranges, refusals, stored form, hand cases, words (lead)
Packages/ExperiencesRound02/CrystalQuarry/CoreTests/CrystalQuarryRockTests.swift       new   independent reference on 500 seeded runs, boundaries (A)
Packages/ExperiencesRound02/CrystalQuarry/CoreTests/CrystalQuarryPlayTests.swift       new   (B)
Packages/ExperiencesRound02/CrystalQuarry/CoreTests/CrystalQuarryPuzzleTests.swift     new   (C)
Packages/ExperiencesRound02/CrystalQuarry/CoreTests/CrystalQuarryInvariantTests.swift  new   nine named source invariants (D)
.github/workflows/ci.yml                                                               edit  half b filter + CrystalQuarry (lead)
docs/architecture/crystal-quarry.md (new), Packages/ExperiencesRound02/README.md, docs/automatedtesting.md (lead)
```

**Structure Decision**: the experience module `Packages/ExperiencesRound02/CrystalQuarry` of ADR-0009 (the source's
`Apps/CrystalQuarry` and `Packages/GameModules/CrystalQuarryCore` superseded); this feature adds only its Core and
CoreTests. The lattice, chunks, planes, splits, exposure, support and judge live in `CrystalQuarryRock`, and the puzzle
contract is `CrystalQuarryPuzzle`. No XcodeGen, app target, scheme or catalog change.

**Migration**: none (schema 1 is new). **Rollback**: revert the feature's commits; the targets are additive and the
one-word CI filter edit reverts with them.

## Parallel work

Lead: package, error, rock, level and fixtures first (the shared files); then agents A (rock tests with an
independent reference written from the spec's clarifications only, compared on 500 seeded runs), B (play), C (puzzle)
and D (invariants) in parallel, each writing only its own new files in an isolated package copy; agents compile but run
no tests while the lead's runs are going; the lead retests every agent result and records checks after every agent has
reported. Shared files (package manifest, ci.yml, error, rock, level, fixtures, docs) stay with the lead.

## Complexity Tracking

None.
