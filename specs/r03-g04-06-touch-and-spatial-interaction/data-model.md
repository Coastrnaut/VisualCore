# Data model: R03-G04-06 — Harmonic Archipelago touch and spatial interaction

## Shared (VisualCoreScenes)

| Entity | Fields | Rules |
|---|---|---|
| `SteppedCommit` | `static func resolve(current: Int, count: Int, places: Int) -> Outcome?` | nil for count 0, places <
2 or current outside 0 ..< places; count clamped to ±(places − 1) | | `SteppedCommit.Outcome` | `.step(Int)` (±1),
`.set(index: Int)` | `.set` index = ((current + k) mod places + places) mod places, in 0 ..< places |

Reused unchanged: `TwistControlGesture<Control>`, `TwistTarget<Control>`, `TwistGestureEvent<Control>`,
`TwistGestureOutput<Control>`, `RingTwist`, `SteppedDrag`, `ScenePicker` (+ `nearestProjectedMesh`), `BoundedOrbit`,
`CameraGestureMap`, `SceneKeyBinding`, `ObjectControl`, `SceneControls`, `ControlKind.staticElement`,
`SceneAnnouncements`.

## Harmonic Archipelago (HarmonicArchipelagoScene)

### ArchipelagoInputSettings

| Field | Range | Default |
|---|---|---|
| `stepTravel` | 8 … 64 points of arc (crown) or screen x (rock) | 24 |
| `touchRadius` | 22 … 44 points | 22 |
| `highlightGain` | 0.0 … 1.0 | 0.5 |

Refusal: `ArchipelagoInputError.setting(name:value:)`, reason code `r3-g04.input`. Validation order: non-finite, then
field order.

### ArchipelagoControl

`island: Int` (0 … 7), `kind: ArchipelagoControlKind` (`.mode`, `.phase`). Hashable, Sendable.

### ArchipelagoPickTarget

`.control(ArchipelagoControl)` (adjustable), `.fixedControl(ArchipelagoControl)`, `.island(Int)` (fixed in both),
`.bridge(Int)`, `.blocker(ArchipelagoPartKind, Int)` (stones, storm), `.empty`. Pickable ids: islands 0 … 7,
membranes 100 + b, stone parts 200 + b, storm 300.

### ArchipelagoSelection

`.island(Int)` | `.bridge(Int)` | nil. Never persisted.

### ArchipelagoPendingStep

`control: ArchipelagoControl`, `steps: Int` with 1 ≤ |steps| ≤ places − 1 (places = S or n).

### ArchipelagoInteractionOutput

`actions: [HarmonicArchipelagoAction]` (0 or 1), `selection: ArchipelagoSelection?`, `pending:
ArchipelagoPendingStep?`, `cameraChanged: Bool`, `feedback: [ArchipelagoFeedback]`.

### ArchipelagoFeedback

`.cue(ArchipelagoCue, island: Int?)`, `.announce(String)`.

### ArchipelagoKeyCommand (16 kinds, 23 bindings)

| Key | Command |
|---|---|
| Tab / ⇧Tab | `nextIsland` / `previousIsland` |
| B / ⇧B | `nextBridge` / `previousBridge` |
| → / ← | `phaseUp` / `phaseDown` |
| ↑ / ↓ | `modeUp` / `modeDown` |
| 1 … 8 | `modePlace(d)` |
| Return | `apply` |
| Escape | `clearPending` |
| ⌘Z / ⇧⌘Z | `undo` / `redo` |
| ⌘R | `restart` |
| Space | `check` |
| 0 | `resetView` |

### Accessibility elements

- Island i mode (adjustable): label "Island i mode"; value "mode m, place a + 1 of n" plus ", pending ±k, mode m′";
  increment and decrement adjust the pending count; activate applies it; custom actions Undo, Redo, Restart, Check.
- Island i phase (adjustable): label "Island i phase"; value "step s + 1 of S" plus ", pending ±k, step s′ + 1".
- Island i (fixed in both): label "Island i, fixed"; value "mode m, step s + 1"; static.
- Bridge b: label "Bridge b, island x to island y"; value "holds" or "unsafe" plus the judgement's detail when it
  names b (clarification 1); static.
- "Reset view" (button) while the camera has moved.

Spoken island and bridge numbers are 1-based.

### Look additions

`ArchipelagoShading.selectionCap` = 0.40 (the shading constants' one owner); `ArchipelagoShading.linear(…,
select:)` (default 0, bit-equal output); GLSL `uniform float u_select` in the island, membrane and stone fragments;
`HarmonicArchipelagoLitDrawing.setSelection(_ selection: ArchipelagoSelection?, gain: Double)`.

## Transcript fixture (schema 1)

`SceneTests/Fixtures/interaction-transcripts.json`, in Prism's kind-based form (research D8): 40 transcripts at a
landscape 844 × 390 viewport (the authored framing fits both ways there; plan §Implementation decisions).

```json
{"schema":1,"stepTravel":24,"viewport":[844,390],"transcripts":[{"name":"ha-001-twist-one","kind":"twist",
 "level":"ha-001","island":0,"arc":30,"substeps":8,"finish":"ended","parity":true,"tick":1,
 "expect":{"actions":["tunePhase 0 1 1"],"pending":1,"moves":1,"fingerprint":"<hex>","replayDigest":"<hex>"}}]}
```

Kinds: `twist`, `rock`, `below`, `edgeOn`, `steepRock`, `secondFinger`, `viewportChange`, `otherLevel`,
`otherControl`, `surfaceDrag`, `cameraDrag`, `pinch`, `doubleTapReset`. The test finds each start point from the
projected crown, rock or surface and drives the arc in `substeps`; 16 transcripts marked `parity` are replayed through
keys and accessibility. All 40 hash into `PROBE interaction-digest`, pinned
`6c8c95e145d77199a200ae269e1d9e0f6e963d2f45f80f95bb071d6523926d89`.
