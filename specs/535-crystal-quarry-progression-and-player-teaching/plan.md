# Implementation Plan: R02-G24-05 — Crystal Quarry: progression and player teaching

**Branch**: `535-crystal-quarry-progression-and-player-teaching` (spec directory only; work on `main`) |
**Date**: 2026-11-29 | **Spec**: [spec.md](spec.md)

## Summary

Give Crystal Quarry its teaching and progression, following Erosion Painter's R02-G23-05 (feature 525) in the same
package: in the host-tested Core a hint rule from the current plan (`CrystalQuarryHints.plan`: the certified witness's
next move while the plan equals the plan after a prefix of the witness's moves and the actions left cover the rest,
otherwise a bounded breadth-first search of at most min(actions left, 2) legal moves of `CrystalQuarryPuzzle`, at most
2,000 plans judged; a split's `select(plane)` first when its plane is not the selected one) and its three levels (the
kind of step, where, the exact step), the failure explanation (energy, cleaved, carried, collapse, buried), the
tutorial steps (levels 1 … 3: cleave, lift, recover), progress with stars, the daily level (× 3) and the practice mode
(budget 24); the adapter gains `level.select`, `mode.daily`, `mode.practice`, `mode.campaign` and `tutorial.dismiss`,
`level.next` stops wrapping, the digest domain becomes `"r02-g24.crystal-quarry.v2"` and the snapshot becomes schema 2
with a migration from 1; the presenter shows the tutorial, hints (searched off the main actor with a generation
counter), failure text, stars, bands and modes in the panel.
Research: [research.md](research.md). Data: [data-model.md](data-model.md). API: [contracts/api.md](contracts/api.md).
Quickstart: [quickstart.md](quickstart.md).

## Technical Context

**Audit (2026-11-29)**: the gate starts after R02-G24-04 is recorded. After R02-G24-03 (its tasks committed) and
R02-G24-04 (planned: picker, stroke, gesture controller, view orbit, previews), `CrystalQuarryCore` (Core,
Core/Content, Core/Presentation, CoreTests) and `CrystalQuarryExperience` (Experience, ExperienceTests) exist in
`Packages/ExperiencesRound02/Package.swift` and are linked by `project.yml`; no new target. The generator sets the
tutorial flag on levels 1 … 3; the adapter dismisses the kernel's tutorial stage at opening
(`CrystalQuarryExperienceCore.freshPlay(of:)`), and `CrystalQuarryExperienceCore.generated(number:)` gives each level's
certified `CrystalQuarryGeneratedLevel` (its `solution.moves`: the minimal plan as puzzle moves, planes named; its
`solution.actions`: the same with a `select` before each split on an unselected plane, then `commit`), so the hint and
the stars read the certified plan without re-solving. A commit report depends only on the plan
(`CrystalQuarryRock.report(level, plan:)`), and `CrystalQuarryPlan` keeps splits in order and lifts sorted, so plan
equality is exactly the spec's "splits in order, lifts as a set" and the hint search judges plans exactly;
`CrystalQuarryPuzzle(level:).moves(in:)` gives the legal moves in the fixed order and `apply(_:to:)` the next position.
The adapter keeps the lift fraction, committedAt, the quality tier and (after R02-G24-04) the preview, the inspected
cell and the orbit outside the play (presentation). The presenter's fixed `CrystalQuarryPresenter.tutorial` sentence
and its failure line (`CrystalQuarryMirror.failureText`: the description and a full stop) are replaced by the Core's
step text and explanation. The kernel invariant test (INV-01 in `CrystalQuarryInvariantTests`) scans every `.swift`
file directly in `Core/` for clock and random tokens (at least 4 files), so the two new Core files are scanned too,
which they pass by design.
**Language/Version**: Swift 6. **Primary dependencies**: the Crystal Quarry Core (`CrystalQuarryRock`,
`CrystalQuarryPlay`, `CrystalQuarryLevel`, `CrystalQuarryPuzzle`, the certified catalog), VisualCoreExperience
(controls, snapshot migrations). No new package, target, GLSL, Objective-C++ or VisualCore API.
**Testing**: host `swift test --package-path Packages/ExperiencesRound02 --filter CrystalQuarry`; simulator package
tests on sim-27.2; the app unit tests; regression; script tests alone. Seed 2_535.
**Performance**: a hint search judges at most 2,000 plans (at most 17 legal moves on any catalog plan, so a two-action
space of at most 17 + 17 × 17 = 306; at most 198 distinct plans counted within two actions; one commit report on a
lattice of at most 8 × 6 on the catalog; the search is off the main actor); following exact hints from a level's start
replays the certified witness with no search; no wall-clock assertion on CI.
**Constraints**: the core reads no clock (the date comes as an action); practice budget 24 (the kernel's maximum,
`CrystalQuarryLevel.budgets.upperBound`) on a copy of the level; hints read only; tests under 10 s.

No NEEDS CLARIFICATION remains.

## Constitution Check

