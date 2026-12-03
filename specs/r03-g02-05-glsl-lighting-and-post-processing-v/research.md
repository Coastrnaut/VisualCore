# Research: R03-G02-05 — Ripple Clockwork lighting and post-processing

## §0 Audit of the shared pieces (read from source on 2026-12-03)

| Piece | Signature (actual) | Use |
|---|---|---|
| `ShaderMeshRenderer` | `init(mesh:vertex:fragment:registry:vertexName:fragmentName:) throws`; `draw(blend:cullBackFaces:depthTest:uniforms:) throws`; `release()` | One per part. Streams `a_position` (0), `a_normal` (1), `a_uv` (2). |
| `Mesh` (VisualCoreScenes) | `positions`, `normals`, `uvs: [Vec2]`, `indices` (all `var`) | The ripple sheet carries its normalised height in `uv.x`. |
| `MeshShapes.surface` | `(columns:rows:closedU:closedV:budget:_ point: (Double, Double) -> Vec3) throws(MeshError) -> Mesh` | Ripple grid; area-weighted normals; uv = (u, v). |
| `ResourceRegistry.makeRenderTarget` | `(width:height:format: = .rgba8, depth: Bool = false, label:)` | Owned depth target. |
| `ResourceRegistry.program` | caches by the SHA-256 of the expanded sources | Shared programs: retire, don't release (R03-G01-04/05 pattern). |
| `SurfaceShading` | `rimEmission(normal:toViewer:power:intensity:) throws`; `thinFilm(cosTheta:thicknessNm:filmIndex:) throws` | CPU twin terms (R03-F05). |
| `vc/surface.glsl`, `vc/spectral.glsl`, `vc/color.glsl` | `vc_rimEmission`, `vc_thinFilm`, `vc_linearToOklab`, `vc_oklabToLinear`, `vc_srgbEncode` | GPU terms. |
| `ShaderBundle.visualCoreIncludes` | every file in `GLSL/vc/` of VisualCoreRendering's resources | A new `vc/lighting.glsl` is found without registration. |
| `PerceptualColor` (VisualCoreParameters) | `oklab(fromLinear:)`, `linear(fromOklab:)` | CPU twin of the ripple spectrum. |
| `EffectScene` (VisualCoreEffects) | `init(content:graph:)`; `reduceFlashing`; `bypassEffects`; `lastError`; 8-bit scene target | Wraps the lit drawing. |
| emissive pass | threshold 0…16, knee 0…1, intensity 0…4, radius 1…16, quality 0/1, exposure −4…4, tonemap 0…2 | The glow; prefilter on luminance with a soft knee. |
| `QualityGovernor` (VisualCoreDiagnostics) | `init(levelCount:pin:)`, `decide(conditions:now:)` — thermal state and Low Power Mode only | Unchanged; frame-time stepping is a separate shared type (D5). |
| `HelixQualityGovernor`, `HelixShading` (R03-G01-05) | game-private governor and base lighting | The private copies the owner ruling forbids repeating; Helix keeps them (completed work stays). |

Verdict: every shared piece exists except a frame-time governor and the base lighting function, which this feature
adds to VisualCore (D5, D6). So the public API baseline, `check_documented_api.py` and the two-chunk reference
regression are required.

## Decisions

### D1 — Glow from luminance on the 8-bit target

- **Decision:** parts write sRGB-encoded colour ≤ 1 per channel; threshold 0.55, knee 0.5 (soft start 0.275).
  Particle peak ≥ 0.9, path ≥ 0.7, node 0.6 … 0.7 (clarification 4); gear rings, volumes and the ripple sheet are
  capped at luminance 0.25.
- **Rationale:** the shared 8-bit scene target stays unchanged; only emitters reach the knee.
- **Alternatives:** a half-float target (ADR, double memory); a glow-layer pass (second geometry pass).

### D2 — Programs per part class

- **Decision:** six fragment programs via an `RC_CLASS` define: 0 path, 1 particle, 2 node, 3 gear ring, 4 matte
  (volumes) and 5 ripple sheet, with one shared vertex stage and one shading function. Tier switches are
  uniforms. Programs compile once per drawing.
