# Research: R03-G01-05 — Harmonic Helix lighting and post-processing

## §0 Audit of the shared pieces (read from source on 2026-12-03)

| Piece | Signature (actual) | Use |
|---|---|---|
| `ShaderMeshRenderer` | `init(mesh:vertex:fragment:registry:vertexName:fragmentName:) throws`; `draw(blend:cullBackFaces:depthTest:uniforms:) throws`; `release()` | One per part. Streams: `a_position` (0), `a_normal` (1), `a_uv` (2). Uniforms are set through the closure. |
| `ResourceRegistry.makeRenderTarget` | `(width:height:format: = .rgba8, depth: Bool = false, label:)` | Owned depth target, as in `DepthMeshPass`. |
| `ResourceRegistry.program` | caches by the SHA-256 of the expanded sources | Programs are shared by every renderer with the same source, so `release()` of one deletes the program for all of them (the R03-G01-04 hazard). |
| `SurfaceShading` | `rimEmission(normal:toViewer:power:intensity:) throws` (power 0.5…16, intensity 0…16); `thinFilm(cosTheta:thicknessNm:filmIndex:) throws` (100…1,000 nm, index 1.2…2.0) | CPU twin terms. |
| `vc/surface.glsl` | `vc_rimEmission(n, v, power, intensity)`, `vc_thinFilm(cosθ, d, n)` | GPU terms; parity 0/255 (R03-F05). |
| `EffectScene` | `init(content:graph:)`; `reduceFlashing`; `flashLimitPerSecond` (0.3); `bypassEffects`; the scene target is 8-bit (`makeRenderTarget` default) | Wraps the lit drawing. |
| `emissive` pass | parameters: threshold 0…16, knee 0…1, intensity 0…4, radius 1…16, quality 0/1, exposure −4…4, tonemap 0…2 (0 clamp, 1 Reinhard, 2 ACES fit); refuses out-of-range values | The glow. It decodes the sRGB input to linear and prefilters on luminance with a soft knee (`EmissiveReference.prefilter`). |
| `EffectGraphDescription` | `init(version:passes:output:)`; source `"scene"` | Built from the look. |
| `FullScreenShaderScene` | `(fragment:fragmentName:bundle:)`, used by the R03-F05 parity tests | Parity grid. |

Verdict: every piece exists. VisualCore does not change, so no API baseline update and no reference regression are
needed. The reference regression still runs as the routine closing check.

## Decisions

### D1 — Glow from luminance on the 8-bit target (clarification 1)

- **Decision:** parts write sRGB-encoded colour of at most 1.0 per channel. Spiral cores reach luminance ≥ 0.7.
  Rings, volumes and markers are capped at 0.25 luminance. The glow uses threshold 0.55 and knee 0.5.
- **Rationale:** it works with the shared 8-bit scene target unchanged. The knee's soft start (0.275) lies above the
  cap, so only spirals glow.
- **Alternatives:**
  - a half-float scene target: needs an ADR and doubles the memory;
  - a separate glow-layer draw: costs a second geometry pass;
  - MRT emission: deferred by R03-F05.

### D2 — One program per part class

- **Decision:** there are three fragment programs, chosen with a `HH_CLASS` define: 0 spiral, 1 ring, 2 volume or
  marker. They share one vertex stage and one shading function. Tier switches are uniforms (`u_iridescence`), not
  defines.
- **Rationale:** at most 3 programs, all compiled once. A tier change recompiles nothing.
- **Alternatives:** a define per tier (12 programs, recompiled on every tier step) and a single program with a class
  uniform (branchy, and harder to keep in parity per class).

### D3 — Retire, don't release (the R03-G01-04 pattern)

- **Decision:** superseded renderers are retired and released together, with a retire limit of 16.
- **Rationale:** the registry shares programs by source, so releasing one renderer would delete a program that other
  renderers are still drawing with.
- **Alternatives:** changing `ShaderMeshRenderer.release` (a VisualCore change that needs an ADR and a failing test)
  and reference counting in the experience (duplicates registry logic).

### D4 — Clamp tone map, exposure 0 (clarification 2)

- **Decision:** tone map 0 and exposure 0.
- **Rationale:** the input is already at most 1.0 and the colour roles must keep their hues.
- **Alternatives:** ACES (shifts the hues of the cyan and magenta roles) and Reinhard (dims the frame).

### D5 — Governor as a pure counter machine (clarification 3)

- **Decision:** the state holds the tier, the over-budget run length, the under-budget run length and the frames
  since the last change.
  - **Down** one tier after 30 consecutive frames with delta > budget.
  - **Up** one tier after 120 consecutive frames with delta < 0.7 × budget.
  - **Cooldown:** no change within 30 frames of the last one.
  - **Clamp** to 0 … 3.
  - **Non-finite or negative deltas** are ignored.
- **Rationale:** deterministic, O(1), and testable with synthetic traces. The hysteresis band (0.7 … 1.0 × budget)
  stops oscillation.