| Principle | Result |
|---|---|
| II App-neutral API | PASS — game code stays in ExperiencesRound02; VisualCore unchanged. |
| IV Host-testable | PASS — hints, failure text, tutorial, progress and modes in the Core with host tests. |
| V Implementation before devices | PASS — no device work. |
| VII Determinism | PASS — no clock in the core; daily level from the date action; bounded search in a fixed order. |
| IX Bounded input | PASS — level numbers, dates and modes validated; schema migration refuses damaged and newer payloads. |
| XII One purchase, no advertising | PASS — every level free (R02-G24 is a free experience); locked means not yet won. |

Post-design re-check: PASS.

## Project Structure

```text
Packages/ExperiencesRound02/CrystalQuarry/Core/CrystalQuarryHints.swift                         new   hint rule and search, hints, failure explanation (agent B)
Packages/ExperiencesRound02/CrystalQuarry/Core/CrystalQuarryProgress.swift                      new   progress, stars, bands, daily, mode, tutorial steps (agent C)
Packages/ExperiencesRound02/CrystalQuarry/Core/Presentation/CrystalQuarryExperienceCore.swift   edit  actions, modes, digest v2, schema 2, migration (lead)
Packages/ExperiencesRound02/CrystalQuarry/Core/Presentation/CrystalQuarryScenarios.swift        edit  new controls, nextLevel(after:) and level.next without wrap, regenerated manifest (lead)
Packages/ExperiencesRound02/CrystalQuarry/scenario-manifest.json                                edit  regenerated (UPDATE_SCENARIO_MANIFEST=1) (lead)
Packages/ExperiencesRound02/CrystalQuarry/CoreTests/{CrystalQuarryHintsTests (B), CrystalQuarryProgressTests (C)}.swift      new
Packages/ExperiencesRound02/CrystalQuarry/CoreTests/CrystalQuarryProgressionCoreTests.swift                                   new (lead)
Packages/ExperiencesRound02/CrystalQuarry/CoreTests/CrystalQuarryExperienceCoreTests.swift (and any test pinning the control list, schema or wrap)  edit (lead)
Packages/ExperiencesRound02/CrystalQuarry/Experience/{CrystalQuarryPresenter, CrystalQuarryControls}.swift                    edit (lead)
Packages/ExperiencesRound02/CrystalQuarry/CoreTests/CrystalQuarryPanelWinTests.swift (R02-G24-04)                             edit (lead: panel model keeps level.next semantics)
Packages/ExperiencesRound02/CrystalQuarry/ExperienceTests/CrystalQuarryExperienceIdentityTests.swift                          edit (lead: schema 2, 15 controls, tutorial step text)
Packages/ExperiencesRound02/CrystalQuarry/ExperienceTests/CrystalQuarryTeachingTests.swift                                    new (agent D)
docs/architecture/crystal-quarry.md, Packages/ExperiencesRound02/README.md, docs/automatedtesting.md   edit (lead)
```

**Changed existing assertions** (spec clarification on tests, only these): `CrystalQuarryExperienceCoreTests`
(`actionIDs` and `ids.count == 10` → 15, `schemaVersion == 1` → 2, `digestDomain` v1 → v2, the "100 wraps to 1"
`level.next` case → refused `r02-g24.locked`, the manifest's control list), `CrystalQuarryExperienceIdentityTests`
(schema, action ids, `CrystalQuarryPresenter.tutorial` → the step text), and any R02-G24-04 test
(`CrystalQuarryViewOrbitTests`, `CrystalQuarryPanelWinTests`, `CrystalQuarryGestureControllerTests`) that pins the
control list, the schema or the wrap.

**Dependency graph**: hints and progress (independent) → adapter (digest v2, schema 2, new controls) → scenarios and
manifest → presenter and panel → teaching tests. **Migration**: snapshot schema 1 → 2 (levels 1 … the restored level
open, no won levels, campaign mode, tutorial at `cleave` on levels 1 … 3, else `done`, the records replayed exactly);
the schema-example rule applies only at the X gate. **Rollback**: revert the commits; schema 2 payloads would then be
refused as newer, the documented behaviour. **CI**: the existing `ci` workflow's round02 half b filter already includes
`CrystalQuarry`; no new job.

## Implementation order

1. Baselines after R02-G24-04 is recorded (host, timing, round-two host chunks 1, 2, 3c, 3e, 3f).
2. Hints, hint search and failure explanation (agent B) and progress, stars, daily, mode and tutorial steps (agent C)
   in parallel, each with its host tests.
3. Adapter (schema 2, digest v2, progression controls), scenarios and regenerated manifest, progression core tests and
   the changed assertions (lead).
4. Presenter and panel teaching, progression and modes (lead); simulator teaching tests (agent D) on sim-27.2.
5. Docs and the round-two host chunks (Crystal Quarry runs in chunk 1, `VoxelOrigami|MyceliumArchitect|ErosionPainter|
   CrystalQuarry`).
6. No Stage One breakage (app unit, experiences, host full, rendering 26 and 27), reference regression chunks 1 and 2,
   script tests alone.
7. Converge, README, record.

## Parallel work

Agents B (hint rule and search, hints, failure explanation) and C (progress, stars, bands, daily, mode, tutorial) draft
in parallel in isolated copies; the lead edits the adapter and scenarios against their contracts, then the presenter
and panel; agent D writes the simulator tests with the presenter's exact texts in its brief; the lead runs every check
and records only after every agent has reported and every draft is retested in the repository.

## Complexity Tracking

None.
