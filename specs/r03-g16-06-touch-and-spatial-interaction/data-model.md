# Data model: R03-G16-06 — Color Vaults touch and spatial interaction

These are the entities of [plan.md](plan.md), built and compared with the code on 2026-12-26. The R03-G16-01 rules, the
R03-G16-04 snapshot and cache and the R03-G16-05 codes, shading and drawing they read are committed (source read
2026-12-26 at `cf56bf6a7`).

## VisualCoreScenes (lift L1, research D8)

### ScenePickCache<Key>

A value type, `Key: Equatable & Sendable`.

| Field | Meaning |
|---|---|
| `key: Key?` | the key of the kept list; nil before the first cut and after `clear()` |
| `kept: [Pickable]` | the kept list (private storage) |
| `cuts: Int` | how many times `make` ran; `clear()` does not reset it (the L1 tests prove one cut per key) |

`pickables(for:make:)` returns the kept list when `key` equals the stored key, else runs `make` once, keeps and returns
its result. `Pickable.wholeMeshes(_:)` (same file) is a pure static function: one `.mesh` pickable per mesh, id =
index. No clock, no GPU.

## Color Vaults (ColorVaultsScene, pure)

### VaultControl / VaultPick

- **`VaultControl`** (Hashable, Sendable) is one of:
  - `.gate(Int)`: k in 1 ..< n (the gate into chamber k);
  - `.room(Int)`: c in 0 ..< n;
  - `.clash(Int)`: b in 0 ..< the touch-down snapshot's `clashes.count` (read only, never selected).
- **`VaultPick`** is `.control(VaultControl)`, `.blocker` (a part whose coding failed and that has no single owner)
  or `.none`.
- A gate is turnable when `level.pinned` does not contain k (equivalently `ColorVaultsField.turned` of the unwrapped
  `DialTurn(control: k, direction: 1)` is not nil).
- **Control ids** are the rules' `ColorVaultsField.gateID(level, control: k)` (`"g<k>"`).
- **Pickable ids** (research D2):

  | Piece | Id |
  |---|---|
  | floor of chamber c | 100 + c |
  | gate part k | 200 + k |
  | tube j (`snapshot.lights[j]`) | 300 + j |
  | beacon t (`snapshot.targets[t].chamber`) | 400 + t |
  | clash bar b (`snapshot.clashes[b]`) | 500 + b |
  | the uncoded parts that only block (one merged mesh when both the lights and the targets fail) | 900 |

  Accessibility elements use the gate and floor ids.

### VaultInputSettings

| Field | Range | Default | Refusal |
|---|---|---|---|
| `stepTravel` | 8 … 64 points (`SceneInputRanges.stepTravel`) | 24 | `r3-g16.input` |
| `touchRadius` | 22 … 44 points (`SceneInputRanges.touchRadius`) | 22 | `r3-g16.input` |
| `highlightGain` | 0.0 … 1.0 (`SceneInputRanges.highlightGain`) | 0.5 | `r3-g16.input` |

Validated through `SceneInputRanges.firstRefusal`. A refusal is a typed `VaultInputError` with reason code
`r3-g16.input`, raised at construction. `.standard` holds the defaults.

### VaultSelection

`.gate(Int)` or `.room(Int)`; nil is no selection.

It is cleared by:
- a tap on empty space (with any pending turn);
- Escape;
- a level change (a snapshot or play of another level fingerprint).

A clash tap never changes it. It is never persisted.

### VaultPendingTurn

`(gate: Int, count: Int)`, count −1 or +1 (the shared clamp; at 0 the session holds no pending turn, so the value is
nil). It exists only while a twist is active; a second pointer, a cancel or a release ends it. It is the shared
session's `TwistPendingTurn<VaultControl>` on `.gate(k)`.

### ColorVaultsInteraction (state)

The shared `TwistControlSession<VaultControl>` (flow, arbiter, `BoundedOrbit`, pointers, pending turn), the
`SphereFramer` of the first snapshot and the view's aspect, a `ScenePickCache<VaultPickKey>` (key: setting, tier,
detail tier; internal, `Equatable, Sendable`), the selection, the last play and tick seen, the level's fingerprint and
the snapshot of the last touch-down on this level (a tapped clash bar is named and read from it). A value type, with no
clock and no GL.

The twist ring keeps two distances: the touch radius is the smallest usable ring extent, and
`ColorVaultsPicking.centreReach` (8 points, internal) the dead zone round the ring's projected centre (research D3).

