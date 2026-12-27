# Data Model: R03-G20-05 — Time-Lock Labyrinth look

All types are immutable values, in the code since `0a78e7fcc`; declarations are in
[contracts/look.md](contracts/look.md).
Nothing here is persisted. The only stored artifacts are five PNGs and `SHA256SUMS`.

## Entities

| Entity | Fields | Rules |
|---|---|---|
| `GhostTrail` (VisualCoreShaderSource) | none, four functions | weight, presence, past weight, band rule from an already computed scalar; no axis, no state |
| `LabyrinthPresent` | tick, share | share 0 ..< 1, exactly 0 at rest; τ = tick + share; built from a tick or a `TickBlend` |
| `LabyrinthPalette` | brass, verdigris, ember, nocturne, aurora | encoding order; an unknown name is nocturne |
| `LabyrinthVariety` | doorGlow, trailOpacity, sweepPace | 0.8 … 1.2, 0.85 … 1.15, 0.9 … 1.1; neutral (1, 1, 1) |
| `LabyrinthLook` | tier, light, 46 numbers, 5 palettes, 5 backdrops, glow | table below; checked in research D8's order |
| `LabyrinthLookValues` | the same as `var` | unchecked input of the checked initialiser |
| `LabyrinthLookTable` | looks (4) | tiers 0 … 3; the count equals `LabyrinthSceneDetail.table.count` |
| `LabyrinthPartCodes` | run builders, band rule, door split | scale 16, and 64 for the route; run totals equal the part's vertex count |
| `LabyrinthStateUniforms` | present, horizon, loop, tileCount, indices, goal, shifts, rise, pointerShifts, centres, spansZ, closure, open, locked, slots, verdict, panes (internal) | from records, level and present only; arrays padded to 6 gates, 8 slots, 3 sentinels |
| `LabyrinthShadeInputs` | light, door, stop, night, walked, goal, openness, slotUse, presence, weight, past, pulse, breath, doorGlow, bright, filmThickness | the scalar inputs of one twin evaluation |
| `LabyrinthLitKey` (internal) | kind or nil, index, piece | nil kind is the backdrop; piece 1 is a door's pane; in the coded-copy cache, the upper snapshot's door |
| `TimeLockLabyrinthLitDrawing` (class, main actor) | cache, coded copies, states, look, beat, step, reasons | owns every GPU object through the shared lifecycle |

## LabyrinthLook values

| Field | Range | Tiers 0 … 3 |
|---|---|---|
| bedAlbedo, stoneAlbedo, brassAlbedo, steelAlbedo | 0 … 1 | 0.25, 0.30, 0.45, 0.40 |
| bedCore, tileCore, goalCore, railCore | 0 … 1 | 0.33, 0.12, 0.22, 0.25 |
| brassCore, steelCore, bodyCore, travelerCore | 0 … 1 | 0.04, 0.03, 0.06, 0.10 |
| echoCore, openCore, dimLevel | 0 … 1 | 0.30, 0.22, 0.5 |
| walkedTint, walkedGain | 0 … 1, 1 … 3 | 0.4, 1.8 |
| railTint, bodyTint, panelTint | 0 … 1 | 0.35, 0.2, 0.35 |
| closedShade, slotGain | 0 … 1, 1 … 2 | 0.65, 1.6 |
| slatDark, panelAlpha | 0 … 1, 0.2 … 0.8 | 0.4, 0.55 |
| pastTint, futureTint, pathShare, sweepShare | 0 … 1 | 0.35, 0.35, 0.8, 0.55 |
| ghostLife, ghostCurve, ghostFloor | 1 … 24, 0.5 … 4, 0.1 … 0.8 | 8, 1.5, 0.35 |
| travelerLevel, presentLevel, openLevel, goalLevel, ringLevel | 0 … 1.5 | 0.66, 0.62, 0.74, 0.66, 0.70 |
| filmMin, filmMax, filmIndex | 100 … 1,000 nm (min < max), 1.2 … 2.0 | 240, 480, 1.45 |
| filmShare | 0 … 1 | 0.40, 0.40, 0.25, 0 |
| pulseLength | 0.05 … 1 | 0.5 |
| pulseAmplitude | 0 … 0.3 (with rhythm ≤ 0.4) | 0.20, 0.20, 0.12, 0 |
| rhythmAmplitude | 0 … 0.1 | 0.05 |
| beatPeriod | 60 … 720 frames | 240 |
| transitionFrames | 0 or 16 … 60 frames | 18 |
| doorHold | 0.5 … 0.9 | 0.75 |
| palettes, backdrops | 5 × 5 sRGB stops; 5 gradients with channels ≤ 0.05 | spec §Input schema |
| glow | threshold, knee, intensity, radius, quality; soft start > 0.25 | (0.55, 0.5, 1.0, 8, half), (…, 0.9, 6, half), (…, 0.8, 4, quarter), nil |

