# Implementation Plan: R02-G25-04 — Starlight Surveyors: gameplay spatial interaction

**Branch**: `544-starlight-surveyors-gameplay-spatial-interaction` (spec directory only; work on `main`) | **Date**:
2026-11-29 | **Spec**: [spec.md](spec.md)

**Input**: Feature specification from `specs/544-starlight-surveyors-gameplay-spatial-interaction/spec.md` (clarified,
session 2026-11-29, five answers).

## Summary

Add Starlight Surveyors' gestures on the pattern of feature 534: an analytic picker over the drawn camera (sprites —
tray markers, edge markers, designated stars, bright stars with their halo, plain stars, drawn sky anchors —, then the
checkpoint pips and the zoom dial segments on the gauge plate, then the lens rings, then the plate and bezel as empty
space that hides the rings, then the three gimbal rings by their projected centre circles sampled every 1°;
clarification Q1), a sweep reader that turns a ring drag into whole steps (the finger's bearing around the projection P
of O = (0, 0, 1.0), unwrapped, a 24-point dead zone, 15° per step, truncated toward zero, counter-clockwise +1;
clarification Q2), a pinch reader (decided once against the 0.8 … 1.25 band before 16 points of mean travel, ln(ratio)
/ ln 1.25 steps), a gesture controller (ring drags that preview and send `gimbal.turn [axis, ±1]` one per step, pinches
and dial taps or presses that send `zoom.step [±1]`, pip taps and presses that lock or unlock, taps that inspect a star,
a lens, a gimbal or a checkpoint, second-finger orbit with the third finger ignored, double-tap reset) with feature
534's constants, a bounded view orbit whose camera keeps the authored field of view and moves the eye back to keep
feature 543's box in view, previews computed by applying single steps to a copy of the play with the kernel's own
`apply` and stopping at the first refusal, a ghost ring, hollow previewed stars and outlines in the scene (existing
materials; no GLSL change), panel additions (Inspect: next star, next lens, gimbal x, y, z, checkpoint, Inspect: none,
Reset view) and the presenter wiring with a refusal log. Research: [research.md](research.md). Data:
[data-model.md](data-model.md). API: [contracts/api.md](contracts/api.md). Quickstart: [quickstart.md](quickstart.md).

## Technical Context

**Language/Version**: Swift 6. **Dependencies**: as feature 543 (`VisualCoreMath`, `VisualCoreScenes` for
`PointerEvent` and `ScreenProjection`, `VisualCoreExperience`, `VisualCoreExperienceHost`; no new products).
**Core**: `StarlightSurveyorsPicker`, `StarlightSurveyorsSweep` (with `StarlightSurveyorsPinch`),
`StarlightSurveyorsGestureController` and `StarlightSurveyorsViewOrbit` in
`Packages/ExperiencesRound02/StarlightSurveyors/Core/Presentation/` (outside the kernel scans of `Core/` and
`Core/Content/`; the same target `StarlightSurveyorsCore`, so the kernel's internal change rule
`StarlightSurveyorsPlay.changed(_:pose:locks:by:)`, `spends(_:)`, `StarlightSurveyorsPose.degrees(_:)` and
`zoomWords(_:)` are reachable without new kernel API); the snapshot gains the preview
(`StarlightSurveyorsPreview`: the requested single-step actions, how many the kernel accepted, the pose, locks, report
and actions left after them, the stopping refusal), the grabbed ring, the inspected target
(`StarlightSurveyorsInspection`) and the orbit as presentation state, never in the digest or the payload; the geometry
draws the ghost ring (dashed, at the previewed angle), the previewed designated stars as hollow outlines, the grabbed
ring's outline, the previewed dial segment's outline and the inspection outline, and takes the orbit camera
(`camera(aspect:orbit:)`, the drawn eye for `isHiddenByPlate` and the sprite basis, the re-centred backdrop); the
adapter gains `preview(_:)`, `setPreview`, `clearPreview`, `grab`, `inspect`, `setOrbit` and `resetView`.
**Experience**: the presenter implements `pointer(_:viewSize:port:)` (reached through the shell's `handlePointer`),
routes pointer events through the controller with the drawn snapshot, the view size and its orbit, sends kernel actions
one at a time through the action port (a refused send drops the remaining steps), applies presentation actions to its
copy of the core through the adapter, logs refusals (bare code and level number, at most 64 entries) and exposes the
gesture state, grabbed ring, swept angle and steps, preview, inspection and orbit for diagnostics; the scene's geometry
key includes the orbit and the presentation state; the panel gains Inspect: next star, Inspect: next lens, Inspect:
gimbal x, y, z, Inspect: checkpoint, Inspect: none and Reset view (buttons only, never a segmented picker, the
R02-G21-09 lesson). **Testing**: host scripted pointer sequences — picker and sweep and pinch readers against an
independent computation on 500 cases from seed 2_544, the controller's 500 scripted gestures (taps, presses, drags,
pinches) against an independent computation of actions and inspected targets, the state machine's named paths, orbit
fit at every aspect, 200 previews equal to the kernel's report on the changed play, every refusal path named, all 100
witnesses won through panel actions in 10 tests of 10 levels; simulator wiring tests through the experience's pointer
entry (12 cases, iOS 27.2). **Performance**: picking is one projection per sprite, pip, dial segment and lens plus 3 ×
360 ring samples per touch-down (≤ 1 200 projections; at most 24 stars, 8 lenses, 6 pips, 7 segments); a preview applies
at most min(|steps|, actions left + 1) single actions to a copy of the play (≤ 25 kernel reports), recomputed only when
the step count changes. **Constraints**: additive; snapshot schema stays 1, digest domain
`r02-g25.starlight-surveyors.v1` unchanged; only event timestamps are read (no clock, no random source); shared
constants equal feature 534's; no new kernel action, no gesture for commit, undo or redo; no haptics or sound; no
ProjectM-denylisted names. **Prerequisite**: R02-G25-01, R02-G25-02 and R02-G25-03 recorded (kernel, content, adapter,
snapshot, geometry, camera and presenter of feature 543 exist; verified 2026-11-29: `4bd199548 R02-G25-03 record:
pass`).

