# Data model: R04-F05

**Date**: 2026-12-27. All values are `Sendable` value types made fresh by their caller. Nothing here is `Codable`,
cached or saved. Games store rule state (ticks, solids, hues) and derive these values from it. Exact declarations and
the order of operations: [contracts/shaders.md](contracts/shaders.md).

## New types

| Type | Module | Fields | Invariant |
|---|---|---|---|
| `LitProgramStage` | VisualCoreRendering | class, two texts with names, `DefineSet` | none by itself; `table(stages:)` checks the set |
| `LitProgramTableError` | VisualCoreRendering | count, class, or class + stage + `ShaderSourceError` | always names the cause |
| `DispersedRays` | VisualCoreShaderSource | red, green, blue directions | unit within 1e-12, never zero (vector lengths 1e-10 … 1e150) |
| `DispersionError`, `ContourError`, `VertexMotionError` | VisualCoreShaderSource | the field, with the bad number where it is one | first failing check in the contract's order |
| `VertexMotion.Move` | VisualCoreShaderSource | centre, axis, (cosine, sine), growth, shift | unit axis; centre and shift within ±1e6; growth 1e-3 … 1e3 |
| `VertexMotion.Twist` | VisualCoreShaderSource | centre, axis, rate | unit axis; centre within ±1e6; rate within ±1e3 |
| `GlowKey` | VisualCoreEffectsGraph | raw value 0 or 1 | only two values exist |
| `LitPieceScene` (debug and automation builds) | VisualCoreRendering | camera, order, one `LitPartDrawing<Int>` | main actor; owns its GPU parts between setup and teardown |

`ShadingVector` is internal. `GlowSetting` gains no field, so `encodingFields` and every look encoding stay. The price:
a look digest does not tell the two keys apart. A game with the peak key appends the key's raw value to its encoding.

## Values that change shape

| Value | Before | After | Stored anywhere |
|---|---|---|---|
| `PassSchemas` "emissive" | 7 parameters | 8, `key` default 0, range 0 … 1 | no |
| `ValidatedGraph.parameters` of an emissive pass | 7 entries | 8 | no |
| `EffectPassDescription.params` of a graph without `key` | 7 entries | the same 7 | it is what a graph encodes; unchanged |
| the same with `GlowKey.peak` | not possible | 8 entries | only in games that will ask for it |

**Old stored values.** A `GlowSetting` is not `Codable`; looks store its five encoded fields, which stay. An
`EffectGraphDescription` is `Codable`: one stored without `key` decodes as before and is read as key 0. One that already
holds a `key` was read with the warning "unknown parameter"; from now on 0 … 1 is obeyed and anything else refused. No
graph in the repository holds one, and the format version stays 1.

## Lifecycle

```text
LitProgramStage ... table(stages:) -> [class: LitProgramSource] -> LitPartDrawing -> ResourceRegistry (cache, 64)
tick / TickBlend -> VertexMotion.Move or .Twist -> uniforms -> vc/motion.glsl -> pixels
                                 \-> original(_:) <- touch point (CPU only)
GlowSetting + GlowKey -> EffectGraphDescription -> EffectGraphValidator -> EmissivePass (peak program on first use)
```

- **Table:** built once per game, pure, kept by the game as a constant. A context loss does not touch it.
- **Peak program:** nil → built on the first frame with key 1 → kept until its runner is dropped with the context
  generation. A failed build leaves nil and throws; `EffectRenderer` then passes the input through and does not try
  again before the renderer is invalidated.
- **Spare renderers** (ruling R-reuse), per key of a `LitPartDrawing`: built for a class → drawn → kept as spare when
  only the class changes → drawn again when the class returns. A changed mesh or a vanished key retires it; `release()`
  frees it; a lost context forgets it. At most one renderer per class and key (two classes with a highlight, up to four
  where the marks have a variant too); none is saved.
- **No state machine** is added. Twins are functions of their arguments.

## Twin digest layout

SHA-256 over 264 little-endian `Int64`: each value × 1e9, rounded half away from zero, in this order.

