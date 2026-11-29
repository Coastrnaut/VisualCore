# Implementation Plan: R02-G25-01 — Starlight Surveyors: playable rule kernel

**Branch**: `541-starlight-surveyors-playable-rule-kernel` (spec directory only; work on `main`) |
**Date**: 2026-11-29 | **Spec**: [spec.md](spec.md)

**Input**: Feature specification from `specs/541-starlight-surveyors-playable-rule-kernel/spec.md`

## Summary

Add Starlight Surveyors' pure rule kernel, `StarlightSurveyorsCore`, to `Packages/ExperiencesRound02` on the pattern of
Crystal Quarry's (feature 531) and Erosion Painter's (feature 521): 2 … 24 stars, each a whole-number direction w
(components −1024 … 1024, not zero, no two on one ray) marked plain, designated (1 … 8) or bright (0 … 4); 1 … 8
distinct round lenses fixed on the normalized viewport (centre (Lx, Ly)/256, radius r/256, r 4 … 128, wholly inside
the viewport); a near depth 1 … 256; 1 … 7 ascending zoom settings in quarters from {4, 5, 6, 8, 10, 12, 16} and a
starting one; a starting pose of three gimbal angles in 5° steps (x and z 0 … 71 wrapping, y −17 … 17) and 1 … 3
turnable gimbals; 1 … 6 ordered checkpoints of 1 … 4 [star, lens] pairs. The camera basis R = Rz·Ry·Rx comes from a
literal table of the 19 sines of 0° … 90° at S = 16384 extended by exact symmetry, multiplied exactly at scale S³ and
rounded once to scale S half away from zero; camera coordinates c = Rᵀ·w are rounded once to whole units the same way.
A star is projected when d = c_z > near; inside the viewport ⟺ q·|c_x| ≤ 4d and q·|c_y| ≤ 4d; inside a lens ⟺
N = (64·q·c_x − d·Lx)² + (64·q·c_y − d·Ly)² ≤ (d·r)²; every boundary inside. The player turns gimbals and zooms (one
action each, budget 1 … 24), locks the current pose as the next checkpoint and unlocks the last (free), and commits
(free): locked checkpoints in lock order, pairs in level order, fail `viewport` (not projected, then the x edge before
the y edge), `aperture`, then `glare` (bright stars ascending against the checkpoint's lenses in pair order), then
`unfinished`; otherwise won. An immutable, fingerprinted level with a JSON schema 1 stored form; the play state machine
with records, full undo, redo and replay; the alignment report after every action (per locked checkpoint and for the
current pose against the next checkpoint: depth, projected flag, exact position, residual N/(256d)² and aperture error
max(0, N − (d·r)²)/(256d)², glare, first failure, predicted outcome) with words for each; and the rules as an R02-F23
`PuzzleRules` (rulesID `r02-g25-starlight-surveyors`) over poses and locks. Research: [research.md](research.md). Data:
[data-model.md](data-model.md). API: [contracts/api.md](contracts/api.md). Quickstart: [quickstart.md](quickstart.md).

## Technical Context

**Language/Version**: Swift 6 (strict concurrency), typed throws (`throws(StarlightSurveyorsError)`), explicit types on
every stored value, plain `for` loops (no nested-closure literals in tests, CI type-check lesson). **Primary
dependencies**: VisualCoreSimulation (`PuzzleRules`, `SeededRandom`) and VisualCoreMath (`StableHash`), exactly the two
products `CrystalQuarryCore` depended on at feature 531. No GPU, UIKit, Objective-C++ or GLSL code in this feature; no
new package; one new target pair. **Package**: `Packages/ExperiencesRound02/Package.swift` gains the product
`StarlightSurveyorsCore` (after the `CrystalQuarryExperience` product), the target `StarlightSurveyorsCore` (path
`StarlightSurveyors/Core`) and the test target `StarlightSurveyorsCoreTests` (path `StarlightSurveyors/CoreTests`),
appended after `CrystalQuarryExperienceTests`, both depending on VisualCoreSimulation and VisualCoreMath. **Storage**:
none in this feature (the stored form is `Data`). **Numbers**: `Int` (64-bit) throughout; the S³ product entries are at
most 3·2⁴² ≈ 1.3·10¹³; rounded |Rᵢⱼ| ≤ 16384 (measured over all poses); |cᵢ| ≤ 3·1024 = 3072, so d ≤ 3072; N ≤
2·(64·16·3072 + 3072·256)² ≈ 3.1·10¹³; (256·d)² ≤ 6.2·10¹¹; nothing near 2⁶³ ≈ 9.2·10¹⁸; no platform floating point or
trigonometry decides anything (one test compares the table with `sin`). **Testing**: XCTest and Swift Testing through
`swift test --package-path Packages/ExperiencesRound02 --filter StarlightSurveyors`. **Target platform**: macOS host for
tests; iOS 26.0+ for the app later. **Project type**: SwiftPM library target inside the experience collection package
of the single app (ADR-0009 D-06). **Performance**: a report projects at most 24 stars at at most 6 + 1 poses (one basis
of two 3 × 3 products, 54 multiplications, per pose; 9 per star), about 7 · (54 + 24 · 20) ≈ 3 700 integer
operations; a puzzle move list
holds at most 9 moves; a 500-run test stays well under 10 s (each test under 10 s). **Constraints**: additive (no
existing module changes); reason codes `r02-g25.*`; the dependency audit's denylist
(`projectm|milkdrop|presetlibrary|capturekit|captureui|cflashlimiter`, case-insensitive, in
`scripts/audit_showcase_dependencies.py`) is avoided, including identifiers such as `projectMatrix` or `projectMany`
that contain `projectm` (use `projection…`, `camera…`); the filter word `StarlightSurveyors` matches no other game's
names (`StarlitCartouche` does not contain it). **Scale/Scope**: 5 source files, 6 test files, about 50 tests. **Seed
convention**: a level's seed is a `UInt64` stored in the level and in its records; nothing in the kernel draws random
numbers; fixtures use `SeededRandom(seed: 2_541)`, neighbouring-input checks seed 2_546. **CPU reference**: the
alignment report is the CPU reference the renderer of R02-G25-03 will consume; no shader interface in this feature.
**Dependency graph**: `StarlightSurveyorsCore` → {VisualCoreSimulation, VisualCoreMath}; `StarlightSurveyorsCoreTests` →
{StarlightSurveyorsCore, VisualCoreSimulation, VisualCoreMath}; no other game, no rendering, no ProjectM. **CI**: the
`round02-host-tests` job's half b filter gains `|StarlightSurveyors` after `CrystalQuarry` (research R14). **Local
round-two filters**: `StarlightSurveyors` joins chunk 1, so its filter becomes
`VoxelOrigami|MyceliumArchitect|ErosionPainter|CrystalQuarry|StarlightSurveyors`; the baselines run with the unchanged
five filters on the committed tree before the targets exist.

No NEEDS CLARIFICATION remains.

## Constitution Check

*GATE: Must pass before Phase 0 research. Re-check after Phase 1 design.*

- **I Proven Renderer Only** — PASS: no GPU code; nothing renders in this feature.
- **II App-Neutral Public API** — PASS: game rules stay in the experience package; VisualCore API unchanged; puzzle
  contract, seeded random and SHA-256 consumed from VisualCore. All components belong to `StarlightSurveyorsCore`.
- **II-a Preserve the Reference and Prove It** — PASS: no shared seam changes; the seven-step reference regression runs
  in two chunks.
- **III Explicit GPU Lifecycle and Thread Ownership** — PASS: not applicable.
- **IV Host-Testable Domain Logic, Test-First** — PASS: pure Core with host tests; deterministic projections from a
  literal integer table, explicit seeds, no floating point or platform trigonometry in the rules, bounded loops
  (≤ 7 poses × 24 stars), an independent reference implementation in the tests.
- **V Implementation Before Devices** — PASS: no device work.
- **VI Evidence Over Assertion** — PASS: every task verified by a `run-check` record; agent reports retested by the
  lead.
- **VII Native, Accessible UI** — PASS: no UI here; every star, lens, gimbal, checkpoint, angle, zoom, position, depth,
  residual and action count named in words (FR-R02G2501-013).
- **VIII Public Apple APIs, Privacy and Truthful Capabilities** — PASS: Foundation only; no network or data collection.
- **IX Bounded Untrusted Input** — PASS: every level value is a bounded integer range; versioned stored form re-checked
  on decode.
- **X Licensing and Provenance** — PASS: the project's own archived design; original code; the sine table computed by
  the project; no star catalogue or third-party data.
- **XI One App and Stable Experience Identity** — PASS: experience R02-G25 (`r02-g25.starlight-surveyors`) inside the
  single app; no app target.
- **XII One Purchase and No Advertising** — PASS: free tier; no store, ads or tracking code.
- **XIII Code-Driven Visuals** — PASS: no art; the report is the data the renderer will draw.

Post-design re-check: PASS (no violations; Complexity Tracking empty).

## Project Structure

### Documentation (this feature)

```text
specs/541-starlight-surveyors-playable-rule-kernel/
├── spec.md, plan.md, research.md, data-model.md, quickstart.md, contracts/api.md
├── checklists/
└── tasks.md            (/speckit-tasks)
```

### Source Code (repository root)

```text
Packages/ExperiencesRound02/Package.swift                        edit  + product, Core and test targets (lead)
Packages/ExperiencesRound02/StarlightSurveyors/Core/
  StarlightSurveyorsError.swift            new   reason codes r02-g25.* (lead)
  StarlightSurveyorsSky.swift              new   sine table, pose, basis, camera, projection, judge, report (lead)
  StarlightSurveyorsLevel.swift            new   level, ranges, refusals, words, stored form (lead)
  StarlightSurveyorsPlay.swift             new   stages, actions, records, undo, redo, replay (B)
  StarlightSurveyorsPuzzle.swift           new   R02-F23 PuzzleRules (C)
Packages/ExperiencesRound02/StarlightSurveyors/CoreTests/
  StarlightSurveyorsFixtures.swift         new   seeded constructed levels with known pose sequences (lead)
  StarlightSurveyorsLevelTests.swift       new   ranges, refusals, stored form, hand cases, words (lead)
  StarlightSurveyorsSkyTests.swift         new   table, independent reference on 500 seeded runs, boundaries (A)
  StarlightSurveyorsPlayTests.swift        new   (B)
  StarlightSurveyorsPuzzleTests.swift      new   (C)
  StarlightSurveyorsInvariantTests.swift   new   nine named source invariants (D)
.github/workflows/ci.yml                                         edit  half b filter + StarlightSurveyors (lead)
docs/architecture/starlight-surveyors.md (new), Packages/ExperiencesRound02/README.md, docs/automatedtesting.md (lead)
```

**Structure Decision**: the experience module `Packages/ExperiencesRound02/StarlightSurveyors` of ADR-0009 (the source's
`Apps/StarlightSurveyors` and `Packages/GameModules/StarlightSurveyorsCore` superseded); this feature adds only its Core
and CoreTests. The table, pose, basis, camera coordinates, projection, judge and report live in `StarlightSurveyorsSky`,
and the puzzle contract is `StarlightSurveyorsPuzzle`. No XcodeGen, app target, scheme or catalog change.

**Migration**: none (schema 1 is new). **Rollback**: revert the feature's commits; the targets are additive and the
one-word CI filter edit reverts with them.

## Parallel work

Lead: package, error, sky, level and fixtures first (the shared files); then agents A (sky tests with an independent
reference written from the spec's clarifications only: its own copy of the 19-entry table, closed-form entries of
Rz·Ry·Rx, rounding by a separately written helper, rational comparisons arranged differently, compared on 500 seeded
runs), B (play), C (puzzle) and D (invariants) in parallel, each writing only its own new files in an isolated package
copy; agents compile but run no tests while the lead's runs are going; the lead retests every agent result and records
checks after every agent has reported. Shared files (package manifest, ci.yml, error, sky, level, fixtures, docs) stay
with the lead.

## Complexity Tracking

None.