No NEEDS CLARIFICATION remains.

## Constitution Check

*Gate before Phase 0 research; re-checked after Phase 1 design.*

| Principle | Result |
|---|---|
| I Proven Renderer Only | PASS — ghosts and outlines are geometry for feature 543's three programs; no GLSL change. |
| II App-Neutral Public API | PASS — all in the experience package; no VisualCore API or baseline change. |
| II-a Preserve the Reference and Prove It | PASS — reference regression in two chunks. |
| III GPU Lifecycle | PASS — unchanged; the scene rebuilds meshes on its key (orbit and presentation added). |
| IV Host-Testable Domain Logic, Test-First | PASS — picker, sweep, pinch, controller, orbit, preview host-tested. |
| V Implementation Before Devices | PASS — touch feel and latency are a `{device}` task. |
| VI Evidence Over Assertion | PASS — `run-check` records; agents' reports are retested. |
| VII Native, Accessible UI | PASS — panel parity, labelled buttons; no hue-only cue; audits wait for devices. |
| VIII Public Apple APIs, Privacy | PASS — no telemetry; the refusal log stays on the device. |
| IX Bounded Untrusted Input | PASS — non-finite input, bad sizes, unknown ids, third fingers ignored. |
| X Licensing and Provenance | PASS — original code; no third-party controls or art. |
| XI One App | PASS — the registered candidate only; available at X-R02-G25. |
| XII One Purchase, No Advertising | PASS — tier free; no purchase, ad or tracking path. |
| XIII Code-Driven Visuals | PASS — ghosts and outlines are generated geometry from the snapshot. |

Post-design re-check (after data-model.md and contracts/api.md): PASS — the design adds only presentation types in
`Core/Presentation/`, Experience edits and tests; the kernel, the digest and the schema are untouched.

## Project Structure

### Documentation (this feature)

```text
specs/544-starlight-surveyors-gameplay-spatial-interaction/
├── spec.md, plan.md, research.md, data-model.md, quickstart.md
├── contracts/api.md
├── checklists/
└── tasks.md             (speckit-tasks)
```

### Source Code (repository root)

```text
Packages/ExperiencesRound02/StarlightSurveyors/
├── Core/Presentation/StarlightSurveyorsPicker.swift             new   picker (agent A)
├── Core/Presentation/StarlightSurveyorsSweep.swift              new   sweep and pinch readers (agent A)
├── Core/Presentation/StarlightSurveyorsGestureController.swift  new   (agent B)
├── Core/Presentation/StarlightSurveyorsViewOrbit.swift          new   (lead)
├── Core/Presentation/StarlightSurveyorsSceneSnapshot.swift      edit  preview, grab, inspection, orbit (lead)
├── Core/Presentation/StarlightSurveyorsSceneGeometry.swift      edit  ghosts, outlines, orbit camera (lead)
├── Core/Presentation/StarlightSurveyorsExperienceCore.swift     edit  preview helper, presentation state (lead)
├── CoreTests/StarlightSurveyorsViewOrbitTests.swift             new   orbit, previews, snapshot, geometry (lead)
├── CoreTests/StarlightSurveyorsPickerTests.swift                new   picker, sweep, pinch (agent A)
├── CoreTests/StarlightSurveyorsGestureControllerTests.swift     new   (agent B)
├── CoreTests/StarlightSurveyorsPanelWinTests.swift              new   100 witnesses through the panel (lead)
├── Experience/StarlightSurveyorsPresenter.swift                 edit  pointer routing, refusal log (agent C)
├── Experience/StarlightSurveyorsInstrumentScene.swift           edit  orbit camera, geometry key (agent C)
├── Experience/StarlightSurveyorsControls.swift                  edit  Inspect buttons, Reset view (agent C)
└── ExperienceTests/StarlightSurveyorsGestureWiringTests.swift   new   simulator, 12 cases (agent C)
docs/architecture/starlight-surveyors.md, Packages/ExperiencesRound02/README.md,
docs/automatedtesting.md, README.md                              edit  (lead)
```

**Structure Decision**: the existing experience package layout of features 541 … 543 (pure logic in `Core/Presentation/`
with host tests in `CoreTests/`, iOS-only code in `Experience/` with simulator tests in `ExperienceTests/`). No
`Package.swift` change: new files join the existing targets `StarlightSurveyorsCore`, `StarlightSurveyorsCoreTests`,
`StarlightSurveyorsExperience` and `StarlightSurveyorsExperienceTests`. StarlightSurveyors already belongs to the
`round02-host-1` chunk filter and CI's round02 host half b (research R22), so no chunk or workflow change.

**Migration**: none (schema 1, digest unchanged). **Rollback**: revert the feature's commits.

## Implementation order

1. Baselines after R02-G25-03 is recorded. 2. Orbit, snapshot and geometry additions, preview helper and presentation
state in the adapter (lead), host tests (`host`). 3. Picker with sweep and pinch readers (agent A, `host-2`) and
controller (agent B, `host-3`) in parallel; shared files stay with the lead. 4. Panel-win tests (lead, `host-4`). 5.
Presenter, scene and panel wiring with simulator wiring tests (agent C, `sim-27`). 6. Docs, round02 chunks, rendering
27 and 26, experiences, host-full, reference regression in two chunks, script tests alone. 7. Converge until nothing is
appended; seal and record.

## Complexity Tracking

None.