| # | Fixtures | Values |
|---|---|---|
| 1 | P2 rays red, green, blue (x, y, z each); normal (0, 0, 1), ray (sin θ, 0, −cos θ): 60° with 1/1.50, 1/1.52, 1/1.54; 41° with 1.50, 1.52, 1.54; 0° with the same; 30° with 1, 1, 1; 85° with 0.5, 1, 2 | 45 |
| 2 | P3 with s = 1, h = 0.1: footprint 0.05, 0.2, 0.3, 0.5, 2 (outer), value 0, 0.125, 0.3, 0.5, −1.25, 7.1 (inner) | 30 |
| 3 | P4a: M1, M2, M3 (outer); point and normal pairs (1, 2, 3) with (0, 0, 1); (−4, 0.5, 2) with (0.6, 0, 0.8); (0, 0, 0) with (0.36, 0.48, 0.8); per pair position, normal, original (each x, y, z) | 81 |
| 4 | P4b: T1, T2, T3, the same pairs and order | 81 |
| 5 | peak cap: colours (2, 1, 0.5), (0.2, 0.1, 0), (0, 0, 3) (outer), caps 1, 0, NaN | 27 |

"Original" is the inverse applied to the fixture point itself. The angle in radians is degrees · π ÷ 180. No value lies
nearer than 0.0108 of a unit to a rounding edge (model), so a last-bit difference of a platform's sine cannot flip it.

| Move | centre | axis | angle | growth | shift |
|---|---|---|---|---|---|
| M0 | (0, 0, 0) | (0, 0, 1) | 0 | 1 | (0, 0, 0) |
| M1 | (0.1, −0.2, 0.15) | (0, 0, 1) | 0.9 | 1 | (0, 0, 0) |
| M2 | (0, 0.1, 0) | (1, 2, 2) ÷ 3 | −2.1 | 0.6 | (0.2, −0.1, 0.3) |
| M3 | (−0.1, 0, 0.2) | (2, −1, 2) ÷ 3 | 3.0 | 1.5 | (−0.3, 0.2, 0) |

| Twist | centre | axis | rate |
|---|---|---|---|
| T0 | (0, 0, 0) | (0, 0, 1) | 0 |
| T1 | (0.1, −0.2, 0.15) | (0, 1, 0) | 1.5 |
| T2 | (0, 0.1, 0) | (1, 2, 2) ÷ 3 | −3.0 |
| T3 | (−0.1, 0, 0.2) | (2, −1, 2) ÷ 3 | 2.5 |

P5 and P6 have too few values for a digest; their tests hold literals: `GlowKeyTests` the 14 prefilter colours,
`TravellingWaveBreathTests` bit equality with `gain`. The model's `fixture digest` over all 311 values is the record of
the model run only.

## Parity grids (64 × 64 cells, `ParityScene`, tolerance 2/255)

(x, y) is the cell, row 0 at the bottom. Shader and twin compute the inputs from the same formula and literals.

| Grid | Inputs | Written |
|---|---|---|
| `dispersion` | n = (0.36, 0.48, 0.8), t = (0.8, −0.6, 0), b = (0.48, 0.64, −0.6); θ = (x + 0.5) · 1.55 ÷ 64, φ = 0.4 · y; ray (t cos φ + b sin φ) sin θ − n cos θ; ratios of set ⌊y ÷ 3⌋ mod 4: outside, inside, (0.5, 1, 2), (1.1, 1.1, 1.1); normal negated when ⌊y ÷ 12⌋ is odd | the red, green or blue ray by y mod 3, as 0.5 + 0.5 · d |
| `contour` | s = 1 (y < 32) or 0.25; value s · (0.0625 · x − 1.98); footprint ÷ s by y mod 8: 0, 0.02, 0.05, 0.2, 0.25, 0.375, 0.5, 2; half width ÷ s by ⌊y ÷ 8⌋ mod 4: 0, 0.05, 0.1, 0.25 | the value in all channels |
| `move-position` | p = (x ÷ 63 − ½, y ÷ 63 − ½, ((7x + 3y) mod 64) ÷ 63 − ½); set M by (x + y) mod 4 | 0.5 + 0.25 · p′ |
| `move-normal` | n: z = (y + 0.5) ÷ 32 − 1, r = √(1 − z · z), a = 2πx ÷ 64, (r cos a, r sin a, z); set M | 0.5 + 0.5 · n′ |
| `twist-position` | the same p; set T by (x + y) mod 4 | 0.5 + 0.5 · p′ |
| `twist-normal` | the same p and n; set T | 0.5 + 0.5 · n′ |
| `peak-cap` | colour (2x ÷ 63, 2y ÷ 63, 2 · ((x + y) mod 64) ÷ 63); cap 0, 0.25, 0.5, 1 by y mod 4 | the capped colour |
| `glow-peak` (effects suite) | a 64 × 64 sRGB picture: colour min(⌊x ÷ 9⌋, 6) (7 test hues) at level (y + 1) ÷ 64; threshold 0.55, knee 0.2, quality 0 | the whole pass against `EmissiveRun.reference` with key peak |

