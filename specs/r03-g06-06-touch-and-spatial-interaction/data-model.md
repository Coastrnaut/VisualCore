# Data model: R03-G06-06 — Gradient Locksmith interaction

Types proposed by [plan.md](plan.md); signatures in [contracts/interaction.md](contracts/interaction.md).

## Shared (VisualCore)

### RingTwist camera form (VisualCoreScenes)

`RingTwist.init?(centre: Vec3, axis: Vec3, radius: Double, camera: OrbitCamera, viewport: Vec2,
minimumExtent: Double)`. Nil for a viewport that is not finite or not positive; otherwise exactly the existing
initializer with `viewProjection = camera.viewProjection(aspect: viewport.x / viewport.y)` and `eye = camera.eye`.

### SelectionHighlight additions (VisualCoreScenes)

- `static func raisedCap(_ cap: Double) -> Double`: max(cap, `cap` 0.40) (a NaN cap gives 0.40).
- `static func covered(strength: Double, want: Double, code: Int) -> Double`: `strength(strength)` when it is > 0 and
  (want < 0 or Int((want + 0.5).rounded(.down)) == code), else 0. Twin of `vc_highlightCovered`.

### HighlightUniforms (VisualCoreRendering)

- `static let strength = "u_highlight"`, `static let code = "u_highlightCode"`, `static let wholePart = -1`.
- `@MainActor static func set(_ program: ShaderProgram, strength: Double, code: Int = wholePart)`: writes
  `SelectionHighlight<Int>.strength(strength)` and `Double(code)`; a uniform the compiler removed is skipped.

### vc/highlight.glsl (VisualCoreRendering)

`float vc_highlightCovered(float strength, float wantCode, int code)`; no other declaration.

## Gradient Locksmith

### LockPick / LockControl

- `LockPick`: `.wheel(Int)`, `.belt(Int)` (the geared wheel's index), `.pin(Int)`, `.hub`, `.none`.
- `LockControl` (the flow's control): `.wheel(Int)`, `.pin(Int)`. Hashable, Sendable.

### LockInputSettings

| Field | Range | Default | Check |
|---|---|---|---|
| stepTravel | `SceneInputRanges.stepTravel` 8 … 64 | 24 | finite and in range |
| touchRadius | `SceneInputRanges.touchRadius` 22 … 44 | 22 | finite and in range |
| highlightGain | `SceneInputRanges.highlightGain` 0 … 1 | 0.5 | finite and in range |

Checked in that order; the first refusal throws `LockInputError.setting(name:value:)`, reason code `r3-g06.input`.

### LockSelection

`.wheel(Int)` or `.pin(Int)`; nil for none. Never persisted.

### LockPendingTurn

`{ wheel: Int, count: Int }` with count −1, 0 or +1 (0 only transiently; the output reports nil when 0).

### GradientLocksmithInteraction (state)

`level`, `settings`, the flow `TwistControlGesture<LockControl>` (arbiter, orbit, phase), the touch-down snapshot
reference and its pickables, `selection`, `pending`, the authored camera for the view's aspect (reset target). Under
1 MB: ≤ 12 pickables referencing the snapshot's meshes.

### LockInteractionOutput

`actions: [GradientLocksmithAction]` (0 or 1), `selection: LockSelection?`, `pending: LockPendingTurn?`,
`cameraChanged: Bool`, `feedback: [LockFeedback]` (`.cue(LockCue)`, `.announce(String)`).

### LockKeyCommand

The closed set of research D7.

### Accessibility elements

Wheel w: id w, label "Wheel w + 1", value per research D10, adjustable; pin p: id 1000 + p, label "Pin p + 1", static
value; Reset view: the shared id. Frames from `elementPickables` through the shared projection.

### LockShading highlight

`LockShading.color(…, highlight: Double = 0)` and `linear(…, highlight:)`: highlight 0 is the R03-G06-05 path bit for
bit; > 0 adds strength · role before the cap and raises the class cap with `SelectionHighlight.raisedCap`.

## State transitions

```text
idle ──began on free wheel w──▶ twisting(w, k=0) ──move──▶ twisting(w, k∈{−1,0,1}) ──ended──▶ idle (+1 action if k≠0)
  │                                   └──second pointer / cancel ──▶ inert until all up (no action)
  ├──began on fixed/geared w ──drag──▶ blocked cue+text ──▶ orbiting
  ├──tap wheel/pin/belt ──▶ selection changed + reading
  ├──tap empty ──▶ selection and pending cleared; double tap ──▶ reset view
  └──drag elsewhere ──▶ orbiting; pinch ──▶ zooming
level solved/failed: twisting explains once, nothing pending
```
