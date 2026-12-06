# Data model: R03-G07-05 — Bessel Fountain look

All values are pure Swift, deterministic and never persisted. Ranges are inclusive.

## Shared (VisualCore)

### MeshHeightRamp (VisualCoreScenes)

Stateless. `ramped(_:axis:plane:scale:)`, `ramp(_:plane:scale:)` (research D1).

| Argument | Range | Rule |
|---|---|---|
| axis | any finite Vec3 (unit in practice) | p · axis = x · a.x + y · a.y + z · a.z |
| plane | any finite Double | the height that maps to 0.5 |
| scale | any Double | ≤ 0 or non-finite → every vertex 0.5 |
| result uv.x | 0 … 1 | (clamp((p · axis − plane) ÷ scale, −1, 1) + 1) ÷ 2; non-finite s → 0.5 |

## Bessel Fountain (scene target)

### FountainLook (one tier)

| Field | Type | Range |
|---|---|---|
| tier | Int | 0 … 3 |
| light | LitLight | shared ranges |
| waterTint | SIMD3<Double> | each channel 0 … 1 |
| waterRimPower | Double | 0.5 … 16 |
| waterRimIntensity | Double | 0 … 4 |
| glowBase | Double | 0 … 1 |
| glowSpan | Double | 0 … 2 |
| risingGain | Double | 1 … 4 |
| crownCore | Double | 0 … 4 |
| lidTint | Double | 0 … 1 |
| lidSheen | Double | 0 … 1 (0 = none) |
| beadCore, pumpCore | Double | 0 … 1 |
| rippleLength | Double | 0.05 … 1 |
| rippleAmplitude | Double | 0 … 0.5 |
| rhythmAmplitude | Double | 0 … 0.3 |
| beatPeriod | Int | 60 … 720 |
| backdrop | RadialGradient | shared ranges; channels ≤ 0.05 |
| glow | GlowSetting? | nil or shared ranges (intensity ≤ 1.5) |

Invariant: rippleAmplitude + rhythmAmplitude ≤ 0.8. Tier 3: lidSheen 0, rippleAmplitude 0, glow nil.

### FountainLookTable

`tiers` (4 looks, tier i at index i), `standard`, `look(tier:)`, `glowGraph(tier:reduceFlashing:)`,
`governor(level:budget:)`, `lines()`, `encoded()`, `digest` (SHA-256 of `encoded()` through `LookEncoding`).

### FountainLookError

`.tier(Int)`, `.range(field: String, value: Double)`, `.codes(part: String)`; `reasonCode` "r3-g07.look".

### FountainPartClass

water, waterRising, metal, crownPassed, crownDim, lidClear, lidTouched, modeBead, beadPositive, beadNegative,
tileUsed, tileUnused (research D2), plus the backdrop through `FountainShading.backdrop`.

### FountainPartCodes

Stateless. Runs per part (research D3): crowns code c + 1 (scale 32), lids code s + 1 (scale 16), emitter 0 stand,
1 … m mode beads, m + 1 … m + |ℓ| level beads (scale 16), pump j + 1 (scale 16). The sheet's copy is ramped with
`reach(level:)`; the rim is drawn as compiled.

### FountainStateUniforms

| Field | Type | Rule |
|---|---|---|
| crowns | [Float] (17) | 1 when `judge(...).crowns[c].passed`, else 0; padding 0 |
| lids | [Float] (8) | 1 when a lid covered by slab s is touched; padding 0 |
| rises | Bool | `judge(...).rises` |
| pumpUsed | Int | `judge(...).pumpUsed` |
| modes, sign | [Int] per slot | m of the term; sign of ℓ (−1, 0, 1) |

### FountainShading (CPU twin)

`linear(class:normal:toViewer:ramp:ripple:look:)` and `color(...)` (encoded sRGB); `backdrop(q:look:)`;
`ripple(radius:look:beat:)`; constants silver, gold, amber, cool, cyan, magenta, frosted white, albedos and caps
(research D2, tuned by the probe).

## State transitions

- Setting change → the R03-G07-04 cache yields a new snapshot → the sheet gets a new ramped copy, changed emitters and
  the pump new coded copies (rim, crowns and lids do not change with the setting) → state uniforms recomputed → next
  frame.
- Frame → governor step → tier → look → glow graph (rebuilt only when the tier changes); beat = frame index mod period
  (0 under Reduce Motion).
- Memory warning, context loss, teardown → every GPU object released; CPU state kept; the next frame rebuilds.
- Shader build or draw failure → flat fallback for the drawing's lifetime; reason recorded.
