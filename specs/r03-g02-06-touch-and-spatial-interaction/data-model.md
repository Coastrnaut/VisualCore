# Data model: R03-G02-06 — Ripple Clockwork touch and spatial interaction

## Shared (VisualCoreScenes)

| Entity | Fields | Rules |
|---|---|---|
| `SteppedDrag` | static `steps(travel:stepTravel:limit:) -> Int` | round half away from zero, clamp ±limit; 0 for non-finite travel, stepTravel ≤ 0 or limit < 1 |
| `ScreenAxis` | static `direction(of:at:viewport:viewProjection:reference:foreshortening:) -> Vec2` | unit image of `vector` at `point`; (1, 0) when shorter than `foreshortening` × the image of `reference`, behind the camera, or non-finite |
| `RingTwist` | `centre: Vec2`, `sense: Double` (±1), `extent: Double` (points) | nil when the centre is behind the camera, the sense is 0 (|n·v| ≤ 1e-9) or the extent < `minimumExtent`; `travel(at:delta:)` = sense · Δp · perp(p − c) ÷ |p − c|, 0 within `minimumExtent` of c |
| `SceneKeyModifiers` | OptionSet: shift 1, command 2 | identical bits to the former `HelixKeyModifiers` |
| `SceneKeyBinding<Command>` | `input: String`, `modifiers`, `command` | static `command(in:input:modifiers:)` exact match; `SceneKeyInput.rightArrow`, `leftArrow`, `upArrow`, `downArrow`, `escape` = the UIKit input strings |
| `SceneAnnouncements` | static texts | noMovesLeft, nothingToUndo, nothingToRedo, notPossible, solved, outOfMoves |
| `SphereFraming` | static `authoredCamera(centre:radius:)`, `orbitLimits(centre:radius:)`, `camera(orbit:radius:)` | radius at least 0.01; yaw 0.6 ± π; pitch −1.2 … 1.2; distance 1.2 r … 4 r; authored 2.2 r; π/3 |

## Shared (VisualCoreUI, iOS)

| Entity | Fields | Rules |
|---|---|---|
| `ScenePointerIDs` | touch key → id | the smallest id ≥ 1 not held by a live touch; stable for the touch's life; released on end or cancel |
| `SceneKeyCommands` | static `make(table:action:title:) -> [UIKeyCommand]`, `index(of:)` | the command's position in the table is stored in `propertyList`; right-to-left layouts never mirror arrows |
| `SceneAccessibility.grownFrame(_:minimum:)` | CGRect | grown about its centre to at least `minimum` × `minimum` |

## Ripple Clockwork (RippleClockworkScene)

### RippleClockworkInputSettings

| Field | Range | Default |
|---|---|---|
| `stepTravel` | 8 … 64 points of arc | 24 |
| `touchRadius` | 22 … 44 points | 22 |
| `highlightGain` | 0.0 … 1.0 | 0.5 |

Refusal: `RippleClockworkInputError.setting(name:value:)`, reason code `r3-g02.input`.

### ClockPickTarget

`.gear(Int)`, `.blocker(ClockPartKind, Int)` (node, volume, path, particle), `.empty`. Pickable ids: rings 0 …,
nodes 100 + i, volumes 200 + i, path 300, particle 400.

### Interaction phase

idle → gearPress (touch-down on a controllable gear) → twist (drag on a dial gear) | idle (tap: select);
idle → cameraDrag | pinch | explaining (level ended, twist attempt) → idle on end or cancel. A second pointer
cancels a twist into pinch. `inert` while the snapshot belongs to another level.

### ClockPendingTurn

`dial: Int`, `steps: Int` with 1 ≤ |steps| ≤ steps(dial) − 1.

### ClockInteractionOutput

`actions: [RippleClockworkAction]` (0 or 1), `selection: Int?` (gear), `pending: ClockPendingTurn?`,
`cameraChanged: Bool`, `feedback: [ClockFeedback]`.

### ClockFeedback

`.cue(RejectCue, gear: Int?)`, `.announce(String)`.

### ClockKeyCommand (13)

| Key | Command |
|---|---|
| Tab / ⇧Tab | `nextGear` / `previousGear` |
| → / ← | `pendingUp` / `pendingDown` |
| ↑ / ↓ | `faster` / `slower` |
| Return | `apply` |
| Escape | `clearPending` |
| ⌘Z / ⇧⌘Z | `undo` / `redo` |
| ⌘R | `restart` |
| Space | `check` |
| 0 | `resetView` |

### Accessibility element of gear g (controllable only)

- Label: "Gear n, phase dial" / "Gear n, ratio selector" / "Gear n, phase dial and ratio selector" (n = g + 1).
- Value: "phase step s of N" (dial), "ratio q" (selector, q = allowed[index]), ", pending +k" / "pending −k".
- Actions: adjustable; named "Faster", "Slower" (selector gears), "Undo", "Redo", "Restart", "Check".

### Look additions

`ClockLook.highlightLuminanceCap` = 0.40; `ClockShading.shade(…, highlight:)` (default 0, bit-equal output).

## Transcript fixture (schema 1)

```json
{"schema":1,"transcripts":[{"name":"rc-001-twist-forward","level":"rc-001","viewport":[390,844],
 "events":[{"pointer":{"id":1,"phase":"began","gear":0,"sample":0,"dx":0,"dy":0,"t":0},"tick":1}],
 "expect":{"actions":["turn 0 1"],"fingerprint":"<hex>","replayDigest":"<hex>"}}]}
```

Pointer locations are computed by the test from the projected ring sample plus offsets; key and accessibility events
name their command.
