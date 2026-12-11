# Data model: R03-G09-06 — Polar Waveglass touch and spatial interaction

These are the design entities of [plan.md](plan.md). All are proposals until built. The R03-G09-01 rules, the
R03-G09-04 snapshot and the R03-G09-05 drawing they read are committed (source read 2026-12-11).

## VisualCoreScenes (lift L1, research D8)

`PickShape.codedBox(_:codes:scale:)` and `PickShape.codedMesh(_:codes:scale:)` are pure static functions with no
state. Both return nil when no triangle of the mesh carries a code in the range.

## Polar Waveglass (PolarWaveglassScene, pure)

### PolarControl / PolarPick

- **`PolarControl`** (Hashable, Sendable) is one of:
  - `.dial(PolarVariable)`: lens 0 ..< lenses; dial petals, amplitude or twist;
  - `.crest(Int)`: 0 ..< `snapshot.rim.crests.count`;
  - `.gate(Int)`: 0 ..< gates;
  - `.shard(Int)`: 0 ..< shards.
  - `.spoke(Int)`: the rim tube read at a spoke, 0 … 23 (implemented addition; id 10, selectable for reading only).
- **`PolarPick`** is `.control(PolarControl)`, `.spoke(Int)` (the rim tube, 0 … 23), `.disk`, `.frame` or `.none`.
  A dial is steppable when `PolarWaveglassRim.stepped(level, setting, variable:, direction: 1)` is not nil.
- **Control ids** are the rules' `PolarVariable.controlID` (`lens<i>.petals | amplitude | twist`).
- **Pickable ids** (research D2):

  | Piece | Id |
  |---|---|
  | frame | 0 |
  | disk | 1 |
  | tube | 10 |
  | crest c | 20 + c |
  | lens i, dial d (0 twist, 1 petals, 2 amplitude) | 100 + 10 i + d |
  | gate g | 200 + g |
  | shard s | 300 + s |

  Accessibility elements use the same ids.

### PolarInputSettings

| Field | Range | Default | Refusal |
|---|---|---|---|
| `stepTravel` | 8 … 64 points (`SceneInputRanges.stepTravel`) | 24 | `r3-g09.input` |
| `touchRadius` | 22 … 44 points | 22 | `r3-g09.input` |
| `highlightGain` | 0.0 … 1.0 | 0.5 | `r3-g09.input` |

Settings are validated through `SceneInputRanges.firstRefusal`. A refusal is a typed `PolarInputError` with reason
code `r3-g09.input`, raised at construction. `.standard` holds the defaults.

### PolarSelection

`.dial(PolarVariable)`, `.crest(Int)`, `.gate(Int)` or `.shard(Int)`; nil is no selection.

It is cleared by:
- a tap on empty space;
- Escape;
- a level change (a snapshot of another level fingerprint);
- an accepted step after which the selected crest's spoke is no longer a crest (a crest still on that spoke keeps the
  selection, re-indexed).

It is never persisted.

### PolarPendingStep

`(variable: PolarVariable, count: Int)`, with count −1, 0 or +1 (the shared clamp). It exists only while a twist is
active. A second pointer, a cancel or a release ends it.

### PolarWaveglassInteraction (state)

The flow (`TwistControlGesture<PolarControl>`: arbiter, `BoundedOrbit`, phase), the touch-down snapshot reference, the
cut pickables of that snapshot, the selection and the pending step. It is a value type, with no clock and no GL.

### PolarInteractionOutput

It holds at most one `PolarWaveglassAction`, the selection, the pending step, `cameraChanged`, and feedback (`.cue` of
`ActionRejected.Cue` with its target, and `.announce(String)`). `previewSetting(_ play:) -> PolarSetting?` is derived,
not stored.

### PolarKeyCommand

A closed set (research D7): `nextDial`, `previousDial`, `nextCrest`, `previousCrest`, `nextGate`, `previousGate`,
`nextShard`, `previousShard`, `step(direction: ±1)`, `clearSelection`, `undo`, `redo`, `restart`, `check`,
`resetView`.

### Accessibility elements

| Element | Id | Label | Value | Traits / actions |
|---|---|---|---|---|
| twist of lens i | 100 + 10 i | "Lens i + 1 twist" | "t, d°, adjustable / fixed" | adjustable; increment +1, decrement −1 (fixed: cue and text) |
| petals of lens i | 101 + 10 i | "Lens i + 1 petals" | "p, k of n / fixed" | adjustable as the twist |
| amplitude of lens i | 102 + 10 i | "Lens i + 1 amplitude" | "a, k of n / fixed" | adjustable as the twist |
| crest c | 20 + c | "Crest at spoke s" | the crest reading without the label | static |
| gate g | 200 + g | "Gate g + 1" | the gate reading without the label | static |
| shard s | 300 + s | "Shard s + 1" | the shard reading without the label | static |
| reset view | shared | "Reset view" | — | button, present when the camera moved |

Every element carries the custom actions Undo, Redo, Restart and Check. Frames are the shared projection of
`PickShape.codedBox` of each piece's codes (lift L1a).

### WaveglassShading highlight

`linear(…)` and `color(…)` gain `highlight: Double = 0`.
- Strength s = `SelectionHighlight.strength(gain)` adds s · the class's role colour before the class cap, and the cap
  rises to `SelectionHighlight.raisedCap(_:)`.
- On a white-fitted class the added colour is `LitShading.saturatedIfWhite(_:role:)` of the role.
- s = 0 takes exactly the R03-G09-05 path (bit-equal).

### Highlight coverage (drawing)

| Selection | Part | Codes (scale) |
|---|---|---|
| twist of lens i | lens i | 0 … 1 (8) |
| petals of lens i | lens i | 2 (8) |
| amplitude of lens i | lens i | 3 (8) |
| crest c | rim 0 | c + 1 (16) |
| gate g | gates 0 | g + 1 (16) |
| shard s | shards 0 | s + 1 (32) |

## State transitions

```text
idle ──down on steppable dial──▶ armed(dial) ──move ≥ 10 pt──▶ twisting(dial, k ∈ {−1,0,1})
  │                                 │ up (no move) → select + reading         │ up, k ≠ 0 → one action
  │                                 │                                          │ up, k = 0 → nothing
  │                                 ▼                                          │ second pointer / cancel → nothing
  ├─down on fixed dial──▶ armed ──move──▶ blocked (lockDial + text once) ──▶ orbiting
  ├─down on crest / gate / shard / tube──▶ tap → select (crest, gate, shard) or read (tube); move → orbiting
  ├─down on disk / frame / empty──▶ tap → clear selection (empty only); double tap (≤ 0.3 s) → reset view;
  │                                  move → orbiting
  └─two pointers──▶ pinch (distance within limits)
level ended: a sweep explains once (ended-level text); nothing pending
```
