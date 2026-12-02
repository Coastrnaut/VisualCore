# Data model: R03-F08

| Entity | Fields | Rules |
|---|---|---|
| `OrbitLimits` | `yaw`, `pitch`, `distance` (closed ranges), authored `target`, `yaw`, `pitch`, `distance`, `fovY` | finite; min ≤ max; pitch ⊂ ±89°; distance ⊂ 0.01…1,000,000; the authored view lies inside the ranges |
| `BoundedOrbit` | `limits`, `yaw`, `pitch`, `distance`, `isMoved` | always inside the limits |
| `CameraGestureMap` | `yawPerPoint`, `pitchPerPoint` (default π/600), `enabled` (drag, pinch, doubleTap, rotate), `resetDuration` (s, ≥ 0) | finite, > 0 |
| `ObjectControl` | `id` (≥ 0), `label` (non-empty), `value`, `kind` (button, adjustable, toggle(isOn)), `actions` ([String]), `hint` | ids unique; at most 1,024 controls |
| `SceneElement` | `id`, `label`, `value`, `kind`, `actions`, `frame` (x, y, width, height in points), `isHidden` | hidden objects are left out of the platform list |
| `DialControl` | `step: AssistiveStep`, `history: ControlHistory<Double>` | values inside the step range |
| `SurfaceClue` | inputs `position`, `normal`, `cell` (> 0), `shape`, `pattern`, `antialias` | p in −1…1 |
| `HUDScale` | `step` (−3…+8), `maximum` (1.0…2.0, default 1.8) | factor ≥ 1, target ≥ 44 |

Reason codes are `r3-f08.limits`, `r3-f08.view`, `r3-f08.control`, `r3-f08.duplicate`, `r3-f08.dial` and
`r3-f08.hud`.
