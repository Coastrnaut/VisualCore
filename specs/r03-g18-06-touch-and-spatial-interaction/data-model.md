# Data model: R03-G18-06 — Wavefront Weaver interaction

Pure value types unless marked iOS. Signatures: [contracts/interaction.md](contracts/interaction.md) and
[contracts/shared.md](contracts/shared.md). Nothing here is persisted or encoded.

## Shared (VisualCore)

| Type | Holds | Rules |
|---|---|---|
| `DrawnStatePacer<State>` | spacing ≥ 1; drawn state or nil; the frame the count began with; the highest frame of the count | two changes at least `spacing` frames apart; first state at once |
| `CarrySession<Source, Target>` | `CarryGesture`; pointers down; carryable source; carry (source, hover); suppressed flag | `carry` ≠ nil only while carrying; per-touch values reset at `settle()` with no pointer down |

## Wavefront Weaver

### WeaveControl, WeaveMark, WeavePick

`WeaveControl`: `.ball(k)`, `.dial(k)`, `.fixed(k)`, `.mark(WeaveMark)`; `WeaveMark`: `.target(i)`, `.forbidden(i)`.
`WeavePick`: `.control`, `.blocker`, `.none`. Over the 169 stored sources: 91 answer as a ball only, 53 as a dial only,
7 as either, 18 as fixed.

### WeaveInputSettings

| Field | Range | Default |
|---|---|---|
| `moveFraction` | 0.25 … 1.0 | 0.5 |
| `stepTravel` | 8 … 64 points (`SceneInputRanges.stepTravel`) | 24 |
| `touchRadius` | 22 … 44 points (`SceneInputRanges.touchRadius`) | 22 |
| `highlightGain` | 0.0 … 1.0 (`SceneInputRanges.highlightGain`) | 0.5 |
| `increasedContrast` | flag | false |

`moveFraction` is checked first, then the shared `TwistInputSettings` checks the other three in this order. A refusal is
`WeaveInputError.setting(name:value:)` with
reason code `r3-g18.input`. `drawnGain` is 1.0 with increased contrast, else `highlightGain`.

### WeaveSelection, WeavePendingStep, WeaveStep

- Selection: `.source(k)`, `.mark(m)` or nil. Cleared by a tap on empty space, Escape, and a snapshot or play of another
  level.
- Pending step: source and `.move(axis)` or `.turn(±1)`. It exists only during a carry and is read from the session. It
  may be a step the rules will refuse. It ends with a release, a second finger, a cancel, any command, a changed play or
  view size, and another level.

### WeaveDrawnStep

One candidate direction: axis and drawn step in points. At most 6 per drag, each at least 8 points long. Taken from the
state and camera of the touch-down snapshot.

### WavefrontWeaverInteraction (state)

| Part | Source of truth |
|---|---|
| `session` | flow, orbit, pointers, carry |
| framer | first snapshot's bounds and the framed aspect |
| touch-down snapshot, pick cache | what was drawn at the touch-down |
| drag state | down point, last point, dial travel, twist or nil, candidates |
| touch-down play and view size | compared at each event; a difference ends the carry |
| selection, settings | this type |
| last play and tick | for taps that `time(now:)` recognises |

Invariants:
- at most one action per output;
- `pending != nil` only with a held `.ball` or `.dial`;
- `previewState` is nil or one `WavefrontWeaverField.applied` step from the play's state;
- the camera does not move while a source is carried; Reset view ends the carry first.

### WeaveDrawnState, WeaveHighlight

`WeaveDrawnState`: level fingerprint, `WeaveState`, `WeaveHighlight?`. Two equal values draw the same picture apart from
camera and beat. `WeaveHighlight`: selection and piece (`.all`, `.ball`, `.dial`).

| Highlight | Program class | Codes |
|---|---|---|
| `.source(k)`, `.all` | 7 | 0 … 2 |
| `.source(k)`, `.ball` | 7 | 0 … 0 |
| `.source(k)`, `.dial` | 7 | 1 … 2 |
| `.mark(m)`, `.all` | 6 | the mark's cell index, `WavefrontWeaverLevel.cellIndex(_:)` |

### Accessibility elements

| Element | Id | Label | Kind and actions |
|---|---|---|---|
| source k | 100 + k | "Source k" | `.adjustable` when its dial turns, else `.button`; moves of its lattice when movable; history |
| target i | 400 + i | "Target i" | `.staticElement`; history |
| forbidden cell i | 500 + i | "Forbidden cell i" | `.staticElement`; history |

At most 4 + 16 = 20 by the rules; 11 in the stored levels. The container carries the shared action "Reset view" while
the orbit is moved; it is not an element. An object outside the view has no element. Activate selects and reads. Values
are the readings; frames come from `elementPickables`, grown to 44 × 44 points.

### WavefrontWeaverFrameDriver (iOS)

The lit drawing and one pacer. It lives as long as the experience is shown; a level change replaces the drawing and
keeps the pacer.

## State transitions

```text
idle ─ down on ball or dial ─▶ press ─ 10 points ─▶ carrying(hover: step or nil) ── preview = applied(step)
  │                             │ up: select, read      │ up with hover: one action
  │                             │                       │ up without hover: nothing
  │                             │                       ├ second finger, cancel, other level: nothing sent
  │                             │                       └ command, changed play or view size: nothing sent, rest inert
  ├─ down on a fixed source ─▶ press ─ 10 points ─▶ carrying(nil): lock cue and text once
  ├─ down on a mark ─▶ up: select, read;  drag: orbit
  ├─ down on a rock or an unmarked bead ─▶ up: nothing;  drag: orbit
  ├─ down on nothing ─▶ up: clear;  two taps in 0.3 s: reset view;  drag: orbit
  └─ two fingers ─▶ pinch
press on a source or mark ── any command ─▶ rest inert, no tap;  then the command runs
play has ended: a drag from any source, fixed ones too, explains once; no lock cue
```

Drawn state:

```text
wanted = drawn ─▶ keep
wanted ≠ drawn, count < 10 ─▶ keep (the next frame asks again with the newest wanted state)
wanted ≠ drawn, count ≥ 10 ─▶ draw, count = 0
frame number lower than before ─▶ keep, count = 0
```

## Memory

By arithmetic, not measured. The snapshot is shared by reference with the drawing's cache. The pick cache holds one
list: index copies of at most 16 mark pieces and 8 source pieces of one snapshot. Session, orbit, drag state and pacer
are some hundred bytes. The sum is expected under 1 MB; the simulator pass does not measure it.
