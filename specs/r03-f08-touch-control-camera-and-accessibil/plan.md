# Implementation Plan: R03-F08 — Touch control, camera and accessibility adapter (Round 3)

**Branch**: `r03-f08-touch-control-camera-and-accessibil` (spec directory only; work on `main`) | **Date**: 2026-12-02 |
**Spec**: [spec.md](spec.md)

## Summary

This feature adds pure adapters for touch, camera and accessibility, built on features 222 and 226 and on R03-F06's
picker. The new pieces:

| Piece | Module | What it does |
|---|---|---|
| `BoundedOrbit` and `CameraGestureMap` | VisualCoreScenes | Limits, an authored view, reset, gesture deltas, and Reduce Motion through `transitionDuration` |
| `SceneControls` | VisualCoreScenes | Object descriptions, pick → action, a VoiceOver element model with projected frames, and dials (`AssistiveStep` plus `ControlHistory`) |
| `SceneAccessibility` | VisualCoreUI | Builds `UIAccessibilityElement`s from the model |
| `vc/clue3d.glsl` and `SurfaceClue` | VisualCoreRendering (GLSL), VisualCoreParameters (CPU twin) | Triplanar clues on surfaces |
| `HUDScale` | VisualCoreExperience | Text-size step → scale factor and touch target |

The camera, arbiter, planners, preferences and clue functions are reused unchanged. The decisions are recorded in
research.md §0 and in the spec's clarifications.

## Technical Context

| Item | Value |
|---|---|
| Language/Version | Swift 6; GLSL ES 3.00 |
| Primary Dependencies | VisualCoreScenes (`OrbitCamera`, `ScenePicker`, `AssistiveStep`, `ControlHistory`, `GestureOutcome`); VisualCoreSimulation (`transitionDuration`); VisualCoreParameters (`ClueReference`); VisualCoreUI (UIKit accessibility); VisualCoreRendering (GLSL library, `FullScreenShaderScene`) |
| Storage | None. Camera state is presentation and is not persisted by this feature. |
| Host tests | `swift test --package-path Packages/VisualCore --filter "VisualCoreScenesTests\|VisualCoreParametersTests\|VisualCoreExperienceTests"` |
| Simulator tests | `VisualCoreUITests/SceneAccessibilityTests` and `VisualCoreRenderingTests/SurfaceClueTests` on iOS 27.2 and 26.5 |
| Target Platform | iOS 26+, with a macOS host for the pure modules |
| Performance Goals | Building the model for 1,024 objects under 5 ms on the host (measured, not asserted). Each test class under 30 s. |
| Constraints | No inertia. No change to existing types. Public Apple APIs only. |
| Scale/Scope | 6 source files (1 GLSL), 6 test files, 1 audit, Package.swift edits |

## Constitution Check

| Principle | Check | Result |
|---|---|---|
| I Proven renderer only | GLSL ES 3.00 library function on the existing renderer. | PASS |
| II App-neutral public API | General, documented, in the baseline. | PASS |
| II-a Preserve the reference | Untouched; the reference regression runs in two chunks. | PASS |
| III GPU lifecycle and threads | The model is pure; UIKit elements are built on the main actor. Frame tests destroy their hosts. | PASS |
| IV Host-testable, test-first | Pure parts are host-tested; UI and GLSL parts are tested on the simulators. | PASS |
| V Implementation before devices | Gesture feel, speech and audits wait for devices. | PASS |
| VI Evidence over assertion | Read-back of accessibility elements, clue parity, run-checks. | PASS |
| VII Native, accessible UI | VoiceOver labels, values, adjustable actions, custom actions, Reduce Motion, Dynamic Type. | PASS |
| VIII Public APIs, privacy | `UIAccessibilityElement`, `UIAccessibilityCustomAction`, `UIFontMetrics`. | PASS |
| IX Bounded untrusted input | 1,024 objects; ranges validated; non-finite gestures ignored. | PASS |
| X Licensing and provenance | Original code. The clue shapes are reused (MIT-attributed distance functions, already recorded). | PASS |
| XI One app | No target change. | PASS |
| XII One purchase, no advertising | Unaffected. | PASS |
| XIII Code-driven visuals | Clues are drawn by code. | PASS |

Post-design re-check: unchanged, all PASS.

## Architecture

```text
touch → GestureArbiter (226) → [GestureOutcome] → CameraGestureMap.apply(outcome, to: &BoundedOrbit)
                                                   → BoundedOrbit.camera → OrbitCamera (existing) → view, projection, rays
tap → ScenePicker.pick (R03-F06) → PickResult.id → SceneControls.action(for:) → game handler(id, action)
SceneControls.elements(camera:aspect:viewport:pickables:) → [SceneElement] (label, value, traits, actions, frame, hidden)
   → SceneAccessibility.elements(model, container, handler) (VisualCoreUI) → UIAccessibilityElement[]
DialControl (AssistiveStep + ControlHistory) ← increment/decrement actions
fragment shader #include "vc/clue3d.glsl" → vc_clueSurface(objPos, normal, cell, shape, pattern, aa) ⇄ SurfaceClue (CPU)
HUDScale.factor(step:maximum:) / minimumTarget(step:maximum:)
```

Package changes:

- `VisualCoreUI` and `VisualCoreUITests` gain `.product(name: "VisualCoreScenes", package: "VisualCore")`.
- `VisualCoreExperience` already depends on VisualCoreSimulation, which is all `HUDScale` needs: only arithmetic.
- `VisualCoreParameters` keeps no dependencies, because `SurfaceClue` uses `SIMD3<Double>`.

## Project Structure

```text
Packages/VisualCore/Sources/VisualCoreScenes/BoundedOrbit.swift                         new  (agent A)
Packages/VisualCore/Sources/VisualCoreScenes/SceneControls.swift                        new  (agent A)
Packages/VisualCore/Tests/VisualCoreScenesTests/BoundedOrbitTests.swift                 new  (agent A)
Packages/VisualCore/Tests/VisualCoreScenesTests/SceneControlsTests.swift                new  (agent A)
Packages/VisualCoreRendering/Sources/VisualCoreUI/SceneAccessibility.swift              new  (agent B)
Packages/VisualCoreRendering/Tests/VisualCoreUITests/SceneAccessibilityTests.swift      new  (agent B)
Packages/VisualCoreRendering/Sources/VisualCoreRendering/GLSL/vc/clue3d.glsl            new  (agent C)
Packages/VisualCore/Sources/VisualCoreParameters/SurfaceClue.swift                      new  (agent C)
Packages/VisualCore/Tests/VisualCoreParametersTests/SurfaceClueTests.swift              new  (agent C)
Packages/VisualCoreRendering/Tests/VisualCoreRenderingTests/SurfaceClueParityTests.swift new (agent C)
Packages/VisualCore/Sources/VisualCoreExperience/HUDScale.swift                         new  (agent D)
Packages/VisualCore/Tests/VisualCoreExperienceTests/HUDScaleTests.swift                 new  (agent D)
Packages/VisualCoreRendering/Package.swift; ShaderBundleTests.swift (includes list)      modify (lead)
docs/architecture/controls-audit-round3.md                                              new  (lead)
```

No XcodeGen change. Interfaces: [contracts/controls-api.md](contracts/controls-api.md). Data:
[data-model.md](data-model.md).

## Fail-closed paths and numeric stability

- **Validation errors:**
  - Limits and descriptions are validated when they are built, and refused with a `SceneControlError` reason code
    (`r3-f08.*`).
  - `HUDScale` refuses a non-finite or out-of-range maximum.
- **Gesture input:** non-finite gesture values and gestures the scene has not enabled are ignored. A pinch scale ≤ 0
  is ignored.
- **Camera limits:** yaw, pitch and distance are clamped after every operation, so the orbit can never leave its
  limits.
- **Frames:** corners with clip w ≤ 1e-9 count as behind the camera. The frame is clipped to the viewport.
- **Clues:** `fract` is applied to `q / cell` with `cell > 0`. The dominant axis has a fixed tie order (x, then y,
  then z) so the same input always picks the same face.

## Tests and commands

| Run-check | Command |
|---|---|
| `host-controls` | `swift test --package-path Packages/VisualCore --filter "VisualCoreScenesTests\|VisualCoreParametersTests\|VisualCoreExperienceTests"` |
| `ui-27`, `ui-26` | `scripts/xcodebuild_package.py --package Packages/VisualCoreRendering --scheme VisualCoreRendering-Package --destination sim-27.2\|sim-26.5 --action test --only-testing VisualCoreUITests/SceneAccessibilityTests --only-testing VisualCoreRenderingTests/SurfaceClueParityTests` |
| Regression | `baseline-host`, `baseline-rendering-27`, `rendering-27`, `rendering-26`, `host-full`, `public-api`, `documented-api`, `reference-1`, `reference-2`, `script-tests`, `docs` |

Fixtures are fixed scenes and gesture sequences written in the tests. Device automation (gesture feel, VoiceOver
speech, `VC_RUN_AUDITS=1`) is prepared as `{device}` tasks after ImplementationLock-100.

## Memory budget

- The model holds one element per described object, at most 1,024.
- The clue frames are 128 × 128 RGBA8.

## Rollback

Revert the commits. All files are additive, plus the two Package.swift dependency lines and one entry in the
includes list.

## Parallel work and ownership

| Owner | Files |
|---|---|
| Agent A | BoundedOrbit, SceneControls and their tests |
| Agent B | SceneAccessibility and its tests (after A's contract types are fixed) |
| Agent C | clue3d.glsl, SurfaceClue and both clue tests |
| Agent D | HUDScale and its tests |
| The lead | Package.swift, ShaderBundleTests includes, the audit, the documents, runs and commits |

## Pre-mortem (all Round 3 families)

If Round 3 controls fail, this is where each family would likely break, and what catches it:

| Family | Likely failure | Caught by |
|---|---|---|
| Wave mathematics | A dial unreachable by VoiceOver | The dial control and adjustable elements |
| Chromatic logic | States told apart only by colour | Surface clues and their difference test |
| Temporal puzzles | Focus on hidden ghosts | Hidden elements |
| Crystal solids | The camera flips over the pole | Pitch limits |
| Any family | Camera moves under Reduce Motion | `transitionDuration` returns 0 |

Not covered here: gesture feel on devices, real VoiceOver speech, and the system accessibility audits. These are in
the device campaign.

## Complexity Tracking

Two dependency lines: VisualCoreUI and VisualCoreUITests gain VisualCoreScenes. Both packages already resolve it
through VisualCoreRendering, so the lines only make the import explicit.
