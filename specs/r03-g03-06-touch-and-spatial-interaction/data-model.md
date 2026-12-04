# Data model: R03-G03-06 — Prism Symphony touch and spatial interaction

## Shared (VisualCoreScenes)

| Entity | Fields | Rules |
|---|---|---|
| `TwistTarget<Control>` | `.control(Control, twist: RingTwist?, limit: Int)`, `.selectable(Control)`, `.blocker`, `.empty` | `limit` ≥ 1 is the step clamp; `.selectable`: a tap selects, a drag orbits; `.blocker`: a tap does nothing, a drag orbits |
| `TwistGestureEvent<Control>` | `.select(Control)`, `.pending(Control, Int)`, `.commit(Control, Int)`, `.discardPending`, `.clearSelection`, `.explain`, `.blocked(Control)` | at most one commit per touch; `.pending` with k = 0 means nothing pending; `.blocked` is a drag on a `.control` whose limit is 0 (a fixed control) |
| `TwistGestureOutput<Control>` | `events: [TwistGestureEvent<Control>]`, `cameraChanged: Bool` | events in arbiter order |
| `TwistControlGesture<Control>` | `orbit: BoundedOrbit`, `stepTravel`, phase, pointers, arbiter, camera map | `handle(_:viewport:target:ended:)` asks for the target only at the first `began`; `time(now:)`, `cancel()`, `resetView()` |

Phases: idle → press(control, down, twist) on `.control` → twisting (drag) | select (tap); press on anything else →
cameraDrag on drag; any → pinch on a second pointer (a twist is discarded); twisting → inert on end or cancel (a
commit on end when k ≠ 0); a drag on `.control` while `ended` → explaining; everything → idle when every pointer
lifts.

## Prism Symphony (PrismSymphonyScene)

### PrismSymphonyInputSettings

| Field | Range | Default |
|---|---|---|
| `stepTravel` | 8 … 64 points of arc | 24 |
| `touchRadius` | 22 … 44 points | 22 |
| `highlightGain` | 0.0 … 1.0 | 0.5 |

Refusal: `PrismSymphonyInputError.setting(name:value:)`, reason code `r3-g03.input`.

### PrismPickTarget

`.prism(Int)` (adjustable), `.fixedPrism(Int)`, `.ring(Int)`, `.blocker(PrismPartKind, Int)` (voice, links),
`.empty`. Pickable ids: prisms 0 … 23, rings 100 + j, voices 200 + v, links 300.

### PrismSelection

`.prism(Int)` | `.ring(Int)` | nil. Never persisted.

### PrismPendingStep

`prism: Int`, `steps: Int` with 1 ≤ |steps| ≤ n − 1 (n = the prism's allowed count).

### PrismInteractionOutput

`actions: [PrismSymphonyAction]` (0 or 1), `selection: PrismSelection?`, `pending: PrismPendingStep?`,
`cameraChanged: Bool`, `feedback: [PrismFeedback]`.

### PrismFeedback

`.cue(RejectCue, prism: Int?)`, `.announce(String)`.

### PrismKeyCommand (14 kinds, 22 bindings)

| Key | Command |
|---|---|
| Tab / ⇧Tab | `nextPrism` / `previousPrism` |
| R / ⇧R | `nextRing` / `previousRing` |
| → / ← | `pendingUp` / `pendingDown` |
| 1 … 9 | `place(d)` |
| Return | `apply` |
| Escape | `clearPending` |
| ⌘Z / ⇧⌘Z | `undo` / `redo` |
| ⌘R | `restart` |
| Space | `check` |
| 0 | `resetView` |

### Accessibility elements

- Prism p (adjustable): label "Prism p"; value "transfer +δ, place i + 1 of n" plus ", pending ±k, transfer +δ′";
  increment and decrement adjust the pending count; activate applies it; custom actions Undo, Redo, Restart, Check.
- Prism p (fixed): label "Prism p, fixed"; value "transfer +δ"; a button with no actions (the shared
  `ControlKind` has no static kind).
- Ring j: label "Ring j, <kind>[ on <HueStep.name>]"; value "sounding" or "silent" plus ", at pending setting
  sounding|silent" while a count is pending; a button with no actions.
- "Reset view" (button) while the camera has moved.

### Look additions

`PrismLook.highlightLuminanceCap` = 0.40; `PrismShading.shade(…, highlight:)` (default 0, bit-equal output);
GLSL `uniform float u_highlight` in the lit fragment.

## Transcript fixture (schema 1)

```json
{"schema":1,"transcripts":[{"name":"ps-001-twist-forward","level":"ps-001","viewport":[390,844],
 "events":[{"pointer":{"id":1,"phase":"began","prism":0,"occurrence":0,"dx":0,"dy":0,"t":0},"tick":1}],
 "expect":{"actions":["turn 0 1"],"fingerprint":"<hex>","replayDigest":"<hex>"}}]}
```
