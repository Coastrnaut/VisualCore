# Data Model: R03-G21-05 — Phase Garden look

All types are implemented (57810c7b5, e28061eea), immutable values unless marked; declarations in
[contracts/look.md](contracts/look.md) and
[contracts/motion.md](contracts/motion.md). Nothing here is persisted. The only stored artifacts are five PNGs and
`SHA256SUMS`.

## Entities

| Entity | Fields | Rules |
|---|---|---|
| `BloomPalette` | dawn, meadow, lilac, amber, nightbloom | encoding order; an unknown name is nightbloom |
| `BloomVariety` | petalGlow, ghostTrail, swayPace | 0.8 … 1.2, 0.85 … 1.15, 0.9 … 1.1; neutral (1, 1, 1) |
| `BloomLook` | tier, light, 46 numbers, 5 palettes, 5 backdrops, glow | ranges and refusal order in contracts/look.md |
| `BloomLookTable` | looks (4) | count equals `BloomSceneDetail.table.count` |
| `BloomPresent` | tick, share | share exactly 0 at rest; τ = tick + share |
| `BloomDrawKind` | ground, loop, pollen, plant, corolla, petals, trail, cursor, verdict | raw 0 … 8, equal to `PG_PROGRAM`; the backdrop is program 9 and no kind |
| `BloomSurface` | bed … contact | 16 classes; the backdrop is a function of its own |
| `BloomPartCodes` | runs, coded copies, split, head and petal order, bead tick, `joins` | codes 0 … 29 at scale 64; run totals equal the part's vertex count |
| `BloomStateUniforms` | per flower: heights, shares, births, o, β, ρ, u, A; slots; y, h; ring shift, pointer shift | from records, level, present and look only |
| `BloomShadeInputs` | the scalars of one shaded point | unchecked |
| `PhaseGardenDrawKey` (internal) | `BloomDrawKind` or nil, index | nil kind is the backdrop; plant, corolla and petals are kinds of their own |
| `PhaseGardenLitDrawing` (class, main actor) | scene cache, coded copies, states, look, beat, step, camera, reasons | owns every GPU object through the shared lifecycle |

## Derived values

| Value | Formula | Bounds |
|---|---|---|
| N | max(16, round(transitionFrames ÷ swayPace)), or 0 | 16 … 20; stored paces 5, 32, 31, 22, 10 levels |
| beat period | round(beatPeriod ÷ swayPace) | 218 … 267; stored 218 … 265 |
| G, O | clamp(p ÷ 0.6), clamp((p − 0.6) ÷ 0.4) | never both strictly between 0 and 1 |
| ghost weight | min(1, 0.35 + 0.65 · fade · ghostTrail) | 0.35 … 1 |
| petal age weight | min(1, 0.55 + 0.45 · fade) | 0.55 … 1 |
| share_j | budShade + (age weight − budShade) · r_j | 0.30 … 1 |
| film thickness of petal j | 240 + 240 (j + 0.5) ÷ P | 250 … 470 nm at P = 12 |
| level | bloomLevel · petalGlow · breath | 0.5624 … 0.9324 |
| petal opacity | 0.70 + 0.30 β | 0.70 … 1 |

## Luminance at rest (model)

| Class | Range |
|---|---|
| present bead | 0.7281 … 0.9010 (normals that face the view by more than 0.2); 0.7279 over every visible normal |
| petals and corolla of the winning bloom | 0.5624 … 0.9324 |
| reached hold ring | 0.7517 … 0.9100 |
| bed | at most 0.07 |
| every other class | at most 0.25 |

## State transitions of the drawing

```text
             update(gusts, tick)               setStep(a → b, i, N)
   rest(a) ─────────────────────► rest(t)      rest(a) ──► moving(min(a, b), frame) ──► rest(b)
      ▲                                                       │  resting frame, N = 0, bad frame,
      └────────── Reduce Motion, jump, edit ◄─────────────────┘  not adjacent, other row: cut

   lit ──(build or draw failure)──► flat fallback(reason) ──(setup on a new context)──► lit
   lit ──(memory warning, releaseGPU)──► released ──(next frame)──► lit (rebuilt, same pixels)
   coded ──(run mismatch)──► part uncoded and dark, codeReason ──(next good mesh)──► coded
   shown(t) ──(cache refuses)──► shown(t), sceneReason ──(next good request)──► shown(u)
```

## Fixture format

No new file and no new format. Tests read the committed `PhaseGardenCurriculum.json` (SHA-256 `5e8d5e20…25c34ca`)
through its public loader, and the `r03-g21-*` levels of the scene tests. Expected numbers are Swift literals with a
comment that names the model line they come from. Evidence PNGs are 256 × 256 RGBA, one per still level, named
`<level>.png`, listed in `SHA256SUMS`.
