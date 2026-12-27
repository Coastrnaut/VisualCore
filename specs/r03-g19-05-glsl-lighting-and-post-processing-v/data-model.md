# Data Model: R03-G19-05 — Pendulum Timeglass look

All types are installed immutable values unless marked; declarations in [contracts/look.md](contracts/look.md). Nothing
here is persisted. The only stored artifacts are five PNGs and `SHA256SUMS`.

## Entities

| Entity | Fields | Rules |
|---|---|---|
| `TickBlend` (VisualCoreParameters) | lower, frame, length | adjacent ticks only; 0 ≤ frame ≤ length, length ≥ 1; a backward frame j is stored as length − j; no direction kept |
| `TimeglassPresent` | tick, share | share 0 ..< 1, exactly 0 at rest; τ = tick + share |
| `TimeglassPalette` | brass, sandglass, twilight, nocturne, aurora | encoding order; an unknown name is nocturne |
| `TimeglassVariety` | ghostGlow, echoOpacity, swingPace | 0.8 … 1.2, 0.85 … 1.15, 0.9 … 1.1; neutral (1, 1, 1) |
| `TimeglassLook` | tier, light, 28 numbers, 5 palettes, 5 backdrops, glow | table below; checked in research D8's order |
| `TimeglassLookTable` | looks (4) | tiers 0 … 3; count equals the scene's detail rows |
| `TimeglassPartCodes` | run builders, band rule | codes 0 … 8 at scale 16; totals equal the part's vertex count |
| `TimeglassStateUniforms` | present, horizon, loop, pendulumCount, rods, slide, turn, dialOrigin, held, slots, onMark, verdict, locked | from records, level and present only |
| `TimeglassShadeInputs` | colour, night, weight, sand, presence, onMark, slotUse, pulse, breath, ghostGlow, filmThickness | the scalar inputs of one twin evaluation |
| `TimeglassLitKey` (internal) | kind or nil, index | nil is the backdrop quad |
| `PendulumTimeglassLitDrawing` (class, main actor) | cache, coded copies, states, look, beat, transition, reasons | owns every GPU object through the shared lifecycle |

## TimeglassLook values

| Field | Range | Tiers 0 … 3 |
|---|---|---|
| bedAlbedo, brassAlbedo, steelAlbedo | 0 … 1 | 0.25, 0.45, 0.40 |
| bedCore, brassCore, steelCore | 0 … 1 | 0.33, 0.04, 0.03 |
| bobTint, sandTint, glassTint, echoShare | 0 … 1 | 0.6, 0.55, 0.35, 0.8 |
| ghostLife, ghostCurve, ghostFloor | 1 … 24, 0.5 … 4, 0.1 … 0.8 | 6, 1.5, 0.35 |
| presentLevel, markLevel, ringLevel | 0 … 1.5 | 0.56, 0.68, 0.70 |
| dimLevel, heldCore, slotGain | 0 … 1, 0 … 1, 1 … 2 | 0.5, 0.09, 1.4 |
| filmMin, filmMax, filmIndex | 100 … 1,000 nm (min < max), 1.2 … 2.0 | 240, 480, 1.45 |
| filmShare | 0 … 1 | 0.40, 0.40, 0.25, 0 |
| pulseLength | 0.05 … 1 | 0.5 |
| pulseAmplitude | 0 … 0.3 (with rhythm ≤ 0.4) | 0.20, 0.20, 0.12, 0 |
| rhythmAmplitude | 0 … 0.1 | 0.05 |
| beatPeriod | 60 … 720 frames | 240 |
| transitionFrames | 0 or 16 … 60 frames | 18 |
| palettes | 5 × 4 sRGB stops | spec §Input schema |
| backdrops | channels ≤ 0.05 (checked); the standard table's share outer, radius and falloff (tested) | spec §Input schema |
| glow | shared `GlowSetting` or nil; soft start > 0.25; intensity ≤ 1.5 | (0.55, 0.5, 1.0, 8, half), (…, 0.9, 6, half), (…, 0.8, 4, quarter), nil |

