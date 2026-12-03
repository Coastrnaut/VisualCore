# Controls and accessibility audit for Round 3 (R03-F08)

**Date**: 2026-12-02 · **Gate**: R03-F08 · **Prior completions**: R02-F22
([feature 222](../../specs/222-spatial-controls-and-analytic-picking/spec.md)), R02-F26
([feature 226](../../specs/226-games-input-accessibility-haptics-contract/spec.md)), R03-F06 (`ScenePicker`) ·
**Specification**: [R03-F08](../../specs/r03-f08-touch-control-camera-and-accessibil/spec.md)

**Verdict:** Round 2 already provided the camera, the gesture arbiter, the feedback planners, the preferences and 2D
clues. The 26 Round 2 games each wrote their own orbit and controls, and none of them gave 3D objects shared
VoiceOver elements. Round 3 gets five shared adapters:

- a bounded orbit with a gesture map;
- object controls that map picks to actions and to a VoiceOver element model;
- a UIKit adapter for those elements;
- triplanar surface clues;
- a HUD scale that follows the player's text size.

These pass on the host and on the iOS 27.2 and 26.5 simulators. Gesture feel, VoiceOver speech and the system audits
are device items (T-R03F08-019).

## Control kinds and the pieces they use

| Control kind (catalog `design.controls`) | Games | Uses |
|---|---|---|
| Tune harmonics and phase (Wave mathematics) | 12 | **new** `DialControl` (`AssistiveStep` + `ControlHistory`, undoable), adjustable elements; **new** `BoundedOrbit` |
| Match spectral states (Chromatic logic) | 7 | **new** `vc_clueSurface` / `SurfaceClue` (shape and pattern clues on faces); object controls; existing `CodedStateSet` |
| Edit events in a loop (Temporal puzzles) | 3 | **new** element model hides objects behind the camera (ghosts); named actions; existing `ControlHistory` |
| Rotate, cut or exchange solids (Crystal solids) | 3 | **new** bounded orbit (pitch limits), object controls on picked crystals (R03-F06 `ScenePicker`); surface clues |

These existing pieces are reused unchanged:

| Area | Pieces |
|---|---|
| Camera and picking | `OrbitCamera`, `ScenePicker` |
| Gestures | `GestureArbiter` (gesture outcomes), `HandlePicker`, `HandleDrag` |
| Controls | `AssistiveStep`, `ControlHistory` |
| Motion and feedback | `transitionDuration` (Reduce Motion), `AnnouncementPlanner`, `HapticPlanner`, `ExperienceFeedback` |
| Preferences | `AccessibilityPreferences` |
| Clues | `ClueReference`, `vc/clue.glsl` |

## New pieces

| Piece | Module | Facts |
|---|---|---|
| `OrbitLimits`, `BoundedOrbit` | VisualCoreScenes | Clamps after every operation; authored view; `reset`; `isMoved`; produces `OrbitCamera`; reset lasts 0 s under Reduce Motion |
| `CameraGestureMap` | VisualCoreScenes | Drag Δtranslation × π/600 rad per point; pinch sets start distance ÷ scale; double tap resets; rotate only on opt-in; non-finite values ignored |
| `ObjectControl`, `SceneControls`, `SceneElement` | VisualCoreScenes | Pick → action; coverage reports undescribed and orphan ids; one element per control in declared order; frame from the 8 projected box corners; hidden when behind the camera or off screen (at most 1,024 controls) |
| `DialControl` | VisualCoreScenes | Reaches every step; each change recorded with its label; undo and redo |
| `SceneAccessibility` | VisualCoreUI | `UIAccessibilityElement`s with traits by kind, increment and decrement, custom actions, frames in container space; container action "Reset view" |
| `vc/clue3d.glsl`, `SurfaceClue` | VisualCoreRendering (GLSL), VisualCoreParameters | Dominant normal axis (ties broken x, then y, then z); cell p = 2·fract(q / cell) − 1; coverage from the existing clue functions |
| `HUDScale` | VisualCoreExperience | Factor 1.0 up to the default text size, +0.1 per step, capped at 1.8 by default (2.0 at most); touch target ≥ 44 pt |

Package changes: `VisualCoreUI` gained a dependency on `VisualCoreScenes`. `VisualCoreUITests` gained `VisualCoreScenes`
and `VisualCoreMath`. Both were already reachable through VisualCoreRendering, so the change only makes the imports
explicit. `vc/clue3d.glsl` was added to the shader bundle's includes list, which `ShaderBundleTests` compiles alone and
together.

