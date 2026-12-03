# Data model: R03-G01-05

## HelixGlow

| Field | Range | Tier 0 / 1 / 2 |
|---|---|---|
| `threshold` | 0 … 16, and `threshold · (1 − knee)` > 0.25 (the cap) | 0.55 |
| `knee` | 0 … 1 | 0.5 |
| `intensity` | 0 … 1.5 (`HelixLook.glowCap`) | 1.0 / 0.9 / 0.8 |
| `radius` | 1 … 16 | 8 / 6 / 4 |
| `quarter` | Bool (emissive `quality` 1) | false / false / true |

Exposure is 0 and the tone map is 0 (clarification 2); neither is a field. Validation runs these checks in order:
non-finite, then threshold, knee, intensity, radius, then the cap rule. The first failure throws.

## HelixLook (one tier)

| Field | Range | Value on every tier |
|---|---|---|
| `tier` | 0 … 3 | its index |
| `keyLight` | unit vector, finite | normalize(0.4, −0.5, 0.77) |
| `keyIntensity` | 0 … 4 | 0.8 |
| `ambientSky`, `ambientGround` | linear RGB, each 0 … 1 | (0.20, 0.22, 0.30), (0.06, 0.05, 0.08) |
| `specularPower` | 1 … 128 | 48 |
| `specularIntensity` | 0 … 1 | 0.35 |
| `rimPower`, `rimIntensity` | 0.5 … 16, 0 … 4 | 2.5, 1.2 |
| `spiralCore` | 0 … 4 | 0.6 |
| `iridescence` | Bool | tiers 0–2 on, tier 3 off |
| `filmThicknessNm`, `filmIndex` | 100 … 1,000, 1.2 … 2.0 | 420, 1.33 |
| `glow` | `HelixGlow?` | tiers 0–2 per the table, tier 3 nil |

`HelixLookTable.standard` holds the four tiers. Its `encoded()` is canonical JSON: sorted keys, numbers written by the
shared `StableHash` canonical encoding, LF-terminated. Its `digest` is the SHA-256 hex of `encoded()`. The table has
no Reduce Flashing field: Reduce Flashing is applied when the glow graph is built (`glowGraph(reduceFlashing:)` halves
the intensity).

## HelixShading (CPU twin; the GLSL mirrors it term by term)

Inputs: class c ∈ {spiral, ring, matte}, role colour b (linear RGB, R03-G01-04 clarification 3), normal n, direction
to viewer v, and the look. Here l is the key light, h = normalize(l + v), and Y is Rec. 709 luminance.

```text
n̂, v̂, l̂ = normalised (zero vector → the term using it is 0)
ambient  = mix(ambientGround, ambientSky, 0.5 + 0.5 · n̂.z)
diffuse  = keyIntensity · max(dot(n̂, l̂), 0)
spec     = specularIntensity · pow(max(dot(n̂, ĥ), 0), specularPower)
base     = b · (ambient + diffuse) + spec
spiral:  rim = SurfaceShading.rimEmission(n, v, rimPower, rimIntensity)
         c   = base + mix(b, 1, 0.5) · (rim + spiralCore · max(dot(n̂, v̂), 0))
ring:    c   = base + (iridescence ? 0.5 · thinFilm(max(dot(n̂, v̂), 0), filmThicknessNm, filmIndex) : 0)
         c   = c · min(1, 0.25 / max(Y(c), 1e-5))
matte:   c   = c · min(1, 0.25 / max(Y(c), 1e-5))      (volumes and markers; no emission)
out      = sRGBEncode(clamp(c, 0, 1))
```

The ring and matte caps hold Y(c) at or below 0.25 before clamping, so they never glow (research D1). For spirals,
facing fragments get the core and silhouettes get the rim, so a spiral's peak luminance is at least 0.7. A host test
checks this over the grid for each colour role.

## HelixQualityGovernor

State: `tier` (0 … 3), `slowRun`, `fastRun`, `sinceChange` (Int ≥ 0), `budget` (> 0 s, default 1/60).
`step(delta:)` handles one frame:

1. Ignore a non-finite or negative delta.
2. If delta > budget, increment `slowRun` and reset `fastRun`. If delta < 0.7 · budget, increment `fastRun` and
   reset `slowRun`. Otherwise reset both.
3. Increment `sinceChange`.
4. If `sinceChange` ≥ 30:
   - `slowRun` ≥ 30 and tier < 3: tier + 1 (lower quality);
   - `fastRun` ≥ 120 and tier > 0: tier − 1.

   On a change, reset the runs and `sinceChange`.

Tier numbers follow the look table: 0 is the richest. The state is not persisted.

## Relationships

`HelixLookTable` → `HelixLook` → `glowGraph()` → `EffectGraphDescription` (the shared emissive pass, plus
`flashLimit` through `EffectScene.reduceFlashing`). `HarmonicHelixLitDrawing` draws a `HelixSceneSnapshot` with a
`HelixLook`. `HelixShading` and `HarmonicHelixShaders.shadingFunction` define the same function.