## Derived values

| Value | Formula | Bounds |
|---|---|---|
| N | round(transitionFrames ÷ swingPace), or 0 | 16 … 20 |
| beat period | round(beatPeriod ÷ swingPace) | 218 … 267 |
| ghost weight w(t) | min(1, floor + (1 − floor) · fade(\|t − τ\|) · echoOpacity) | 0.35 … 1 |
| presence p(t) | max(0, 1 − \|t − τ\|) | sums to 1 per stack |
| sand(t) | clamp(τ − t, 0, 1) (A1) | 0 … 1 |
| Δ_k | (X(x_k(a + 1)) − X(x_k(a))) · share | \|Δ\| ≤ 1; 0 when held; stands in `rods[k].z` |
| rod gain g_k | √(1.22² + (d + Δ_k)²) ÷ √(1.22² + d²), d the reach at tick a (A4) | every rod vertex keeps its distance from the axis (0.03 on the side rings) on every frame |
| film thickness at y | filmMin + (filmMax − filmMin) · clamp((y − 0.40) ÷ 0.44, 0, 1) (A5) | 240, 360, 480 at y 0.40, 0.62, 0.84 |
| slide, turn | −0.5 · share; 2π · share ÷ L | end at the next tick's cursor |
| on-mark weight | m(a) · (1 − share) + m(a + 1) · share | 0 … 1 |
| slot use of s | (1 − share) · [s = a mod L] + share · [s = (a + 1) mod L] | sums to 1 per dial |
| verdict | 0, 1 or 2 from the record's prefix | never from positions |

The film's 0.40 and 0.44 are `TimeglassShading.filmFloor` and `filmSpan`, computed from the scene compiler's `bobY` and
`bobRadius` and not encoded.

## Part codes (detail rows 0, 1, 2, 3)

| Part | Runs in vertex order (code: vertices) |
|---|---|
| marks | badge k: 6 · outline points (circle 72, triangle 18, square 24, diamond 24) |
| dial | sector s: 6 (2 · arcSteps + 2) = 84, 60, 48, 36; then glyph → L |
| pendulum | 0 shadow 52, 40, 28, 20; 1 rod 44, 44, 22, 22; 2 bob 145, 101, 65, 37 (locked 380, 212, 212, 92); 3 tag |
| cursor | 0 rail 44, 44, 22, 22; k + 1 pointer 37, 37, 17, 17 |
| verdict (synced) | ring k: 125, 95, 65, 45 |
| ground, frame, window, echoes, contact | not coded |

## Relationships

One level has one drawing and one scene cache; one snapshot has one `TimeglassStateUniforms` per present; one look table
serves every level; the palette and variety are fixed per level. Coded copies are keyed by `TimeglassLitKey` and
replaced only when the part's mesh changes.

## State transitions of the drawing

```text
             update(schedule, tick)            setTransition(a → b, i, N)
   rest(a) ───────────────────────► rest(t)    rest(a) ──► moving(min(a,b), frame) ──► rest(b)
      ▲                                                        │  restingTick, N = 0, bad frame,
      └──────────── Reduce Motion, multi-tick jump ◄───────────┘  not adjacent: cut to rest(b)

   lit ──(build or draw failure)──► fallback(reason) ──(setup on a new context)──► lit
   lit ──(memory warning, releaseGPU)──► released ──(next frame)──► lit (rebuilt, same pixels)
   coded ──(run mismatch)──► part uncoded, codeReason ──(next good mesh)──► coded
   shown(t) ──(cache refuses)──► shown(t), sceneReason ──(next good request)──► shown(u)
```

## Fixture format

No new file. Tests read the committed curriculum resource (SHA-256 `9eb661fd…0b75`) through its public loader and the
existing `r03-g19-*` levels of the scene tests. Expected numbers are Swift literals with a comment naming the model
output they come from.