## Evidence

| Suite | Tests | Where |
|---|---|---|
| `BoundedOrbitTests` | 11 | Host: 1,000 gesture outcomes stay inside the limits; cumulative drag; pinch; ignored input; rays; refusals |
| `SceneControlsTests` | 10 | Host: actions; coverage; 6 elements whose frames match an independent projection within 0.5 pt; hidden objects; 12-step dial |
| `SurfaceClueTests` | 5 | Host: tie order; 4 axis cases; cell range; equality with `ClueReference` |
| `HUDScaleTests` | 9 | Host: curve, cap, touch targets, refusals |
| `SceneAccessibilityTests` | 7 | iOS 27.2 and 26.5: 5 of 6 elements; labels, values and hints; traits; increment, decrement, activate and custom actions recorded; frames; "Reset view" |
| `SurfaceClueParityTests` | 2 | iOS 27.2 and 26.5: GPU equals the CPU twin within 2/255 over 4 × 4,096 cells; the 4 faces differ pairwise in ≥ 10 % of pixels |

The hashes are equal on both runtimes:

```text
PROBE surface-clue 27.2 64x64 sha256=5eee1923e7dbf002f67fe4fd4e57d4874451c4fa7720f2a589da9773a635e691
PROBE surface-clue-0-0 27.2 64x64 sha256=1f09653ae7b2330e5f5b00b75cbc7b19f6315aa3350100a012f31b5675562564
PROBE surface-clue-2-1 27.2 64x64 sha256=14212754623832b5cbf859b8769a3cca119270066e9e8421385e3471920c2194
PROBE surface-clue-4-2 27.2 64x64 sha256=8c3233503e311495aac7f0c55ef752dd601d3311f4134ad6e80fe78106d8b98d
PROBE surface-clue-7-3 27.2 64x64 sha256=c3640c9b8df85adf96e2e530763d9b7b36d7b3ae0908f501c8e34981d1c1fbf1
PROBE surface-clue 26.5 64x64 sha256=5eee1923e7dbf002f67fe4fd4e57d4874451c4fa7720f2a589da9773a635e691
PROBE surface-clue-0-0 26.5 64x64 sha256=1f09653ae7b2330e5f5b00b75cbc7b19f6315aa3350100a012f31b5675562564
PROBE surface-clue-2-1 26.5 64x64 sha256=14212754623832b5cbf859b8769a3cca119270066e9e8421385e3471920c2194
PROBE surface-clue-4-2 26.5 64x64 sha256=8c3233503e311495aac7f0c55ef752dd601d3311f4134ad6e80fe78106d8b98d
PROBE surface-clue-7-3 26.5 64x64 sha256=c3640c9b8df85adf96e2e530763d9b7b36d7b3ae0908f501c8e34981d1c1fbf1
```

## Refusals

Each refusal carries its `r3-f08.*` reason code.

- **Orbit limits:** non-finite bound, pitch outside ±89°, distance outside the camera's range, authored view outside its
  ranges, sensitivity ≤ 0. An inverted `ClosedRange` traps when it is created, so it never reaches the checks
  (research N2).
- **Object controls:** duplicate id, negative id, empty label, empty action name, more than 1,024 controls.
- **Dial:** index out of range, bad history depth.
- **HUD scale:** maximum 0.9, 2.1 or NaN; step 9 or −4.

## Deferred to the device campaign

These wait until after ImplementationLock-100 (T-R03F08-019):

- gesture feel of the bounded camera on D1–D3;
- VoiceOver speech and navigation of a Round 3 scene;
- the system accessibility audits (`VC_RUN_AUDITS=1`).

## Run-checks of gate R03-F08

| Check | Result |
|---|---|
| `baseline-host`, `baseline-rendering-27` | exit 0 |
| `host-hud` | exit 0 |
| `host-clue` | exit 0 |
| `clue-27` | exit 0, but it ran only ShaderBundleTests: a repeated `--only-testing` keeps only the last value |
| `clue-27-r2`, `clue-26` | exit 0 |
| `host-controls` | exit 1: mutating calls inside `#expect` |
| `host-controls-r2` | exit 0 (470 scenes tests) |
| `ui-27`, `ui-26` | exit 0 |
| `public-api` | exit 0: 82 declarations added, 0 removed, 0 undocumented |
| `documented-api` | exit 0 |
| `rendering-27`, `rendering-26`, `host-full` | exit 0 |
| `reference-1`, `reference-2` | exit 0 |
