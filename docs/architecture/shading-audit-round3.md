# Shading audit for Round 3 (R03-F05)

**Date**: 2026-12-01 · **Gate**: R03-F05 · **Prior completions**: R02-F06 (shader source, defines and variants),
R02-F07 (emissive pass), R03-F02 (renderer audit) ·
**Specification**: [R03-F05](../../specs/r03-f05-shader-variant-compilation-and-emis/spec.md)

**Verdict:** three surface terms were missing and are now one GLSL library file, `vc/surface.glsl`, with a CPU twin,
`SurfaceShading`, in VisualCoreShaderSource. Every other Round 3 look reuses the emissive pass, the glow layer, the
colour library and the variant machinery. The GPU output equals the twin (max error 0/255 per 8-bit channel, tolerance
2) on the iOS 27.2 and iOS 26.5 simulators. All 8 variant combinations compile, link and match. The multiple render
target (MRT) emission path is deferred.

## Families and the shading they use

| Family (catalog `design.geometry`, `design.hero_art`) | Games | Uses |
|---|---|---|
| Wave mathematics: membranes, ribbons | 12 | **new** `vc_rimEmission` (membranes glow at the rim), **new** `vc_thinFilm` (iridescent membranes); existing emissive pass and glow layer |
| Chromatic logic: translucent solids, emissive edges | 7 | **new** `vc_rimEmission`, **new** `vc_thinFilm`; existing `spectral.glsl` (OkLab, hue rotation, colour-vision simulation) and `clue.glsl` |
| Temporal puzzles: motion trails, ghost snapshots | 3 | **new** `vc_ghostFade` (fade by age over life); existing `TrailLayer` and premultiplied blending |
| Crystal solids: bevelled prisms, faceted shells | 3 | **new** `vc_thinFilm` (iridescent shells); existing `color.glsl`, `palette.glsl` and the emissive pass |

Reused without new code:

- the emissive pass: bright extraction, blur, exposure, tone mapping and composite, in
  `Packages/VisualCoreRendering/Sources/VisualCoreEffects/EffectPasses.swift` and `EffectShaders.swift`, with its
  reference in `Packages/VisualCore/Sources/VisualCoreEffectsGraph/EmissiveReference.swift`;
- the colour library: `Packages/VisualCoreRendering/Sources/VisualCoreRendering/GLSL/vc/spectral.glsl`, `color.glsl`
  and `palette.glsl`;
- the variant machinery: `ShaderLibrary`, `DefineSet`, `VariantSwitch` and `ShaderVariantSet`.

## New functions and evidence

| GLSL (`vc/surface.glsl`) | CPU twin (`SurfaceShading`) | Parity grid (64 × 64 cells) | iOS 27.2 | iOS 26.5 |
|---|---|---|---|---|
| `vc_rimEmission` | `rimEmission(normal:toViewer:power:intensity:)` | angle π/2 · x/63 against view (0, 0, 1); power 2 and 4 | 0/255 | 0/255 |
| `vc_thinFilm` | `thinFilm(cosTheta:thicknessNm:filmIndex:)` | cosθ (x + 0.5)/64, thickness 100 + 900 · y/63 nm, index 1.33 | 0/255 | 0/255 |
| `vc_ghostFade` | `ghostFade(age:life:curve:)` | age x/63, life 1, curve 0.5 + 3.5 · y/63 | 0/255 | 0/255 |

- **Thin film:** at normal incidence and index 1.33, the 100…1,000 nm sweep gives all three channels as the dominant
  channel. This is a host test.
- **Library file:** 2.2 KB, under the 8 KiB limit. It uses `highp`, has no `#version` line and is guarded by
  `VC_SURFACE_GLSL`.
- **Out-of-range inputs:** the GLSL clamps them; the twin refuses them with `SurfaceShadingError`.
- **Leaks:** every parity frame left 0 leaked GPU objects.

## Variant set

`VC_RIM`, `VC_IRIDESCENCE` and `VC_GHOST`, each ∈ {"0", "1"}, give 8 combinations. Each combination's `DefineSet`
lines are placed after the precision line of a test fragment and compiled through `FullScreenShaderScene`
(research N2). Each branch writes its own channel, so the test proves that every switch turns its term on and off, not
only that the source compiles. Result: 8 of 8 combinations compile, link and match the twin at 0/255, on both runtimes.

Refusals before compilation (research N1):

- No combination carries `VC_RIM=2`, because the value list is closed.
- `VariantSwitch` refuses a value with a line break, which would inject a second `#define`.
- It also refuses a duplicate value, a reserved `GL_` name and an empty value list.
- `ShaderVariantSet` refuses a duplicate switch.

## Refusal counts

| Area | Refused | Count |
|---|---|---|
| `SurfaceShading` | power 0.4 and 17, intensity −1, cosθ 1.1, thickness 99 and 1,001, film index 1.1 and 2.1, age −1, life 0, curve 0.4 and 4.1 | 12 |
| Variants | see the list above | 5 |

Each `SurfaceShading` refusal is asserted against its exact error case.

## Deferred: the MRT emission path

The deferred path would write colour and emission in one draw. It is not needed for Round 3: the glow layer already
gives selective emission (a glow is drawn as its own premultiplied layer and goes through the emissive pass). An MRT
path is an optimisation whose cost and benefit can be measured only on devices. R03-F02 proved that two draw buffers
work on both simulators, so nothing blocks it later. It will be revisited at R03-F06 (batching).

The per-fragment GPU cost of the surface functions on D1–D3 is measured in the device campaign after
ImplementationLock-100 (T-R03F05-018).

## Run-checks of gate R03-F05

| Check | Result |
|---|---|
| `baseline-host`, `baseline-rendering-27` | exit 0 |
| `host-shading` | exit 1: `SurfaceShading.swift` lacked `import Foundation` for `pow` and `cos` |
| `host-shading-r2` | exit 0, after the import was added |
| `parity-27` | exit 65: a typed-throws closure in the refusal helper did not compile |
| `parity-27-r2` | exit 0, 5 tests |
| `parity-26` | exit 0, 5 tests |
| `public-api` | exit 0, 6 declarations added, 0 undocumented |
| `documented-api` | exit 0 |
