# Implementation Plan: R02-G23-01 — Erosion Painter: playable rule kernel

**Branch**: `521-erosion-painter-playable-rule-kernel` (spec directory only; work on `main`) | **Date**: 2026-11-28 |
**Spec**: [spec.md](spec.md)

**Input**: Feature specification from `specs/521-erosion-painter-playable-rule-kernel/spec.md`

## Summary

Add Erosion Painter's pure rule kernel, `ErosionPainterCore`, to `Packages/ExperiencesRound02` on the pattern of
Mycelium Architect's (feature 511) and Binary Gardens' (feature 501): a W × H grid (4 … 16 each) of whole-number heights
between a bedrock floor (0 … 59) and a ceiling (floor + 1 … 60), 1 … 3 edge outlets, protected ridge cells with guarded
heights, flood basin cells, a target canyon (each canyon cell's target receiver direction and target height) with a
drainage tolerance t_d (0 … 2) and a depth tolerance t_h (0 … 4); the player raises (+1), lowers (−1) or cuts a spillway
(−2) on editable cells, drawing on or returning to a reserve (0 … 64), and places up to 6 rain clouds besides 0 … 8 fixed
rain cells; `run` performs E epochs (1 … 32): each cloud rains a (1 … 8); each non-outlet cell drains to the orthogonal
neighbour of greatest drop (ties to the lower direction, N 0, E 1, S 2, W 3), a cell with no lower neighbour is a pit,
an outlet's water leaves; cells processed in descending height (ties ascending (row, column)) accumulate flow F and
carry load L: capacity Q = q · F, cut limit u = drop to the receiver (h − floor at an outlet, 0 at a pit); excess load
above Q is deposited, else erosion e = min(k · F, Q − L, u) (k 1 … 4, q k … 8); a pit keeps all it receives; outlet
loads are exported; the changes apply together at the epoch's end; the ledger Σ heights + reserve + exported is
conserved exactly; the run fails `flood` (a basin pit receives water, after routing), `ridge` (a ridge below its guard,
after the epoch), then after the last epoch `drainage` (more than t_d canyon cells whose receiver on the final heights
differs from the target) and `depth` (a canyon height off its target by more than t_h); otherwise won. Actions
`raise(cell)`, `lower(cell)`, `spillway(cell)`, `rain(cell)` and `clearRain(cell)` (one action each, budget 1 … 24) and
`run` (spends nothing, ends the level); an immutable, fingerprinted level with a JSON schema 1 stored form; the play
state machine with records, full undo, redo and replay; the erosion report after every action with words for every
cell, flow and measure; and the rules as an R02-F23 `PuzzleRules` over arrangements. Research:
[research.md](research.md). Data: [data-model.md](data-model.md). API: [contracts/api.md](contracts/api.md).
Quickstart: [quickstart.md](quickstart.md).

## Technical Context

**Language/Version**: Swift 6 (strict concurrency). **Primary dependencies**: VisualCoreSimulation (`PuzzleRules`,
`SeededRandom`) and VisualCoreMath (`StableHash`), exactly the two products `MyceliumArchitectCore` depends on. No GPU,
UIKit, Objective-C++ or GLSL code in this feature; no new package; one new target pair. **Package**:
`Packages/ExperiencesRound02/Package.swift` gains the product `ErosionPainterCore`, the target `ErosionPainterCore`
(path `ErosionPainter/Core`) and the test target `ErosionPainterCoreTests` (path `ErosionPainter/CoreTests`), both
depending on VisualCoreSimulation and VisualCoreMath. **Storage**: none in this feature (the stored form is `Data`).
**Numbers**: `Int` (64-bit) throughout; rain per epoch at most 14 · 8 = 112 units, so a flow is at most 112, an erosion
at most min(4 · 112, 60 + deposits); the ledger total is at most 256 · 60 + 64; no platform floating point decides
anything. **Testing**: XCTest through `swift test --package-path Packages/ExperiencesRound02 --filter ErosionPainter`.
**Target platform**: macOS host for tests; iOS 26.0+ for the app later. **Project type**: SwiftPM library target inside
the experience collection package of the single app (ADR-0009 D-06). **Performance**: one run is at most 32 epochs, each
sorting ≤ 256 cells and visiting each once with 4 neighbours (about 32 · 256 · 12 ≈ 100 000 integer steps worst case); a
puzzle move list holds at most 3 · 256 edits + 256 rains + 6 clears; a 500-run test stays well under 10 s.
**Constraints**: additive (no existing module changes); reason codes `r02-g23.*`; denylisted names (ProjectM,
PresetLibrary, MilkDrop …) avoided; the filter word `ErosionPainter` matches no other game's names. **Scale/Scope**: 5
source files, 6 test files, about 45 tests. **Seed convention**: a level's seed is a `UInt64` stored in the level and in
its records; nothing in the kernel draws random numbers; fixtures use `SeededRandom(seed: 2_521)`, neighbouring-input
checks seed 2_526. **CPU reference**: the erosion report is the CPU reference the renderer of R02-G23-03 will consume;
no shader interface in this feature. **Dependency graph**: `ErosionPainterCore` → {VisualCoreSimulation,
VisualCoreMath}; `ErosionPainterCoreTests` → {ErosionPainterCore, VisualCoreSimulation, VisualCoreMath}; no other
game, no rendering, no ProjectM. **CI**: the `round02-host-tests` job's half b filter gains `|ErosionPainter` after
`MyceliumArchitect` (research R12). **Local round-two filters**: `ErosionPainter` joins chunk 1 (78 s at R02-G22-10, the
lightest), so its filter becomes `VoxelOrigami|MyceliumArchitect|ErosionPainter`; the baselines run with the unchanged
five filters on the committed tree before the targets exist.

No NEEDS CLARIFICATION remains.

## Constitution Check

*GATE: Must pass before Phase 0 research. Re-check after Phase 1 design.*

| Principle | Result |
|---|---|
| I Proven Renderer Only | PASS — no GPU code; nothing renders in this feature. |
| II App-Neutral Public API | PASS — game rules stay in the experience package; VisualCore API unchanged; puzzle contract, seeded random and SHA-256 consumed from VisualCore. All components belong to `ErosionPainterCore`. |
| II-a Preserve the Reference and Prove It | PASS — no shared seam changes; the seven-step reference regression runs in two chunks. |
| III Explicit GPU Lifecycle and Thread Ownership | PASS — not applicable. |
| IV Host-Testable Domain Logic, Test-First | PASS — pure Core with host tests; deterministic epochs, explicit seeds, no floating point, bounded loops (E ≤ 32 epochs over ≤ 256 cells), an independent reference implementation in the tests. |
| V Implementation Before Devices | PASS — no device work. |
| VI Evidence Over Assertion | PASS — every task verified by a `run-check` record; agent reports retested by the lead. |
| VII Native, Accessible UI | PASS — no UI here; every cell, ridge, basin, outlet, cloud and measure named in words (FR-R02G2301-014). |
| VIII Public Apple APIs, Privacy and Truthful Capabilities | PASS — Foundation only; no network or data collection. |
| IX Bounded Untrusted Input | PASS — every level value is a bounded integer range; versioned stored form re-checked on decode. |
| X Licensing and Provenance | PASS — the project's own archived design; original code; no third-party data. |
| XI One App and Stable Experience Identity | PASS — experience R02-G23 (`r02-g23.erosion-painter`) inside the single app; no app target. |
| XII One Purchase and No Advertising | PASS — free tier; no store, ads or tracking code. |
| XIII Code-Driven Visuals | PASS — no art; the report is the data the renderer will draw. |

Post-design re-check: PASS (no violations; Complexity Tracking empty).

## Project Structure

### Documentation (this feature)

```text
specs/521-erosion-painter-playable-rule-kernel/
├── spec.md, plan.md, research.md, data-model.md, quickstart.md, contracts/api.md
├── checklists/
└── tasks.md            (/speckit-tasks)
```

### Source Code (repository root)

```text
Packages/ExperiencesRound02/Package.swift                                              edit  + product, Core and test targets (lead)
Packages/ExperiencesRound02/ErosionPainter/Core/ErosionPainterError.swift              new   reason codes r02-g23.* (lead)
Packages/ExperiencesRound02/ErosionPainter/Core/ErosionPainterErosion.swift            new   grid, routing, flow, erosion, deposition, ledger, report, judge (lead)
Packages/ExperiencesRound02/ErosionPainter/Core/ErosionPainterLevel.swift              new   level, ranges, refusals, words, stored form (lead)
Packages/ExperiencesRound02/ErosionPainter/Core/ErosionPainterPlay.swift               new   stages, actions, records, undo, redo, replay (B)
Packages/ExperiencesRound02/ErosionPainter/Core/ErosionPainterPuzzle.swift             new   R02-F23 PuzzleRules (C)
Packages/ExperiencesRound02/ErosionPainter/CoreTests/ErosionPainterFixtures.swift      new   seeded levels with known winning arrangements (lead)
Packages/ExperiencesRound02/ErosionPainter/CoreTests/ErosionPainterLevelTests.swift    new   ranges, refusals, stored form, hand cases, words (lead)
Packages/ExperiencesRound02/ErosionPainter/CoreTests/ErosionPainterErosionTests.swift  new   independent reference on 500 seeded runs, ledger, boundaries (A)
Packages/ExperiencesRound02/ErosionPainter/CoreTests/ErosionPainterPlayTests.swift     new   (B)
Packages/ExperiencesRound02/ErosionPainter/CoreTests/ErosionPainterPuzzleTests.swift   new   (C)
Packages/ExperiencesRound02/ErosionPainter/CoreTests/ErosionPainterInvariantTests.swift new  nine named source invariants (D)
.github/workflows/ci.yml                                                               edit  half b filter + ErosionPainter (lead)
docs/architecture/erosion-painter.md (new), Packages/ExperiencesRound02/README.md, docs/automatedtesting.md (lead)
```

**Structure Decision**: the experience module `Packages/ExperiencesRound02/ErosionPainter` of ADR-0009 (the source's
`Apps/ErosionPainter` and `Packages/GameModules/ErosionPainterCore` superseded); this feature adds only its Core and
CoreTests. The grid, routing, erosion, ledger and judge live in `ErosionPainterErosion`, and the puzzle contract is
`ErosionPainterPuzzle`. No XcodeGen, app target, scheme or catalog change.

**Migration**: none (schema 1 is new). **Rollback**: revert the feature's commits; the targets are additive and the
one-word CI filter edit reverts with them.

## Parallel work

Lead: package, error, erosion, level and fixtures first (the shared files); then agents A (erosion tests with an
independent reference written from the spec's clarifications only, compared on 500 seeded runs), B (play), C (puzzle)
and D (invariants) in parallel, each writing only its own new files in an isolated package copy; agents compile but run
no tests while the lead's runs are going; the lead retests every agent result and records checks after every agent has
reported. Shared files (package manifest, ci.yml, error, erosion, level, fixtures, docs) stay with the lead.

## Complexity Tracking

None.