- **Alternatives:** a moving average (lags, and its floating-point drift makes the tests brittle) and GPU timers (not
  available on every runtime).

### D6 — Parity by grid, stills by statistics (clarifications 4, 5)

- **Decision:** a 64 × 64 grid of (normal angle, view angle) per class is compared with the twin within 2/255. The
  stills are checked by:
  - luminance order;
  - mean spiral hue within 15° of its colour role;
  - the glow band (the 4 px outside a silhouette is brighter than with the glow off);
  - background bounds (< 5 % luminance beyond 16 px);
  - a runtime-to-runtime pixel difference of at most 2/255.
- **Rationale:** each property is measured where it is defined.
- **Alternatives:** a CPU rasteriser reference of whole lit frames (rasterisation and blur rounding would dominate
  the error).

### D7 — Silhouette masks for the still statistics

- **Decision:** the still test draws the same snapshot three times:
  1. with the unlit drawing in flat colour roles, giving a part-class mask per pixel;
  2. lit, with the glow bypassed (`bypassEffects`);
  3. lit with the glow.
- **Rationale:** the masks come from the GL path itself, so no CPU projection is needed. The glow band and the
  background distance are measured on mask 1.
- **Alternatives:** the CPU coverage projection of R03-G01-04. It is still valid for coverage, but it gives no class
  per pixel where parts overlap.

### D8 — Flash safety measurement

- **Decision:** draw 60 consecutive spin ticks at tier 0 on a 128 × 128 px view and track each 8 × 8 region's mean
  linear luminance. A flash is a pair of opposing changes of at least 0.1 each where the darker state is below 0.8
  (the general flash threshold of WCAG 2.x); every region must show at most 3 flashes in the 60 frames (one second at
  60 frames per second).
- **Rationale:** this is the standard photosensitivity measure; spin moves the spirals smoothly and the glow is
  constant, so no region should flash. A sum-of-changes bound was rejected: ordinary motion of a bright edge across a
  region exceeds it without any flash.
- **Alternatives:** a long animated run (owner rule: short tests).

## Amendment log (analyze, 2026-12-03)

Cross-checked against the source (Package manifests, `HarmonicHelixScene.swift`, `HarmonicHelixGeometryDrawing.swift`,
`EffectScene`, `ShaderLibrary` includes):

1. US1 AC1 demanded the role hue on every spiral pixel while SC-002 measures the mean hue; AC1 now refers to SC-002.
2. US2 AC1 said "brighter" without a number; it now uses SC-003's +0.02 band.
3. The over-quota edge case promised a counted skip that no code provides; it now states the shared behaviour
   (`EffectRenderer` refuses, `EffectScene` passes the scene through, `lastError` set) and T-008 proves every tier
   fits at the largest supported view.
4. The spec's input schema lacked `specularIntensity` and `filmIndex`, which data-model.md has; added.
5. The colour-role values live only in the iOS target (`HarmonicHelixGeometryDrawing.color(_:)`), but the pure twin
   needs them; T-003 adds `HelixColorRole.linear` in the scene target and agent D asserts equality with the drawing.
6. Implementation, 2026-12-03 (look-27-r3): at the 256 px still size the spiral tubes are about 1 px wide while the
   glow radius is in target pixels, so the band gain was 0.0003 … 0.004, far below SC-003's 0.02 bound, although the
   glow is the same. The bound is a phone-scale figure, the same view as the memory figures. SC-003 is now measured on
   the same three passes drawn at 1,290 × 1,290 px. look-27-r4 measured gains 0.021 … 0.050, with far background 0.
   The 256 px PNGs stay the still evidence. The tier-3 check (band change < 0.005) stays at 256 px.
7. Implementation, 2026-12-03 (look-27-r2): `ShaderMeshRenderer` expands with an empty `ShaderLibrary`, so
   `#include "vc/surface.glsl"` failed (`unknownInclude`) and every lit build fell back to the unlit drawing. The
   experience now pre-expands each fragment against `ShaderBundle.visualCoreIncludes`
   (`HarmonicHelixShaders.expandedFragment`); VisualCore is unchanged. This corrects the "Verified facts" line below,
   which held only for `FieldPass` and the parity scene, which pass that library explicitly.

Verified facts: VisualCoreShaderSource and VisualCoreEffectsGraph are pure targets of the VisualCore package (listed
in its `pure` products); VisualCoreEffects is a library product of VisualCoreRendering; `vc/surface.glsl` resolves
through the shared library include without a bundle file (R03-F05 parity tests); fragments carry no `#version` line
(the expansion adds it). Stale assumptions to verify before execution: the effect scene target is RGBA8 (read in
`EffectScene.makeSceneTarget`, default format); spin-tick rotation per tick is small enough that the flash count
stays ≤ 3 (measured in T-010, not assumed).

Unique mechanic and shader signature: phase dials that braid luminous spirals through ordered rings (R03-G01-01) and
the signature of rim-lit glowing filaments with iridescent rings over a black field (this feature).
