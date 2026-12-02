# Research: R03-F05 — Shader variant compilation and emissive pass (Round 3)

## 0. Read-only audit (2026-12-01; signatures verified)

- VisualCoreShaderSource: `ShaderLibrary` (`init()`, `expand(_:defines:)`, `expand(source:named:defines:)`,
  `expand(_:defines:precision:stage:)`, `versionLine = "#version 300 es"`, 64 KiB, depth 8), `DefineSet(_:) throws
  (DefineError)`, `VariantSwitch(name:values:) throws(VariantError)`, `ShaderVariantSet(_:) throws(VariantError)` with
  `combinations: [VariantCombination]` (`key`, `defines`), `PrecisionPolicy`, `RenderState`.
- VisualCoreRendering: the GLSL library is copied as a resource (`resources: [.copy("GLSL")]`, files under
  `Sources/VisualCoreRendering/GLSL/vc/`); `FullScreenShaderScene(fragment:fragmentName:bundle:)`,
  `RenderHost(scene:)`, `renderOneFrame(present:)`, `readPixels()`, `pixelSize`, `resources.stats.leaked`. The parity
  pattern of `SpectralShaderTests` (64 × 64 cells, 8-bit read-back, tolerance 2) and its CPU reference in
  VisualCoreParameters (`PerceptualColor`).
- VisualCoreEffects: the `emissive` pass and the premultiplied glow-layer path (R02-F07).

## Decisions

- **D1 — Library file** `vc/surface.glsl` with `vc_rimEmission`, `vc_thinFilm`, `vc_ghostFade` (clarifications 1–2),
  `highp`, no `#version`, guarded against double inclusion like the other files.
- **D2 — CPU twin** `SurfaceShading` in VisualCoreShaderSource: `rimEmission(normal:toViewer:power:intensity:)`,
  `thinFilm(cosTheta:thicknessNm:filmIndex:)`, `ghostFade(age:life:curve:)` in `Double`, throwing
  `SurfaceShadingError` for out-of-range inputs (the GLSL clamps instead).
- **D3 — GPU parity** `SurfaceShaderParityTests` in VisualCoreRenderingTests (the existing pattern; clarifications 3–4).
- **D4 — Variant set** `VC_RIM`, `VC_IRIDESCENCE`, `VC_GHOST` ∈ {0, 1} (8 combinations) over a test fragment source;
  each combination expanded with its `DefineSet` and compiled/linked through `FullScreenShaderScene` on both runtimes.
- **D5 — MRT deferred** (spec override): selective glow uses the existing glow layer.

## Pre-mortem (all Round 3 families' visual complexity)

If Round 3's looks fail: membranes glow everywhere instead of at the rim (D1's clamp and power), iridescence bands in
`mediump` (D1 requires `highp`; parity catches it), ghosts flash NaN at life end (clamp first), and a combination of
switches fails to compile only on one runtime (D4 compiles all 8 on both). Not covered: GPU cost per fragment on
devices (device campaign) and overdraw of translucent layers (R03-F06).
