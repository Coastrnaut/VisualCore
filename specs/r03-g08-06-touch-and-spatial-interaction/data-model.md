# Data model: R03-G08-06 — Phase Prism touch and spatial interaction

Design entities of [plan.md](plan.md). All are proposals until built; the R03-G08-01 rules, the R03-G08-04 snapshot
and the R03-G08-05 drawing they read are committed (source read 2026-12-10).

## Phase Prism (PhasePrismScene, pure)

### PrismControl / PrismPick

- `PrismControl`: `.dial(PrismVariable)` (`.chamber(i)` 0 ..< chambers, `.harmonic(packet: p)` 0 ..< packets),
  `.ring(Int)` (0 ..< target beads, packet then bead order) or `.cage(Int)` (0 ..< traps). Hashable, Sendable.
- `PrismPick`: `.control(PrismControl)`, `.bead(packet:, layer:, lane:)` (a lit facet of one light), `.frame` or
  `.none`. A dial is steppable when `PhasePrismCrystal.stepped(level, setting, variable:, direction: 1)` is non-nil.
- Control ids (the rules'): `chamber.<i>`, `harmonic.<p>` (`PhasePrismAction.control`).

### PrismInputSettings

| Field | Range | Default | Refusal |
|---|---|---|---|
| `stepTravel` | 8 … 64 points (`SceneInputRanges.stepTravel`) | 24 | `r3-g08.input` |
| `touchRadius` | 22 … 44 points | 22 | `r3-g08.input` |
| `highlightGain` | 0.0 … 1.0 | 0.5 | `r3-g08.input` |

Validated through `SceneInputRanges.firstRefusal`; a refusal is a typed `PrismInputError` with reason code
`r3-g08.input` at construction; `.standard` holds the defaults.

### PrismSelection

`.none`, `.dial(PrismVariable)`, `.ring(Int)` or `.cage(Int)`. Cleared by a tap on empty space, Escape and a level
change (a snapshot of another level fingerprint). Never persisted.

### PrismPendingStep

`(variable: PrismVariable, count: Int)` with count −1, 0 or +1 (the shared clamp). Exists only while a twist is
active; a second pointer, a cancel or a release ends it.

### PhasePrismInteraction (state)

The flow (`TwistControlGesture<PrismControl>`: arbiter, `BoundedOrbit`, phase), the touch-down snapshot reference,
the selection and the pending step. A value type; no clock, no GL.

### PrismInteractionOutput

At most one `PhasePrismAction`, the selection, the pending step, `cameraChanged`, and feedback (`PrismCue` values with
their target and announcement strings). `previewSetting(_ state:) -> PrismSetting?` is derived, not stored.

### PrismKeyCommand

Closed set (research D7): `nextChamber`, `previousChamber`, `nextSource`, `previousSource`, `nextRing`,
`previousRing`, `nextCage`, `previousCage`, `step(direction: ±1)`, `clearSelection`, `undo`, `redo`, `restart`,
`check`, `resetView`.

### Accessibility elements

| Element | Id | Label | Value | Traits / actions |
|---|---|---|---|---|
| chamber i | i | "Chamber i + 1" | reading without label | adjustable; increment +1, decrement −1 (locked: cue and text) |
| source p | 100 + p | "Packet p + 1" | reading without label | adjustable as a chamber |
| ring r | 1000 + r | "Bead for packet p + 1 at layer k, lane l" | "needs full, has n of 4^k, lit / dim" | static |
| cage t | 2000 + t | "Trap at layer k, lane l" | "dark" / "lit by packet p + 1, n of 4^k" | static |
| reset view | shared | "Reset view" | — | button, present when the camera moved |

Every element carries the custom actions Undo, Redo, Restart and Check. Frames: the shared projection of the part
bounds (chambers, sources) or of the coded vertices of one ring band or one cage's bars.

### PrismShading highlight

`highlight: Double = 0` added to the twin's colour function: strength s = `SelectionHighlight.strength(gain)` adds s ·
the part's role colour before the class cap; the cap rises to `SelectionHighlight.raisedCap(_:)`. s = 0 takes exactly
the R03-G08-05 path (bit-equal).

### Highlight coverage (drawing)

| Selection | Part | Coverage |
|---|---|---|
| chamber i | chamber i | whole part (code −1) |
| source p | source p | whole part |
| ring r | rings 0 | code r + 1 (scale 32) |
| cage t | cages 0 | code t + 1 (scale 16) |

## State transitions

```text
idle ──down on steppable dial──▶ armed(dial) ──move ≥ 10 pt──▶ twisting(dial, k ∈ {−1,0,1})
  │                                 │ up (no move) → select + reading         │ up, k ≠ 0 → one action
  │                                 │                                          │ up, k = 0 → nothing
  │                                 ▼                                          │ second pointer / cancel → nothing
  ├─down on locked dial──▶ armed ──move──▶ blocked (lockDial + text once) ──▶ orbiting
  ├─down on ring / cage / bead──▶ tap → select (ring, cage) or read (bead); move → orbiting
  ├─down on frame / empty──▶ tap → clear selection; double tap (≤ 0.3 s) → reset view; move → orbiting
  └─two pointers──▶ pinch (distance within limits)
level ended: a twist explains once (ended-level text); nothing pending
```
