# Data model: R03-G06-05 — Gradient Locksmith look

All values are pure Swift, deterministic and never persisted. Ranges are inclusive.

## Shared (VisualCore)

### VertexCode (VisualCoreScenes)

Stateless. `coded(_:runs:scale:)`, `value(code:scale:)`, `code(uvx:scale:)`, `cappedTube(_:start:points:sides:)`
(research D1).

| Type | Field | Range |
|---|---|---|
| VertexCodeRun | count | ≥ 1 |
| VertexCodeRun | code | 0 … scale − 1 |
| (argument) | scale | 2 … 256 |

`VertexCodeError.runs(reason:)` with reason "scale", "count", "code", "total", "uvs" or "tube", checked in that
order. Decode: round(uvx · scale) clamped 0 … scale − 1, non-finite → 0. GLSL `vc_vertexCode(uvx, scale)`.

## Gradient Locksmith (scene target)

### LockLook (one tier)

| Field | Type | Range | Tier 0 / 1 / 2 / 3 |
|---|---|---|---|
| tier | Int | 0 … 3 | 0 / 1 / 2 / 3 |
| light | LitLight | shared | key (0.35, −0.45, 0.82) normalised, intensity 0.9, sky (0.10, 0.11, 0.14), ground (0.03, 0.03, 0.04), specular 48 / 0.35 |
| glassRimPower | Double | 0.5 … 16 | 2.5 |
| glassRimIntensity | Double | 0 … 4 | 0.35 |
| glassTint | Double | 0 … 1 | 0.7 |
| filmThickness | Double | 100 … 1,000 (nm) | 420 |
| filmIndex | Double | 1.2 … 2.0 (shared) | 1.45 |
| filmStrength | Double | 0 … 1 | 0.40 / 0.40 / 0.25 / 0 |
| pegCore | Double | 0 … 4 | 1.6 |
| hubCore | Double | 0 … 4 | 2.0 |
| beltCore | Double | 0 … 1 | 0.15 |
| pulseLength | Double | 0.05 … 1 | 0.25 |
| pulseAmplitude | Double | 0 … 0.5 | 0.30 / 0.30 / 0.20 / 0 |
| rhythmAmplitude | Double | 0 … 0.3 | 0.10 / 0.10 / 0.08 / 0.08 |
| beatPeriod | Int | 60 … 720 | 480 |
| backdrop | RadialGradient | shared; each channel ≤ 0.05 | inner (0.020, 0.025, 0.050), outer (0.003, 0.004, 0.010), radius 1, falloff 1.5 |
| glow | GlowSetting? | shared, softStartAbove 0.25 | (0.55, 0.5, 1.0, 8, 0) / (0.55, 0.5, 0.9, 6, 0) / (0.55, 0.5, 0.8, 4, 1) / nil |

Cross-field rule: pulseAmplitude + rhythmAmplitude ≤ 0.8 (implied by the ranges; kept as a guard). Check order
(research D5): tier, fields in order (non-finite or out of range), the cross-field rule, beat period, backdrop
channels ≤ 0.05, then the glow. Values are proposals tuned by the probe and recorded in plan §Implementation
decisions.

### LockLookTable

Exactly four looks, tier i at index i; `standard`; `look(tier:)`, `glowGraph(tier:reduceFlashing:)`,
`governor(level:budget:)`, `lines()`, `encoded()`, `digest` (header "gl-look 1", constants line, one line per tier).

### LockLookError

`.tier(Int)`, `.range(field: String, value: Double)`, `.codes(part: String)`; `reasonCode` "r3-g06.look".

### LockPartClass

glass, silver, gold, stem, ring, dim, belt, hubOpen, hubClosed (raw values 0 … 8); the backdrop is shaded apart.

### LockPartCodes

Per wheel part: runs of one block's vertex count with code spoke + 1 in sector order, then the handle or teeth with
code 0; scale 16. Pins part: runs of one peg's vertex count with code i + 1; scale 64. Belt: both tubes' cap fans
re-marked (uv.y 0 and 1). Hub: none. (Research D3.)

### LockPinUniforms

| Field | Type | Rule |
|---|---|---|
| held | [Bool] (P) | `judge(level, offsets:).pins[i].holds` |
| glow | [Int] (P) | `pins[i].outer`, 0 … 11 |
| dim | [Int] (P) | (`pins[i].inner` + δ_i) mod 12 |
| packed | [Float] (60) | held ? glow + 1 : −(dim + 1); 0 beyond P |
| open | Bool | `judge(level, offsets:).isOpen` |
| wheelHues | [[Int]] (W × 12) | per wheel part `part.hues` (= `shown` per spoke), padded with 0 |

### LockShading (CPU twin)

Stateless functions of (class, normal, toViewer, look, hue, arc fraction, beat) → linear RGB, plus the fit and sRGB
encode; `backdrop(q:look:)`; the class constants (glassWhite, glassAlbedo, glassCap 0.25, sheenEdgePower 8,
silverColor, goldColor, metalAlbedo, metalCap, pegAlbedo, dimLevel, dimCap 0.25, amber, beltAlbedo, beltCap 0.25,
warm, headHeight 0.27).

## State transitions

- Offsets change → the R03-G06-04 cache yields a new snapshot → wheel parts whose mesh changed get new coded copies
  (the pins, belt and hub meshes do not change with the offsets) → pin and wheel uniforms recomputed → next frame.
- Frame → governor step → tier → look → glow graph (rebuilt only when the tier changes); beat = frame index mod period
  (0 under Reduce Motion).
- Memory warning, context loss, teardown → every GPU object released; CPU state kept; the next frame rebuilds.
- Shader build or draw failure → Lambert fallback for the drawing's lifetime; reason recorded.
