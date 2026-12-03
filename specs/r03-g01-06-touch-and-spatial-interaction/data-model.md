# Data model: R03-G01-06

All types are pure values in `HarmonicHelixScene` unless marked iOS. Every public declaration has `///`
documentation.

## HelixInputSettings

| Field | Type | Range | Default |
|---|---|---|---|
| `stepTravel` | Double, points | 8 … 64 | 24 |
| `touchRadius` | Double, points | 22 … 44 | 22 |
| `highlightRim` | Double | 1.0 … 1.5 | 1.3 |

A value outside its range, or a non-finite value, is refused with `HarmonicHelixInputError.setting(name:value:)`,
reason code `r3-g01.input`.

## HelixPickTarget

`.spiral(Int)` (dial-driven spiral index), `.ring(Int)`, `.volume(Int)`, `.empty`. Made from `PickResult.id`:

- 0 … 99: spiral;
- 100 … 199: ring;
- 200 … 299: volume.

## HelixInteractionPhase

| Phase | Entered by | Left by |
|---|---|---|
| `idle` | start, end of any gesture | first pointer down |
| `spiralPress(spiral, down, direction)` | down on a spiral | tap (select), drag start (→ dialDrag), cancel |
| `dialDrag(dial, down, direction, pending)` | drag began from a spiral | end (apply), cancel, second pointer (cancel) |
| `cameraDrag` | drag began from ring, volume or empty | end, cancel |
| `pinch` | pinch began | end, cancel |
| `explaining` | drag began on a spiral while the level is not playing | end, cancel |

## HelixInteraction (state)

- `selection: Int?`: the selected dial.
- `pending: (dial: Int, steps: Int)?`: the pending turn, with |steps| ≤ steps(dial) − 1.
- `orbit: BoundedOrbit`: the camera.
- `phase: HelixInteractionPhase`.
- `downSnapshot: HelixSceneSnapshot?`: kept for the whole gesture.
- `arbiter: GestureArbiter`.

## Dial of a spiral, d(s)

Several dials may lie on one spiral (hh-021 has two on spiral 0), so the spiral a touch picks does not name a dial
by itself (research, amendment 3):

- **Drag:** turns the selected dial when it lies on the touched spiral, otherwise that spiral's lowest-index dial.
- **Repeated tap:** a tap on the spiral of the selected dial selects that spiral's next dial, wrapping round. A tap on
  another spiral selects its lowest dial.
- **Spiral with no dial:** acts as empty space; a drag orbits the camera.
- **Accessibility:** one element per dial (id d). Its frame is the tube of `level.dials[d].spiral` re-keyed to d
  (`HarmonicHelixPicking.dialPickables`). Its label is "<Colour> spiral <n>", with ", dial <k>" added when the
  spiral holds several dials. Labels stay unique.

## HelixInteractionOutput

| Field | Meaning |
|---|---|
| `actions: [HarmonicHelixAction]` | at most 1 per call |
| `selection`, `pending` | after the call |
| `cameraChanged: Bool` | the orbit moved or was reset |
| `previewSteps: [Int]?` | the snapshot steps to draw (current + pending), nil when nothing is pending |
| `feedback: [HelixFeedback]` | cues and announcements |

## HelixFeedback

`.cue(RejectCue, dial: Int?)` and `.announce(String)`. The announcement texts per `RejectReason` are a fixed table:

| Reason | Announcement |
|---|---|
| `budgetExhausted` | "No moves left — undo or restart" |
| `levelEnded` (solved) | "Solved — undo or restart to keep playing" |
| `levelEnded` (failed) | "Out of moves — undo or restart to keep playing" |
| `nothingToUndo` | "Nothing to undo" |
| `nothingToRedo` | "Nothing to redo" |
| `staleTick` | none (internal) |
| `unknownDial`, `stepOutOfRange`, `invalidAmount` | "That move is not possible" |

## HelixKeyCommand

The cases are:

- `nextDial`, `previousDial`;
- `pendingUp`, `pendingDown`, `apply`, `clearPending`;
- `undo`, `redo`, `restart`, `check`;
- `resetView`.

The key table (`input`, `modifiers`):

| Keys | Command |
|---|---|
| Tab / ⇧Tab | `nextDial` / `previousDial` |
| → / ← | `pendingUp` / `pendingDown` |
| Return | `apply` |
| Escape | `clearPending` |
| ⌘Z / ⇧⌘Z | `undo` / `redo` |
| ⌘R | `restart` |
| Space | `check` |
| 0 | `resetView` |

## Transcript fixture (schema 1)

```json
{"schema":1,"transcripts":[{"name":"hh-001-turn-forward","level":"hh-001","viewport":[390,844],
 "events":[{"pointer":{"id":1,"phase":"began","x":0,"y":0,"t":0},"tick":1}],
 "expect":{"actions":["turn 0 1"],"fingerprint":"<hex>","replayDigest":"<hex>"}}]}
```

The coordinates of pointer fixtures are computed by the test from the projected spiral sample, not hard-coded. The
fixture holds the offsets in sample index and points.
