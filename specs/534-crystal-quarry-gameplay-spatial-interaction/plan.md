# Implementation Plan: R02-G24-04 — Crystal Quarry: gameplay spatial interaction

**Branch**: `534-crystal-quarry-gameplay-spatial-interaction` (spec directory only; work on `main`) | **Date**:
2026-11-29 | **Spec**: [spec.md](spec.md)

## Summary

Add Crystal Quarry's gestures on the pattern of feature 524: an analytic picker over the drawn camera (lifted pieces at
their drawn height, gems, cells on the slab's front face), a gesture controller (cleavage strokes that select and
split; taps that lift, put back or inspect; piece presses that preview ghost lifts; second-finger orbit; double-tap
reset) with feature 524's constants, a stroke classifier that reads directions and planes in lattice coordinates on the
front face (clarification Q2), a bounded view orbit with a re-fitted camera, previews computed by applying the kernel's
own `apply` to a copy of the play, ghost fractures, ghost lifts and an inspection ring in the scene, panel additions and
the presenter wiring. Research: [research.md](research.md). Data: [data-model.md](data-model.md). API:
[contracts/api.md](contracts/api.md). Quickstart: [quickstart.md](quickstart.md).

## Technical Context

**Language/Version**: Swift 6. **Dependencies**: as feature 533 (no new products). **Core**: `CrystalQuarryPicker`,
`CrystalQuarryStroke`, `CrystalQuarryGestureController` and `CrystalQuarryViewOrbit` in
`Packages/ExperiencesRound02/CrystalQuarry/Core/Presentation/` (outside the kernel scans of `Core/` and
`Core/Content/`); the snapshot gains the preview (actions, split record, previewed report and verdict, or refusal), the
inspected cell and the orbit as presentation state, never in the digest; the geometry draws ghost fractures (dashed
zigzags), ghost lifts (dashed outlines) and an inspection ring; the camera takes the orbit. **Experience**: the
presenter routes pointer events through the controller, applies kernel actions through the adapter and presentation
actions locally; the panel gains "Inspect at cursor", "Inspect: none" and "Reset view" buttons (buttons only, never a
segmented picker, the R02-G21-09 lesson). **Testing**: host scripted pointer sequences (picker and stroke classifier
against an independent computation on 500 cases from seed 2_524, controller state machine, orbit fit at every aspect,
previews equal the kernel's on 200 cases, all 100 witnesses won through panel actions in 10 tests of 10 levels);
simulator wiring tests through the experience's pointer entry (12 cases). **Performance**: picking is O(cells +
gems) per touch (at most 120 cells and 16 nodes on catalog lattices); a preview applies at most two kernel actions to a
copy of the play (one report each). **Constraints**: additive; snapshot schema stays 1; only event timestamps are read;
constants equal feature 524's; no new kernel action. **Prerequisite**: R02-G24-01, R02-G24-02 and R02-G24-03 recorded
(the adapter, snapshot, geometry and presenter of feature 533 exist).

No NEEDS CLARIFICATION remains.

## Constitution Check

| Principle | Result |
|---|---|
| I Proven Renderer Only | PASS — ghosts and rings use feature 533's programs. |
| II App-Neutral Public API | PASS — all in the experience package; no VisualCore API change. |
| II-a Preserve the Reference and Prove It | PASS — reference regression in two chunks. |
| III GPU Lifecycle | PASS — unchanged. |
| IV Host-Testable Domain Logic, Test-First | PASS — picker, stroke, controller and orbit are pure and host-tested. |
| V Implementation Before Devices | PASS — touch feel and latency are a `{device}` task. |
| VI Evidence Over Assertion | PASS — run-check records. |
| VII Native, Accessible UI | PASS — panel parity; no hue-only cues. |
| VIII Public Apple APIs, Privacy | PASS — no telemetry. |
| IX Bounded Untrusted Input | PASS — non-finite input is empty space. |
| X Licensing and Provenance | PASS — original code. |
| XI One App | PASS — the candidate only; available at X-R02-G24. |
| XII One Purchase, No Advertising | PASS — free. |
| XIII Code-Driven Visuals | PASS — ghosts are generated geometry. |

Post-design re-check: PASS.

## Project Structure

```text
Packages/ExperiencesRound02/CrystalQuarry/Core/Presentation/CrystalQuarryPicker.swift               new  (agent A)
Packages/ExperiencesRound02/CrystalQuarry/Core/Presentation/CrystalQuarryStroke.swift               new  (agent A)
Packages/ExperiencesRound02/CrystalQuarry/Core/Presentation/CrystalQuarryGestureController.swift    new  (agent B)
Packages/ExperiencesRound02/CrystalQuarry/Core/Presentation/CrystalQuarryViewOrbit.swift            new  (lead)
Packages/ExperiencesRound02/CrystalQuarry/Core/Presentation/CrystalQuarrySceneSnapshot.swift        edit preview, inspection, orbit (lead)
Packages/ExperiencesRound02/CrystalQuarry/Core/Presentation/CrystalQuarrySceneGeometry.swift        edit ghosts, ring, orbit camera (lead)
Packages/ExperiencesRound02/CrystalQuarry/Core/Presentation/CrystalQuarryExperienceCore.swift       edit preview helper via the kernel (lead)
Packages/ExperiencesRound02/CrystalQuarry/CoreTests/CrystalQuarryViewOrbitTests.swift               new  orbit fit, snapshot and geometry additions (lead)
Packages/ExperiencesRound02/CrystalQuarry/CoreTests/CrystalQuarryPickerTests.swift                  new  picker and stroke (agent A)
Packages/ExperiencesRound02/CrystalQuarry/CoreTests/CrystalQuarryGestureControllerTests.swift       new  (agent B)
Packages/ExperiencesRound02/CrystalQuarry/CoreTests/CrystalQuarryPanelWinTests.swift                new  all 100 witnesses through panel actions (lead)
Packages/ExperiencesRound02/CrystalQuarry/Experience/CrystalQuarryPresenter.swift, CrystalQuarryBoardScene.swift, CrystalQuarryControls.swift  edit (agent C)
Packages/ExperiencesRound02/CrystalQuarry/ExperienceTests/CrystalQuarryGestureWiringTests.swift     new  simulator (agent C)
docs/architecture/crystal-quarry.md, Packages/ExperiencesRound02/README.md, docs/automatedtesting.md  edit (lead)
```

**Migration**: none. **Rollback**: revert the feature's commits.

## Implementation order

1. Baselines after R02-G24-03 is recorded. 2. Orbit, snapshot and geometry additions, preview helper (lead), host tests.
3. Picker and stroke (agent A) and controller (agent B) in parallel. 4. Panel-win tests (lead). 5. Presenter, scene and
panel wiring with simulator wiring tests (agent C). 6. Docs, chunks, chain, reference, script tests. 7. Converge.

## Complexity Tracking

None.
