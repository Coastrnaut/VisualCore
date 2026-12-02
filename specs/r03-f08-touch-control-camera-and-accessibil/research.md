# Research: R03-F08 — Touch control, camera and accessibility adapter (Round 3)

## 0. Read-only audit (2026-12-02; signatures verified in source)

- **`OrbitCamera` (VisualCoreMath).**
  - Fields: `target`, `distance` (clamped to 0.01…1,000,000), `yaw` (not clamped), `pitch` (clamped to ±89°), `fovY`,
    `near`, `far`.
  - Methods: `view()`, `projection(aspect:)`, `viewProjection(aspect:)`, `ray(ndc:aspect:)` (returns a tuple),
    `orbit(dYaw:dPitch:)`, `zoom(by:)`.
- **VisualCoreScenes.**
  - `GestureArbiter` with `GestureOutcome(gesture:phase:values:)`. Its values are tap and doubleTap `[x, y]`, drag
    `[x, y, dx, dy]` (cumulative translation), pinch `[scale]` (cumulative) and rotate `[angle]`.
  - `HandlePicker` (22-point radius, 1,024 handles), `HandleDrag`, `ControlHistory` (depth up to 1,000) and
    `AssistiveStep` (`increment()` and `decrement()` return before and after).
  - `ScenePicker` (R03-F06).
- **VisualCoreSimulation.** `transitionDuration(_:reduceMotion:)` (returns 0 under Reduce Motion), `StateSign`,
  `AnnouncementPlanner`, `HapticPlanner` and `AccessibilityPreferences`.
- **VisualCoreParameters.** `ClueShape` (8 shapes), `CluePattern` (4 patterns), `CodedStateSet` and
  `ClueReference.coverage(shape:pattern:at:antialias:)`, which works in a cell −1…1 with y up.
- **GLSL.** `vc/clue.glsl` provides `vc_clueCoverage(vec2 p, int shape, int pattern, float aa)`.
- **VisualCoreUI.** It depends on VisualCoreRendering, Diagnostics, Parameters and Simulation, but has no product
  dependency on VisualCoreScenes. It has no shared element model for 3D objects; the only adjustable control is
  `ParameterPanel`'s slider.
- **Round 2 games.** 26 games each keep a private `*Orbit` (bounded yaw and pitch, an authored view, reset) and build
  their own controls by hand. None uses `OrbitCamera` or `GestureArbiter` directly.

## Decisions

- **D1 — `BoundedOrbit` wraps `OrbitCamera`.** It is an `OrbitLimits` value plus the current view. Each operation
  clamps. `camera` produces an `OrbitCamera`, so rays and projections reuse the existing type.
- **D2 — `CameraGestureMap`** follows clarification 1. It keeps one state per gesture id: the last translation and
  the start distance.
- **D3 — `SceneControls`.** These are `ObjectControl` descriptions, `SceneControls(controls:)` (which refuses
  duplicate ids, empty labels and adjustable controls without steps), `action(for:)`, `coverage(pickables:)` and
  `elements(...)`, following clarifications 2 and 5. Bounds come from each `PickShape`.
- **D4 — `DialControl`** combines `AssistiveStep` and `ControlHistory<Double>`. Its operations are
  `increment`/`decrement`/`set(index:)`, each recorded with its label, plus `undo` and `redo`.
- **D5 — `SceneAccessibility`** is in VisualCoreUI and runs on the main actor. It builds `UIAccessibilityElement`
  subclasses with `accessibilityIncrement` and `accessibilityDecrement` overrides, plus custom actions. It also adds
  the container's "Reset view" action.
- **D6 — `vc_clueSurface`** and `SurfaceClue.coverage` follow clarification 3, with parity tolerance 2/255. This is
  the R03-F05 pattern.
- **D7 — `HUDScale`** follows clarification 4.

## Pre-mortem

See plan.md.
