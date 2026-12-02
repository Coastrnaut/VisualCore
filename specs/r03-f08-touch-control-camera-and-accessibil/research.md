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

## Implementation notes (2026-12-02)

- **N1 — A drag counts from a translation of 0.** The arbiter emits `began` only after its minimum distance, so the
  `began` outcome's translation is real movement: the gesture map applies it and keeps it as the last translation
  (two outcomes `[10, 0]` then `[30, 0]` turn by 30·k). Rotate follows the same rule; a pinch captures its start
  distance at `began` and applies that outcome's scale. Double tap resets on `.recognized` (the arbiter's phase for
  discrete gestures), also on `.ended`.
- **N2 — "min > max" cannot reach the checks.** A `ClosedRange` with lower > upper traps when it is created, so
  `OrbitLimits` refuses non-finite bounds, pitch outside ±89°, distances outside the camera's range and authored views
  outside the ranges; the inverted-range case is documented, not tested.
- **N3 — Additive public API beyond the contract.** Memberwise initialisers for `SceneFrame`, `SceneElement` and
  `ControlCoverage` (games and the UI tests build models), `SceneAccessibility.resetViewName` ("Reset view") and
  `resetViewID` (−1), an `accessibilityIdentifier` "scene-object-<id>" on each element, and the refusal of an empty
  action name.
- **N4 — Hidden elements get a zero frame**; an empty mesh or polytope has no finite bounds and is hidden.
- **N5 — Dials step to an index** by repeated `increment`/`decrement` (`AssistiveStep` has no index setter), rolling
  back if a step is refused.
- **N6 — Test lessons.** Mutating calls cannot sit inside `#expect` (hoisted into locals); `xcodebuild_package.py`
  takes several ids after one `--only-testing`, and a repeated flag keeps only the last (`clue-27` ran only
  ShaderBundleTests; `clue-27-r2` ran the parity class).