- **Rationale:** per-class parity is exact; a tier change recompiles nothing.
- **Alternatives:** one program with a class uniform (branchy, harder parity); a define per tier (24 programs).

### D3 — Ripple sheet on the CPU (clarifications 1, 2)

- **Decision:** `ClockRippleSheet.mesh(level:settings:tick:look:frame:)` builds a `MeshShapes.surface` grid of
  `rippleGrid` cells per side over ±1.3 R around the path's bounds centre, at z₀ = (lowest path z) − 0.25 R −
  amplitude, with heights from the formula and `uv.x` = (s + 1) ÷ 2, s the normalised height. The drawing rebuilds the
  sheet's renderer when the tick or setting changes (retiring the old one).
- **Rationale:** exact heights on the host; the fragment derives colour from `uv.x` with the shared OKLab functions,
  so the twin uses `PerceptualColor`.
- **Alternatives:** vertex-shader displacement (float copy of the formula, derivative normals).
- **Cost:** tier 0, 65 × 65 = 4,225 vertices, 24,576 indices; the formula has at most 8 sines per vertex: about 34 k
  sines per rebuild.

### D4 — Clamp tone map, exposure 0

- **Decision:** tone map 0, exposure 0 (as R03-G01-05 D4).

### D5 — Shared frame-time governor (owner ruling; clarification 3)

- **Decision:** `FrameTimeGovernor` in VisualCoreDiagnostics: a counter machine over `levelCount` levels (1 … 8) and a
  budget: down one level after `downAfter` (30) consecutive frames over budget, up after `upAfter` (120) consecutive
  frames under `fastFraction` (0.7) × budget, `cooldown` (30) frames between changes, non-finite or negative deltas
  ignored. Errors `FrameTimeGovernorError` (`.level`, `.levelCount`, `.budget`).
- **Rationale:** the Helix rule, generalised to any level count, reusable by every experience; `QualityGovernor`
  (thermal) is unchanged and the two compose (the presenter takes the coarser level).
- **Alternatives:** extending `QualityGovernor` (changes a shipped type); a game copy (owner ruling).

### D6 — Shared base lighting (owner ruling; clarification 3)

- **Decision:** `LitShading` and `LitLight` in VisualCoreShaderSource and `vc_litBase` / `vc_capLuminance` in
  `GLSL/vc/lighting.glsl`: hemisphere ambient (sky weight 0.5 + 0.5 n.z), Lambert key, Blinn–Phong specular, the
  1e-20 zero-vector guard, Rec. 709 luminance and the luminance cap. `LitLight` validates its ranges
  (`LitShadingError`). A shared parity test in VisualCoreRendering compares the GLSL with the twin on a grid (0/255
  target, 2/255 bound).
- **Rationale:** exactly the terms Harmonic Helix wrote privately; every later lit game needs them.
- **Alternatives:** adding them to `vc/surface.glsl` (that file is the emissive-term library of R03-F05; mixing
  changes its parity test).

### D7 — Silhouette masks and still statistics

- **Decision:** as R03-G01-05 D7: three draws per still (flat masks, lit without glow, lit with glow). Luminance
  order and hue on the 256 px stills; the glow band measured at 1,290 × 1,290 px (R03-G01-05 amendment 6).
- **Alternatives:** CPU projection (no class per pixel where parts overlap).

### D8 — Flash safety

- **Decision:** 60 consecutive ticks at tier 0 on a 128 × 128 px view (WCAG 2.x general flash measure, ≤ 3 flashes
  per 8 × 8 region). The ripple sheet moves every tick, but its luminance ≤ 0.25 bounds any change below the 0.1
  opposing-change threshold only if crests move smoothly; this is measured, not assumed.

### D9 — Shader includes

- **Decision:** fragments are pre-expanded against `ShaderBundle.visualCoreIncludes` (R03-G01-05 amendment 7), so
  `#include "vc/lighting.glsl"`, `vc/surface.glsl` and `vc/spectral.glsl` resolve.

## Amendment log (analyze, 2026-12-03)

