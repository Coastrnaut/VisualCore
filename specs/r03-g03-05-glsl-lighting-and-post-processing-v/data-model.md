# Data model: R03-G03-05 — Prism Symphony look

All values are pure Swift, deterministic and never persisted. Ranges are inclusive.

## Shared (VisualCore)

### GlowSetting (VisualCoreEffectsGraph)

| Field | Type | Range |
|---|---|---|
| threshold | Double | 0 … 16 |
| knee | Double | 0 … 1 |
| intensity | Double | 0 … 1.5 (`GlowSetting.intensityCap`) |
| radius | Int | 1 … 16 |
| quality | Int | 0 (half-size blur) or 1 (quarter) |
| softStartAbove | Double | finite, ≥ 0; `threshold · (1 − knee)` must exceed it |

`GlowSettingError.range(field:value:)`; check order: non-finite (threshold, knee, intensity, softStartAbove), then
the ranges in field order, then "softStart". `graph(reduceFlashing:) -> EffectGraphDescription` (research D1).

### HueWheel (VisualCoreParameters)

| Field | Type | Range | Default |
|---|---|---|---|
| steps | Int | 2 … 360 | 12 |
| lightness | Double | 0.05 … 0.95 | 0.72 |
| chroma | Double | 0 … 0.37 | 0.13 |
| startDegrees | Double | finite | 29 |

`HueWheelError.steps(Int)`, `.range(field:value:)`. `linear(step:) -> SIMD3<Double>` (any finite step, reduced mod
steps; non-finite step gives the grey of the wheel's lightness at chroma 0). `angle(step:) -> Double` (radians,
0 … 2π).

### LitPart / LitProgramSource / LitPartDrawing (VisualCoreRendering)

- `LitPart<Key>`: `key: Key`, `mesh: Mesh`, `programClass: Int` (0 … 63).
- `LitProgramSource`: `vertex`, `fragment`, `vertexName`, `fragmentName` (Strings).
- `LitPartDrawing<Key>` state: parts (draw order), renderers by key (with class), retired renderers (≤ 16 before a
  full release), owned depth target, built generation, `needsSync`; counters `partBuilds`, `programBuilds`.

## Prism Symphony (scene target)

### PrismLook (one tier)

| Field | Type | Range | Tier 0 / 1 / 2 / 3 |
|---|---|---|---|
| tier | Int | 0 … 3 | 0 / 1 / 2 / 3 |
| light | LitLight | shared | key (0.35, −0.45, 0.82) normalised, intensity 0.9, sky (0.10, 0.11, 0.14), ground (0.03, 0.03, 0.04), specular 48 / 0.35 on all |
| rimPower | Double | 0.5 … 16 | 2.5 |
| rimIntensity | Double | 0 … 4 | 0.6 |
| voiceCore | Double | 0 … 4 | 0.9 |
| ringCore | Double | 0 … 4 | 0.7 |
| prismRim | Double | 0 … 1 | 0.25 |
| iridescence | Bool | — | on / on / on / off |
| filmThicknessNm | Double | 100 … 1,000 | 420 |
| filmIndex | Double | 1.2 … 2.0 | 1.45 |
| waveLength | Double | 0.5 … 8 | 2.4 |
| waveAmplitude | Double | 0 … 0.5 | 0.35 / 0.35 / 0.30 / 0 |
| rhythmAmplitude | Double | 0 … 0.3 | 0.15 / 0.15 / 0.10 / 0.10 |
| beatPeriod | Int | 60 … 600 | 120 |
| crossOver | Double | 0.1 … 0.6 | 0.3 |
| glow | GlowSetting? | shared | (0.55, 0.5, 1.0, 8, 0) / (0.55, 0.5, 0.9, 6, 0) / (0.55, 0.5, 0.8, 4, 1) / nil |

Constants (not per tier, in the encoding's constants line): part luminance cap 0.25, unsounded grey (0.18, 0.18,
0.20), hue wheel (12, 0.72, 0.13, 29°). Extra rule: waveAmplitude + rhythmAmplitude ≤ 0.8.

### PrismLookTable

Four looks, tier i at index i; `standard`; `tier(_:) throws(PrismLookError)`; `glowGraph(tier:reduceFlashing:)`;
`governor(level:budget:)`; `encoded()` ("ps-look 1\n", constants line, one line per tier); `digest` (SHA-256 hex,
pinned).

### PrismLookError (reason code `r3-g03.look`)

`.tier(Int)`, `.range(field:value:)`, `.light(LitShadingError)`, `.coloring(String)`.

### PrismPartClass

`voice` 0, `prism` 1, `ring` 2, `link` 3; `PrismPartClass(kind:)` from `PrismPartKind`.

### PrismHueColoring

`voices(level:settings:snapshot:crossOver:) throws(PrismLookError) -> [Int: Mesh]` (voice index → coloured mesh);
`step(voice:x:hues:transfers:…)` internal; uv.x = step ÷ 12 in 0 … 1 (step reduced mod 12).

### PrismRingStates

`sounded: [Bool]`, `chord: [SIMD3<Double>]` (linear), one per junction; `init(level:settings:wheel:)` from
`PrismSymphonyField.judge`.

### PrismShading (CPU twin)

`shade(_ class:, role:, normal:, toViewer:, look:, uvx:, x:, beat:, sounded:, chord:) -> SIMD3<Double>` (sRGB 0 … 1)
and `linearColor(…)` (before encoding); constants `glassAlbedo` 0.10, `glassSpecular` 0.25, `filmWeight` 0.06,
`linkAlbedo` 0.10 (matte links); `fitted(_:)` mixes a colour with a channel above 1 towards its own grey before the
encoding (plan §Implementation decisions).

## Prism Symphony (iOS)

`PrismSymphonyLitDrawing`: snapshot, look, beat, ring states, coloured voice meshes, `fallbackReason`,
`coloringReason`, owned `LitPartDrawing<PrismPartKey>`, fallback `PrismSymphonyGeometryDrawing`.

## State transitions

- Setting change → new snapshot + new coloured voices + new ring states → voices whose uvs changed rebuild; rings
  change uniforms only.
- Tier change → new look (uniforms) and a new snapshot only when the detail tier changes (R03-G03-04).
- Beat → uniform only.
- Shader failure → fallback (until the next `setup`).
