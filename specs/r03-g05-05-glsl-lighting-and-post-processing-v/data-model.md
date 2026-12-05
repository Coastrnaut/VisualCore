# Data model: R03-G05-05 — Color Alchemy Spires look

All values are pure Swift, deterministic and never persisted. Ranges are inclusive.

## Shared (VisualCore)

### RadialGradient (VisualCoreParameters)

| Field | Type | Range |
|---|---|---|
| inner | SIMD3<Double> | each channel finite, 0 … 1 |
| outer | SIMD3<Double> | each channel finite, 0 … 1 |
| radius | Double | finite, > 0 |
| falloff | Double | finite, > 0 |

`color(at q:)` = mix(inner, outer, clamp(q ÷ radius, 0, 1)^falloff); non-finite q counts as 0. Refusal:
`RadialGradientError.range(field:value:)`, fields checked in the order inner r g b, outer r g b, radius, falloff.

### FlashCounter (VisualCoreTestSupport)

Stateless. `flashes(_:swing:darker:)` (defaults 0.1, 0.8), `mostInWindow(_:window:swing:darker:)` (default window
60), `regionMeans(rgba:width:height:region:)`, `linearLuminance(rgba:offset:)` (research D2), and the public sRGB
`decodeTable` (256 entries; research I2).

## Color Alchemy Spires (scene target)

### SpireLook (one tier)

| Field | Type | Range | Tier 0 / 1 / 2 / 3 |
|---|---|---|---|
| tier | Int | 0 … 3 | 0 / 1 / 2 / 3 |
| light | LitLight | shared | key (0.35, −0.45, 0.82) normalised, intensity 0.9, sky (0.10, 0.11, 0.14), ground (0.03, 0.03, 0.04), specular 48 / 0.35 |
| glassRimPower | Double | 0.5 … 16 | 2.5 |
| glassRimIntensity | Double | 0 … 4 | 0.35 |
| glassTint | Double | 0 … 1 | 0.7 |
| filmThickness | Double | 100 … 1,000 (nm) | 420 |
| filmIndex | Double | 1.2 … 2.0 (shared) | 1.45 |
| filmStrength | Double | 0 … 1 | 0.35 / 0.35 / 0.20 / 0 |
| (constant) sheenEdgePower | Double | 8 | the sheen weight (1 − cosθ)^8 keeps it at the edges (research I7) |
| beamCore | Double | 0 … 4 | 1.6 |
| pulseLength | Double | 0.05 … 1 | 0.25 |
| pulseAmplitude | Double | 0 … 0.5 | 0.20 / 0.20 / 0.15 / 0 |
| rhythmAmplitude | Double | 0 … 0.3 | 0.10 / 0.10 / 0.08 / 0.08 |
| beatPeriod | Int | 60 … 720 | 480 |
| backdrop | RadialGradient | shared; each channel ≤ 0.05 | inner (0.030, 0.020, 0.045), outer (0.004, 0.003, 0.008), radius 1, falloff 1.5 |
| glow | GlowSetting? | shared, softStartAbove 0.25 | (0.55, 0.5, 1.0, 8, 0) / (0.55, 0.5, 0.9, 6, 0) / (0.55, 0.5, 0.8, 4, 1) / nil |

Cross-field rule: pulseAmplitude + rhythmAmplitude ≤ 0.8 (already implied by the two ranges, 0.5 + 0.3; kept as a
guard should a range widen). Check order (research D7): tier, non-finite numbers in
field order, ranges in field order, the cross-field rule, beat period, backdrop channels ≤ 0.05, then the glow. Values
are proposals tuned by the probe (T-002) and recorded in plan §Implementation decisions.

### SpireLookTable

Exactly four looks, tier i at index i; `standard`; `look(tier:)`, `glowGraph(tier:reduceFlashing:)`,
`governor(level:budget:)`, `lines()`, `encoded()`, `digest` (header "cas-look 1", constants line, one line per tier).

### SpireLookError

`.tier(Int)`, `.range(field: String, value: Double)`, `.codes(part: String)`; `reasonCode` "r3-g05.look".

### SpirePartClass

stone, glass, tip, rock, beam, emitter, receiver (raw values 0 … 6); the backdrop is shaded apart.

### SpireDiscCodes

Code per vertex of a plinth, fixed or tray part: 0 stone, k + 1 glass of tray kind k (1 … 6), 7 tip; written as
code ÷ 8 in uv.x of a copy (research D4). Rocks carry no codes.

### SpireBeamUniforms (per beam)

| Field | Type | Rule |
|---|---|---|
| hues | [Int] (7) | source, then `trace` (n entries), padded with the last |
| target | Int | the beam's target hue, 0 … 11 |
| cells | Int | n, 2 … 6 |
| held | Bool | `beamHolds(level, beam:, stacks:)` |

Beam copies: uv.x 0 tube (uv.y arc fraction), 0.5 emitter, 1 receiver (research D5).

### SpireShading (CPU twin)

Stateless functions of (class, normal, toViewer, look, code or hue, arc fraction, beat, held) → linear RGB, plus the
fit and sRGB encode; `backdrop(q:look:)`; the class constants (stoneAlbedo, stoneCap, glassAlbedo, glassWhite,
tipAlbedo, rockAlbedo, rockCap, beamAlbedo, dimLevel, cap 0.25).

## State transitions

- Stacks change → the R03-G05-04 cache yields a new snapshot → parts whose mesh changed get new coded copies → beam
  uniforms recomputed → next frame.
- Frame → governor step → tier → look → glow graph (rebuilt only when the tier changes); beat = frame index mod period
  (0 under Reduce Motion).
- Memory warning, context loss, teardown → every GPU object released; CPU state kept; the next frame rebuilds.
- Shader build or draw failure → Lambert fallback for the drawing's lifetime; reason recorded.