Cross-checked against the source (`Packages/VisualCore/Package.swift` products, `VisualCoreRendering` test target
dependencies, `ClockSceneSnapshot`, `ClockSceneFraming`, `RippleClockworkSceneCompiler`, `EffectScene`,
`EffectGraphValidator`, `FullScreenShaderScene`):

1. The snapshot carries no bounds or reach, but the sheet needs both. The sheet now takes the snapshot and derives the
   centre from `ClockSceneFraming.bounds`, the lowest point from the path part's vertices and R from
   `RippleClockworkSceneCompiler.reach` (spec formula, data-model.md, contract).
2. Thread affinity was unstated: the sheet and the twin are pure and built on the caller's thread; GL objects are
   created, used and released only on the render thread of `RenderHost` (plan §Context lifecycle).
3. `VisualCoreRenderingTests` is an XCTest target that already depends on VisualCoreShaderSource and
   VisualCoreDiagnostics, so `LightingParityTests` (XCTest) needs no manifest change there; the only-testing selector
   is `VisualCoreRenderingTests/LightingParityTests`.
4. VisualCoreDiagnostics and VisualCoreShaderSource are pure products of the VisualCore package (`pure` list), so the
   Ripple scene target can depend on them on the host.
5. Identity: the unique mechanic is gear phase and ratio dials that time a particle's Fourier orbit through target
   nodes (R03-G02-01); the shader signature is a cyan rim-lit filament path and white-hot particle over a CPU-built
   spectral interference sheet, with thin-film gold gear rings (this feature). Harmonic Helix's signature (braided
   spirals through rings, no floor) stays distinct.

## Stale assumptions to verify before execution

- The camera of `ClockSceneFraming` frames the compiled parts; the sheet (±1.3 R) may extend past the still frame.
  That is accepted; the "far background" of SC-004 excludes sheet pixels by the mask.

- The sheet's crest motion per tick keeps every 8 × 8 region under the flash bound (T-measured).
- The particle emissive core reaches 0.9 at tier 0 without clipping its hue (it is white; hue not checked).
- The 1,290 px glow-band draws fit the 540 s run alongside the parity grids (Helix: about 70 s).

## Amendment log (implement, 2026-12-03)

1. **Node peak.** The data-model formula gives the green node an sRGB-encoded peak luminance of 0.82 (the key light
   and specular alone exceed 0.7), outside clarification 4's band 0.6 … 0.7. A node is therefore capped at linear
   luminance `ClockLook.nodeLuminanceCap` = 0.37 after its emission (twin and GLSL alike); the measured encoded peak
   is 0.638, still above the glow's soft start 0.275 and below the path's 0.977. Core gains: path 0.4, particle 0.8,
   node 0.25 on every tier; particle peak 1.0.
2. **One flash limiter.** `glowGraph(tier:reduceFlashing:)` halves the glow and appends the shared `flashLimit` pass
   as the data model says; the presentation therefore leaves `EffectScene.reduceFlashing` off, so the limiter runs once
   (the still test asserts the graph's pass runs and the scene's does not).
3. **Refusal names.** The soft-start rule reports `.range(field: "glow.softStart", value:)`; a non-finite reach is
   refused as `.sheet` (tasks.md), not `.range` (data-model.md), through an internal seam that takes the reach.
4. **Counters.** The lit drawing counts `partBuilds` and `sheetBuilds`; `rendererBuilds` is their sum, which the tests
   read.
5. **Look digest** pinned after two agreeing host runs: `2602c3c7afc5688a6b8c05c9dc68d82b002127864d34a3c5d520dd1a02808153`;
   after converge round 1 the encoding gained a constants line (part and node caps, sheet spectrum ends) and the digest
   is `9322dbc87b2bb60e22634c48af293593173c73fa7c47115227d651a84a75c65e`.
6. **Converge round 1.** The pass-through graph is shared (`EffectGraphDescription.passThrough` in
   VisualCoreEffectsGraph); `ClockLookTable.governor(level:budget:)` gives the shared `FrameTimeGovernor` with one level
   per tier; the shaders read the cap and the sheet colours from the scene target instead of keeping copies.

