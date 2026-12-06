# Data model: R03-G07-06 — Bessel Fountain interaction

Types proposed by [plan.md](plan.md); signatures in [contracts/interaction.md](contracts/interaction.md); shared lifts
in [research.md](research.md) D8.

## Bessel Fountain (BesselFountainScene, pure)

### FountainControl / FountainPick

- `FountainControl` (the flow's control; Hashable, Sendable): `.dial(slot: Int, dial: FountainDial)`, `.crown(Int)`,
  `.slab(Int)`, `.water(ring: Int)`, `.pump`.
- `FountainPick`: `.dial(slot:, dial:)`, `.crown(Int)`, `.slab(Int)`, `.water(ring: Int)`, `.pump`, `.rim`, `.none`.
- Dial split height: b + 0.12 with b = `BesselFountainSceneCompiler.plinthHeight(kind)` (0.10 / 0.16 / 0.28).

### FountainInputSettings

| Field | Range | Default | Check |
|---|---|---|---|
| stepTravel | `SceneInputRanges.stepTravel` 8 … 64 | 24 | finite and in range |
| touchRadius | `SceneInputRanges.touchRadius` 22 … 44 | 22 | finite and in range |
| highlightGain | `SceneInputRanges.highlightGain` 0 … 1 | 0.5 | finite and in range |

Checked in that order through `SceneInputRanges.firstRefusal`; the first refusal throws
`FountainInputError.setting(name:value:)`, reason code `r3-g07.input`.

### FountainSelection

`.dial(slot:, dial:)`, `.crown(Int)` or `.slab(Int)`; nil for none. Never persisted. A water ring and the pump are
read, never selected.

### FountainPendingStep

`{ slot: Int, dial: FountainDial, count: Int }` with count −1, 0 or +1 (0 only transiently; the output reports nil
when 0). `refused: FountainRejectReason?` holds the `stepped` refusal of the pending count (`levelLimit`,
`pumpOverrun`), shown once per gesture and announced on release.

### BesselFountainInteraction (state)

`level`, `settings`, the flow `TwistControlGesture<FountainControl>` (arbiter, orbit, phase), the touch-down snapshot
reference and its pickables, `selection`, `pending`, the authored camera for the view's aspect (reset target). Under
1 MB: at most 9 pickables referencing the snapshot's meshes.

### FountainInteractionOutput

`actions: [BesselFountainAction]` (0 or 1), `selection: FountainSelection?`, `pending: FountainPendingStep?`,
`cameraChanged: Bool`, `feedback: [FountainFeedback]` (`.cue(FountainCue)`, `.announce(String)`).

### FountainKeyCommand

The closed set of research D7.

### Accessibility elements

| Element | Id | Label | Value | Traits |
|---|---|---|---|---|
| mode dial of slot s | 1000 + 2s | "Slot s + 1 mode" | slot reading | adjustable (fixed slot: one static element) |
| level dial of slot s | 1001 + 2s | "Slot s + 1 level" | slot reading | adjustable |
| crown c | 2000 + c | "Crown at ring k" | crown reading | static |
| slab l | 3000 + l | "Lid over rings a to b" | slab reading | static |
| pump | 400 | "Pump" | pump reading | static |
| Reset view | shared id | shared | — | button, only when the camera moved |

Frames from `elementPickables` through the shared projection; hidden parts give hidden elements.

### FountainShading highlight

`FountainShading.color(…, highlight: Double = 0)` and `linear(…, highlight:)`: 0 is the R03-G07-05 path bit for bit;
> 0 adds strength · role before the cap and raises the class cap with `SelectionHighlight.raisedCap`; an uncapped
class whose sum reaches linear luminance 1 (a passed crown) shows its role at full saturation instead
(`saturatedIfWhite`; implement amendment).

### Highlight coverage (drawing)

| Selection | Part | Program variant | Codes covered |
|---|---|---|---|
| mode dial of s | emitter s | emitter highlight (7) | 1 … m |
| level dial of s, ℓ ≠ 0 | emitter s | emitter highlight (7) | m + 1 … m + \|ℓ\| |
| level dial of s, ℓ = 0 | emitter s | emitter highlight (7) | the whole part (code −1) |
| crown c | crowns | crowns highlight (8) | c + 1 |
| slab l | lids | lids highlight (9) | l + 1 |

## State transitions

```text
idle ──began on steppable dial──▶ twisting(dial, k=0) ──move──▶ twisting(dial, k∈{−1,0,1}; preview stepped or refused)
  │                                   ├──ended, k≠0, stepped ok ──▶ idle + 1 action
  │                                   ├──ended, k≠0, refused ──▶ idle + cue + text (no action)
  │                                   └──second pointer / cancel ──▶ inert until all up (no action)
  ├──began on locked dial ──drag──▶ blocked cue + text ──▶ orbiting
  ├──tap dial / crown / slab ──▶ selection changed + reading
  ├──tap water / pump ──▶ reading (selection unchanged)
  ├──tap empty ──▶ selection and pending cleared; double tap ──▶ reset view
  └──drag elsewhere ──▶ orbiting; pinch ──▶ zooming
level solved/failed: twisting explains once (ended-level text), nothing pending
```