## Canonical encoding (R5)

Line "tl-look 1" (2 fields), the constants line (27) and one line per tier (179, 179, 179, 175; tier 3 writes the one
word "none" for its glow), each ending in LF: tier, light, the 46 numbers in declaration order, all palettes' stops, all
backdrops, glow. Predicted SHA-256: `87c5d40e197e101cc9fe39ba0d701ec245331fc945cb8ef8af324ed1d5936e64`.

## Derived values

| Value | Rule | Prediction by the model |
|---|---|---|
| N | round(18 ÷ sweepPace), raised to 16 when smaller; 0 when transitionFrames is 0 | 16 … 20 (2, 28, 28, 27, 15 levels) |
| beat period | round(240 ÷ sweepPace) | 219 … 266 stored, 218 … 267 over the range |
| closure c(p) | c_a + (c_b − c_a) · clamp((p − 0.75) ÷ 0.25, 0, 1) | first moving frame 11, 12, 13, 13, 14; largest change 0.303 |
| lintel openness | 1 − c | also for a gate whose pane never exists |
| walked weight | 1 up to the index at a, p for the index at b | targets 868 of 868 tiles at focus |
| goal | exit weight at τ, only under `escaped:` | 100 of 100 targets, 0 of 100 starts |
| slot use | 1 − p on a mod L, p on b mod L | wraps with the loop |
| pointer shift | R(2π p ÷ L) · c − c, clockwise from above | centre lands within 3.6e-16 of the next slot; every vertex meets the next mesh within 4.9e-16 (a turned sphere misses it by up to 0.1000) |
| rail rise | 0.25 p | one tick of height at p = 1 |
| echo tick | band rule on y, origin 1.60, pitch 0.25 | 0 mismatches over ticks 0 … 120 |

## Part codes

Runs follow the R03-G20-04 merge order. Vertex totals are the shared builders' and are re-read by the probe.

| Part | Scale | Codes | Largest coded part on detail rows 0, 1, 2, 3 |
|---|---|---|---|
| route | 64 | i tile i, n the goal ring | 893, 863, 833, 813 |
| corridors | 16 | 2 j rail, 2 j + 1 badge of sentinel j | 186 on every row |
| door | 16 | 0 and 1 posts, 2 lintel, 3 pane | 9,120; 5,088; 5,088; 2,208 for all doors |
| dial | 16 | s sector, L hub | 5,969; 3,977; 3,381; 2,205 for all dials |
| sentinel | 16 | 0 body, 1 tag | 1,254; 750; 750; 390 for all |
| cursor | 16 | 0 rail, k + 1 pointer of dial k | 266, 266, 124, 124 |
| ground, path, sweep, traveler, verdict | none | — | — |

At the rules maxima: 17,688, 11,130, 10,362 and 5,926 coded vertices. Over the 200 focus scenes on row 0: 1,056,648
coded vertices and 368,391 echo vertices (model; the probe re-measures both).

## Relationships

```text
LabyrinthLookTable 1 ── 4 LabyrinthLook ── 5 Palette, 5 RadialGradient, 0…1 GlowSetting
LabyrinthCurriculumEntry ── LabyrinthPalette, LabyrinthVariety
TickBlend ── LabyrinthPresent ──┐
LabyrinthSceneSnapshot (1 or 2) ┼── LabyrinthStateUniforms ── uniforms, LabyrinthShadeInputs
TimeLockLabyrinthLevel ─────────┘
LabyrinthScenePart ── LabyrinthPartCodes ── coded Mesh (door: frame and pane) ── LitPartDrawing part
```

## State transitions of the drawing

| From | Event | To |
|---|---|---|
| resting on a | `setTransition(from: a, to: a ± 1, frame: 1 … N − 1)` | stepping: two snapshots, share > 0 |
| stepping | frame 0 or N | resting on `TickBlend.restingTick`, that tick's own snapshot |
| any | `update(patterns:tick:)`, a jump, new patterns, Reduce Motion, N = 0 | resting (cut) |
| any | refused tick, patterns or tier | unchanged picture, `sceneReason` set |
| any | codes that do not add up | that part uncoded and at rest, `codeReason` set |
| any | shader or buffer failure | flat fallback until the next `setup` |
| any | context loss, resize, memory warning | GPU objects dropped, rebuilt from CPU copies |

## Fixture format

No new file. Tests read the committed curriculum resource through its public loader, and the levels `r03-g20-wide` and
the other test levels of `TimeLockLabyrinthSceneFixtures.swift`. Expected numbers are Swift literals with a comment that
names the model output they come from.