### VaultInteractionOutput

At most one `ColorVaultsAction`, the selection, the pending turn, `cameraChanged`, and feedback (`.cue` of
`ActionRejected.Cue`, `.announce(String)`). Conforms to the shared `TwistTouchOutput` and `TwistSelectionOutput`.
`previewSetting(_ play:) -> VaultSetting?` is derived, not stored.

### VaultKeyCommand

A closed set (research D7): `nextGate`, `previousGate`, `nextRoom`, `previousRoom`, `turn(direction: ±1)`,
`clearSelection`, `undo`, `redo`, `restart`, `check`, `resetView`.

### Accessibility elements

| Element | Id | Label | Value | Traits / actions |
|---|---|---|---|---|
| gate k | 200 + k | "Gate k" | the gate reading without the label | adjustable; increment +1, decrement −1 (pinned: `lockGate` and "Gate k is pinned", nothing sent) |
| room c | 100 + c | "Outer vault" (c = 0) or "Chamber c" | the room reading without the label | static |
| reset view | shared | "Reset view" | — | button, present when the camera moved |

Every element carries the custom actions Undo, Redo, Restart and Check. Frames are the shared projection of
`PickShape.codedBox` (gate part codes 0 … 12; vault codes c … c), grown to the HUD touch target. At most 11 gate and
12 room elements; a hidden part gives a hidden element.

### Readings (FR-R03G1606-004)

| Reading | Text (values joined by ", ") | Source |
|---|---|---|
| gate k | "Gate k into chamber k: shift s, pointer on <hue name>", filter ("clear glass" or "filter of w hues from hue a", "1 hue" for w = 1), state ("passes light", "absorbs this hue, chamber k is dark" or "no light reaches it"), "turnable" or "pinned" | `readout.gates`, `readout.chambers` |
| room c | "Outer vault" or "Chamber c", "inside chamber p", <hue name>, "lit" or "dark", "no target" or "target <hue name or dark>, holds / astray / leaks", then "clashes with chamber b" per clash | `readout.chambers`, `readout.clashes` |
| clash b | "Clash: chambers a and b are both lit <hue name>" | `snapshot.clashes[b]`, `readout.chambers` |

### VaultShading highlight

`linear(…)` and `color(…)` gain `highlight: Double = 0`.
- Strength s = `SelectionHighlight.strength(gain)` adds s · `highlightRole(class, hue:, look:)` to the class colour
  already held at its own cap; the sum is then held at `SelectionHighlight.raisedCap(_:)`. A solved floor holds glass
  and role under the raised cap, then adds its uncapped pool.
- On a white-fitted class the added colour is `LitShading.saturatedIfWhite(_:role:)` of the role.
- s = 0 takes exactly the R03-G16-05 path (bit-equal); the look digest `5c9ae0cc…0b30` is unchanged.

### Highlight coverage (drawing)

| Selection | Part | Variant class | Codes (scale 16) |
|---|---|---|---|
| gate k | gate part k | 7 | 0 … 12 |
| room c | vault part | 6 | c … c |
| room c with target t | targets part | 8 | t … t |

### Drawing camera

`ColorVaultsLitDrawing.camera: OrbitCamera?` (new). nil is the authored camera of the drawn snapshot, bit for bit the
R03-G16-05 picture; the caller sets it to the controller's `camera` every frame. The flat fallback ignores it. It is
never persisted.

A part's highlight is skipped when that part's own coding failed.

## State transitions

```text
idle ──down on turnable gate──▶ armed(gate) ──move ≥ 10 pt──▶ twisting(gate, c ∈ {−1,0,1}) ─ preview = turned(c)
  │                               │ up (no move) → select + reading           │ up, c ≠ 0 → one .turn action
  │                               │                                           │ up, c = 0 → nothing
  │                               ▼                                           │ second pointer / cancel → nothing
  ├─down on pinned gate──▶ armed ──move──▶ blocked (lockGate + "Gate k is pinned" once) ──▶ orbiting
  ├─down on floor / beacon / tube──▶ tap → select room + reading; move → orbiting
  ├─down on clash bar──▶ tap → clash reading (selection unchanged); move → orbiting
  ├─down on blocker──▶ tap → nothing; move → orbiting
  ├─down on empty──▶ tap → clear selection and pending; double tap (≤ 0.3 s) → reset view; move → orbiting
  └─two pointers──▶ pending discarded; pinch (distance within limits)
level ended: a sweep explains once (ended-level text); nothing pending
```
