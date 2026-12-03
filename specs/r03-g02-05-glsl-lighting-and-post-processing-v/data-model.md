# Data model: R03-G02-05 — Ripple Clockwork lighting

## Shared (VisualCore)

### FrameTimeGovernor (VisualCoreDiagnostics)

| Field | Type | Rule |
|---|---|---|
| `levelCount` | Int | 1 … 8 (`.levelCount` otherwise) |
| `level` | Int | 0 … levelCount − 1 (`.level` otherwise); 0 is the richest |
| `budget` | Double | finite, > 0 seconds (`.budget` otherwise); default 1/60 |
| `slowRun`, `fastRun`, `sinceChange` | Int | counters, start 0 |
| statics | | `downAfter` 30, `upAfter` 120, `cooldown` 30, `fastFraction` 0.7 |

`step(delta:)`: ignore non-finite or negative; delta > budget → slowRun + 1, fastRun 0; delta < 0.7 · budget →
fastRun + 1, slowRun 0; otherwise both 0; sinceChange + 1; from sinceChange ≥ 30: slowRun ≥ 30 and level <
levelCount − 1 → level + 1; else fastRun ≥ 120 and level > 0 → level − 1; a change resets the three counters.

### LitLight and LitShading (VisualCoreShaderSource)

| Field | Range |
|---|---|
| `keyLight` | finite, non-zero (stored normalised) |
| `keyIntensity` | 0 … 4 |
| `ambientSky`, `ambientGround` | linear RGB, each 0 … 1 |
| `specularPower` | 1 … 128 |
| `specularIntensity` | 0 … 1 |

`base(n, v, light)` = ground + (sky − ground) · (0.5 + 0.5 n̂.z) + keyIntensity · max(n̂·l̂, 0) (scalar added to every
channel); `specular` = specularIntensity · max(n̂·ĥ, 0)^power, 0 when n, v or h is zero; n̂ = 0 for |n|² < 1e-20.
`luminance(c)` = 0.2126 r + 0.7152 g + 0.0722 b; `capLuminance(c, cap)` = c · min(1, cap ÷ max(lum, 1e-5));
`encode` = the piecewise sRGB transfer. Errors `LitShadingError` (`.keyLight`, `.keyIntensity`, `.ambient`,
`.specularPower`, `.specularIntensity`).

## Ripple Clockwork

### ClockLook (one tier) and ClockGlow

| Field | Range | Tier 0 / 1 / 2 / 3 |
|---|---|---|
| `tier` | 0 … 3 | |
| `light` | `LitLight` | key (−0.4, −0.5, 0.77) normalised, keyIntensity 0.8, sky (0.10, 0.12, 0.18), ground (0.03, 0.03, 0.05), specular 48 / 0.35 |
| `rimPower`, `rimIntensity` | 0.5 … 16, 0 … 4 | 3.0, 0.8 |
| `pathCore`, `particleCore`, `nodeCore` | 0 … 4 | tuned to the clarification-4 peaks (pinned by tests) |
| `iridescence` | Bool | on / on / on / off |
| `filmThicknessNm`, `filmIndex` | 100 … 1,000, 1.2 … 2.0 | 420, 1.45 |
| `rippleGrid` | 32 … 96 | 64 / 48 / 40 / 32 |
| `rippleAmplitude` | 0 … 0.1 | 0.05 |
| `glow` | `ClockGlow?` | (0.55, 0.5, 1.0, 8, half) / (0.55, 0.5, 0.9, 6, half) / (0.55, 0.5, 0.8, 4, quarter) / nil |

`ClockGlow`: threshold 0 … 16, knee 0 … 1, intensity 0 … 1.5, radius 1 … 16, quality 0 or 1, exposure 0, tone map 0.
Refusals: `ClockLookError` with reason code `r3-g02.look` (`.tier`, `.range(field:value:)`, `.light(LitShadingError)`).

### ClockLookTable

The four tiers in order; `digest` = SHA-256 of the canonical encoding (fields in declaration order, Doubles as
`%.17g`, one tier per line, prefix `"rc-look 1\n"`); `glowGraph(tier:reduceFlashing:)` → `EffectGraphDescription?`
(emissive, intensity halved and flash limit appended under Reduce Flashing; nil at tier 3).

### ClockPartClass and ClockShading

Classes: `path`, `particle`, `node`, `ring`, `matte`, `sheet`. `ClockShading.shade(class, role, normal, toViewer, look,
sheetHeight:)` → sRGB 0 … 1:

- base = role · `LitShading.base` + `LitShading.specular` (white);
- path, particle, node: + `SurfaceShading.rimEmission` · role + core · mix(role, white, 0.5); a node is then
  capped at linear luminance 0.37 (`ClockLook.nodeLuminanceCap`, research amendment 1);
- ring: + thin film (when `iridescence`) · 0.5, then `capLuminance(·, 0.25)`;
- matte: `capLuminance(·, 0.25)`;
- sheet: role replaced by the spectrum colour at s (OKLab lerp deep blue (0.02, 0.05, 0.35) → violet (0.30, 0.08,
  0.45), linear), then `capLuminance(·, 0.25)`;
- clamp 0 … 1, encode.

### ClockRippleSheet

Inputs: level, settings, tick (reduced mod 512), look and the compiled `ClockSceneSnapshot` (bounds centre from
`ClockSceneFraming.bounds`, lowest z of the path part's vertices); reach R from `RippleClockworkSceneCompiler.reach`.
Built on the caller's thread (pure); the drawing uploads it on the render thread. Output: a
`Mesh` of (grid + 1)² vertices, uv.x = (s + 1) ÷ 2, and `heights(at:)` for tests. Formula in spec §Ripple formula.
Errors: `ClockLookError.range` for a non-finite reach; mesh errors propagate as `.sheet(String)`.

### RippleClockworkLitDrawing (iOS)

State: snapshot, look, sheet mesh, renderers by part, retired renderers (≤ 16), owned depth target,
`fallbackReason: String?`, counters `programBuilds`, `rendererBuilds` for tests.