The dispersion grid keeps |k| ≥ 0.00108 and holds 799, 799 and 1,445 totally reflected cells for red, green and blue;
the contour grid keeps 0.005 spacings from the hard edges (model). `cellsKeepTheirDistance` recomputes both, so a
later edit of a grid cannot move a cell onto a jump.

## Stills (128 × 128, black background unless stated)

Camera as in `Round4GeometryStillsTests`: yaw −0.6, pitch 0.35, distance D = 3.0 × bounds radius (half the diagonal of
the box around the meshes as drawn), field of view 60°. **Mask measure** of `stages` and `motion`, per colour: drawn =
share of the mask's cells with a lit cell within 1 (≥ 0.95); stray = share of the **lit** cells outside
`dilated(radius: 1)` (≤ 0.02). `ProjectedCoverage.ratios` divides stray by the empty cells instead, which lets a shape
in the wrong pose pass. A **control** is a mask of the wrong pose that must fail the same measure.

| Id | Parts and programs | Check |
|---|---|---|
| `stages` | three cubes of edge 1, centres 2 apart; class 0 with `LitProgramUniforms.vertex`; classes 1 and 2 with one moving stage, class 2 with the define `STILL_TINT 1`; flat red, green and (through the define) blue; the moving stage calls `vc_motionMove` with angle 0.7 about (0, 0, 1) through the cube's centre and shift (0, 0.6, 0) | mask measure per colour against the twin-moved cubes; control: the unmoved mask, for classes 1 and 2 |
| `dispersion` | `PolytopeMeshes.chamfered(_:depth:)`, depth 1, of the octahedron \|x\| + \|y\| + \|z\| ≤ 4, flat normals; per channel `vc_sky` along its ray, written without sRGB encoding: greys zenith 0.1, horizon 0.9, ground 0.05, sun direction (0, 1, 0), no dusk and no sun light, night 1; ratios 1/1.50, 1/1.52, 1/1.54 | at least 40 pixels with \|red − blue\| ≥ 8/255 (model: 90); with three equal ratios the picture equals a second program with one ray within 1/255 |
| `contours` | `Mesh.uvSphere` of radius 1; value = world y, s = 0.2, h = 0.02, footprint 2 · D · tan 30° ÷ 128 ÷ max(facing, 0.05) = 0.0469 ÷ max(facing, 0.05), one pixel in value units | in column 64 within 16 rows of the centre at least 4 pixels above 230 and 4 below 25 (model: 9 and 12); pixels with facing ≤ 0.4 differ by at most 2/255 |
| `motion` | three slabs 0.8 × 2 × 0.2 (x, y, z), each 16 stacked `Mesh.loft` walls merged, centred at x = −1.4, 0, 1.4, flat red, green, blue: at rest; moved about its centre (angle 1.0 about (0, 0, 1), growth 0.8, shift (0, 0.3, 0)); twisted about its own y axis with rate π ÷ 4 (90° over its length) | mask measure per colour against the twin-moved slab; controls: the unmoved mask for both, and the mask twisted with rate −π ÷ 4 (measured stray 0.27, 0.003 and 0.13, where the model's figures 0.52, 0.08 and 0.16 were wrong for three slabs; the twisted slab's unmoved mask fails by its drawn share, 0.919 against 0.95; corrected 2026-12-27) |
| `glow-luminance`, `glow-peak` | tubes 6 to 10 pixels wide in flat linear (1, 0, 0), (0, 0, 1), (1, 1, 0), at least 24 pixels apart; threshold 0.55, knee 0.2, intensity 1, radius 4, quality 0 | ring of a tube = its mask dilated by 6 without its mask dilated by 2. Luminance key: every ring pixel of red and blue is 0, the ring mean of yellow is above 8/255. Peak key: all three ring means are above 8/255 and their hue (`PixelStatistics.linearMean`, `HueReading`) is the tube's within 10° |

**Why these shapes.** A six-sided prism looks almost the same twisted or not: its silhouette moves by less than the one
pixel the measure forgives, so a shader that did nothing would pass (model: drawn 1.00, stray 0.00). The glow reaches at
most 10 pixels from a tube, so a ring at 3 to 6 pixels is lit by its own tube only.

The check numbers of the pictures are expectations. The first run records what it measured; a limit is changed only
with the reason in the tick.
