# Data model: R04-F05

**Date**: 2026-12-27. All values are `Sendable` value types made fresh by their caller. Nothing here is `Codable`,
cached or saved. Games store rule state (ticks, solids, hues) and derive these values from it. Exact declarations and
the order of operations: [contracts/shaders.md](contracts/shaders.md).

## New types

| Type | Module | Fields | Invariant |
|---|---|---|---|
| `LitProgramStage` | VisualCoreRendering | class, two texts with names, `DefineSet` | none by itself; `table(stages:)` checks the set |
| `LitProgramTableError` | VisualCoreRendering | count, class, or class + stage + `ShaderSourceError` | always names the cause |
| `DispersedRays` | VisualCoreShaderSource | red, green, blue directions | unit within 1e-12, never zero |
| `DispersionError`, `ContourError`, `VertexMotionError` | VisualCoreShaderSource | the field, with the bad number where it is one | first failing check in the contract's order |
| `VertexMotion.Move` | VisualCoreShaderSource | centre, axis, (cosine, sine), growth, shift | unit axis; growth 1e-3 … 1e3 |
| `VertexMotion.Twist` | VisualCoreShaderSource | centre, axis, rate | unit axis |
| `GlowKey` | VisualCoreEffectsGraph | raw value 0 or 1 | only two values exist |
| `LitPieceScene` (debug and automation builds) | VisualCoreRendering | camera, order, one `LitPartDrawing<Int>` | main actor; owns its GPU parts between setup and teardown |

`ShadingVector` is internal. `GlowSetting` gains no field, so `encodingFields` and every look encoding stay.

## Values that change shape

| Value | Before | After | Stored anywhere |
|---|---|---|---|
| `PassSchemas` "emissive" | 7 parameters | 8, `key` default 0, range 0 … 1 | no |
| `ValidatedGraph.parameters` of an emissive pass | 7 entries | 8 | no |
| `EffectPassDescription.params` of a graph without `key` | 7 entries | the same 7 | it is what a graph encodes; unchanged |
| the same with `GlowKey.peak` | not possible | 8 entries | only in games that will ask for it |

## Lifecycle

```text
LitProgramStage ... table(stages:) -> [class: LitProgramSource] -> LitPartDrawing -> ResourceRegistry (cache, 64)
tick / TickBlend -> VertexMotion.Move or .Twist -> uniforms -> vc/motion.glsl -> pixels
                                 \-> original(_:) <- touch point (CPU only)
GlowSetting + GlowKey -> EffectGraphDescription -> EffectGraphValidator -> EmissivePass (peak program on first use)
```

- **Table:** built once per game, pure, kept by the game as a constant. A context loss does not touch it.
- **Peak program:** nil → built on the first frame with key 1 → kept until its runner is dropped with the context
  generation. A failed build leaves nil and throws.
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
| `glow-peak` (effects suite) | a 64 × 64 sRGB picture: colour x ÷ 9 (7 test hues) at level (y + 1) ÷ 64; threshold 0.55, knee 0.2, quality 0 | the whole pass against `EmissiveRun.reference` with key peak |

The dispersion grid keeps |k| ≥ 0.00108 and holds 799, 799 and 1,445 totally reflected cells for red, green and blue;
the contour grid keeps 0.005 spacings from the hard edges (model). `cellsKeepTheirDistance` recomputes both, so a
later edit of a grid cannot move a cell onto a jump.

## Stills (128 × 128, black background unless stated)

Camera as in `Round4GeometryStillsTests`: yaw −0.6, pitch 0.35, distance 3.0 × bounds radius, field of view 60°.

| Id | Parts and programs | Check |
|---|---|---|
| `stages` | three cubes; class 0 with `LitProgramUniforms.vertex`; classes 1 and 2 with one moving stage, class 2 with the define `STILL_TINT 1`; flat red, green, blue | each colour covers more than 0 and fewer than all pixels |
| `dispersion` | `PolytopeMeshes.chamfered` octahedron, flat normals; per channel `vc_sky` in greys along its ray; ratios 1/1.50, 1/1.52, 1/1.54 | some pixel has red − blue of at least 8/255; with three equal ratios the picture equals a second program with one ray within 1/255 |
| `contours` | `Mesh.uvSphere` of radius 1; value = world y, s = 0.16, h = 0.016, footprint 0.035 ÷ max(facing, 0.05) | near the centre rows above 230 and below 25; pixels with facing ≤ 0.4 differ by at most 2/255 |
| `motion` | three six-sided `Mesh.tube(path:)` prisms of 17 rings: at rest, moved, twisted (90° over its length) | against `ProjectedCoverage` of the twin-moved meshes: drawn ≥ 0.95, stray ≤ 0.02 |
| `glow-luminance`, `glow-peak` | red, blue and yellow tubes at least 24 pixels apart; threshold 0.55, knee 0.2, intensity 1, radius 4, quality 0 | outside each tube's mask dilated by 2: luminance key 0/255 around red and blue, more than 8/255 around yellow; peak key more than 8/255 around all three, hue within 10° (`HueReading`) |

The check numbers of the pictures are expectations. The first run records what it measured; a limit is changed only
with the reason in the tick.
