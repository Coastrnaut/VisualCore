# Research: R03-G03-05 — Prism Symphony lighting and post-processing

## §0 Audit of the shared pieces (read from source on 2026-12-04)

| Piece | Signature (actual) | Use |
|---|---|---|
| `ShaderMeshRenderer` | `init(mesh:vertex:fragment:registry:vertexName:fragmentName:) throws`; `draw(blend:cullBackFaces:depthTest:uniforms:) throws`; `release()`; `mesh` | One per part; streams `a_position` (0), `a_normal` (1), `a_uv` (2). |
| `Mesh` (VisualCoreScenes) | `positions`, `normals`, `uvs: [Vec2]`, `indices` (all `var`); no colour stream | Voice tubes carry the fractional hue step ÷ 12 in `uv.x` (clarification 1). |
| `PartMeshDrawing<Key>` (VisualCoreRendering, R03-G03-04) | `update(_:)`, `sync(_:) throws`, `draw(colors:view:projection:fog:context:) throws`, `release()`, `retiredLimit` 16, `partBuilds`, `gpuParts`, `retiredCount`, `failAfterBuildsForTesting` | The unlit fallback (through `PrismSymphonyGeometryDrawing`) and the model for `LitPartDrawing` (D3). |
| `ResourceRegistry` | `makeRenderTarget(width:height:format:depth:label:) throws`; `release(_:)`; `generation`; programs cached by expanded source | Owned depth target; shared programs (retire, don't release). |
| `LitLight`, `LitShading` (VisualCoreShaderSource, R03-G02-05) | `LitLight(keyLight:keyIntensity:ambientSky:ambientGround:specularPower:specularIntensity:) throws(LitShadingError)`; `LitShading.base`, `.specular`, `.luminance`, `.capLuminance`, `.encode` | Base terms of the twin. |
| `vc/lighting.glsl` | `vc_litBase`, `vc_litSpecular`, `vc_capLuminance` | Base terms on the GPU. |
| `SurfaceShading` + `vc/surface.glsl` (R03-F05) | `rimEmission(normal:toViewer:power:intensity:) throws`, `thinFilm(cosTheta:thicknessNm:filmIndex:) throws`; `vc_rimEmission`, `vc_thinFilm` | Voice rim, prism rim and iridescence. |
| `PerceptualColor` (VisualCoreParameters, no dependencies) | `oklab(fromLinear:)`, `linear(fromOklab:)`, `oklch(fromOklab:)`, `oklab(fromOklch:)`, `intoGamut(oklch:)` (24-step chroma bisection, tolerance 1e-12) | CPU half of `HueWheel` (D2). |
| `vc/spectral.glsl` | `vc_linearToOklab`, `vc_oklabToLinear`, `vc_spectralInGamut(l, chroma, h)` (tolerance 1e-6), `vc_hueRotate` | GPU half of `HueWheel` (`vc/hue.glsl` includes it). |
| `EffectGraphDescription`, `EffectPassDescription`, `FlashLimiterModel` (VisualCoreEffectsGraph) | `EffectPassDescription(id:type:inputs:output:scale:params:)`; `FlashLimiterModel().limitPerSecond`; `effectSceneSource` | `GlowSetting.graph(reduceFlashing:)` (D1). |
| `EffectScene` (VisualCoreEffects, iOS) | `init(content:graph:)`; `bypassEffects`; `reduceFlashing`; `lastError` | Wraps the lit drawing. |
| `FrameTimeGovernor` (VisualCoreDiagnostics, R03-G02-05) | `init(level:levelCount:budget:) throws`; `step(delta:) -> Int` | Picks the tier, unchanged. |
| `ShaderBundleTests` (VisualCoreRendering) | an explicit list of the `GLSL/vc/` files | `vc/hue.glsl` is added to it. |
| `ClockGlow`, `ClockLook.glowGraph`, `RippleClockworkLitDrawing` (R03-G02-05) and Harmonic Helix's lit drawing (R03-G01-05) | game-private glow checks, glow graph and keyed shader-renderer table with owned depth target | The private copies the owner ruling forbids repeating a third time; they stay as they are (completed work stays). |
| `PrismSymphonyField` (R03-G03-01) | `hues(_:_:) -> [[HueStep]]`, `transfers(_:_:)`, `judge(_:_:) -> PrismJudgement` (`hues`, `junctionRoots`, `conflicts`) | The truth the colours portray. |
| `PrismSceneLayout` (R03-G03-04) | `columns`, `centres: [[Vec3]]`, `startX`, `endX`, `segment(_:)`, `midpoint(_:)` | Section and cross-over positions along x. |

Verdict: lighting, governor, surface terms, OKLab/OKLCh, the emissive pass and the flash limit exist. Three pieces
that a third game would copy are missing in VisualCore: a checked glow setting with its graph (D1), a hue wheel (D2)
and a keyed lit part drawing (D3). They are added; so the public API baseline, `check_documented_api.py` and the
two-chunk reference regression are required.

## Decisions

### D1 — `GlowSetting` (shared, VisualCoreEffectsGraph)

- **Decision:** `GlowSetting(threshold:knee:intensity:radius:quality:softStartAbove:) throws(GlowSettingError)` with
  the order non-finite, threshold 0 … 16, knee 0 … 1, intensity 0 … `intensityCap` (1.5), radius 1 … 16, quality
  0/1, then `threshold · (1 − knee) > softStartAbove` (the caller's part cap, finite, ≥ 0). `graph(reduceFlashing:)`
  returns the same graph Ripple's `ClockLook.glowGraph` builds: pass "glow" (`emissive`, input "input" ← scene,
  output "out", scale 1, exposure 0, tonemap 0); with Reduce Flashing the intensity is halved and pass "flashLimit"
  (`flashLimit`, limit `FlashLimiterModel().limitPerSecond`, linear 1) writes "limited", the output. Errors:
  `.range(field: String, value: Double)` with field names "threshold", "knee", "intensity", "radius", "quality",
  "softStart"; Prism maps them to `PrismLookError.range(field: "glow.<field>", …)`.
- **Rationale:** the checks and graph are identical in Ripple and Helix; a third copy is forbidden (owner ruling).
- **Alternatives:** a Prism-private `PrismGlow` (rejected, copy); rewriting Ripple to use it (rejected, completed
  work stays; a later feature may adopt it with unchanged digests).

### D2 — `HueWheel` (shared, VisualCoreParameters + `vc/hue.glsl`)

- **Decision:** `HueWheel(steps: Int = 12, lightness: Double = 0.72, chroma: Double = 0.13, startDegrees: Double =
  29) throws(HueWheelError)` (steps 2 … 360, lightness 0.05 … 0.95, chroma 0 … 0.37, start finite);
  `linear(step: Double) -> SIMD3<Double>`: hue angle start + 360° · step ÷ steps (step reduced mod steps, may be
  fractional), OKLCh → `intoGamut` → linear sRGB clamped 0 … 1; `uniforms` gives (steps, L, C, start radians) as
  floats. GLSL: `vec3 vc_hueWheel(float step, float steps, float l, float c, float startRad)` with the same 24-step
  bisection on `vc_spectralInGamut`. Parity within 2/255 on 12 × 64 fractional steps.
- **Rationale:** Z₁₂ hue games (this one, later chromatic games) need the same colour; numbers keep
  VisualCoreParameters free of dependencies (clarification 5).
- **Alternatives:** a 12-entry table (no fractional cross-over); `vc_hueRotate` of a base colour (two gamut maps,
  harder to twin exactly).

### D3 — `LitPartDrawing<Key>` (shared, VisualCoreRendering)

- **Decision:** the lit counterpart of `PartMeshDrawing`: `update(_ parts: [LitPart<Key>])` where `LitPart` holds
  key, mesh and program class (Int); `programs: (Int) -> LitProgramSource` given at init (vertex, fragment, names);
  `sync(_ registry) throws` builds a `ShaderMeshRenderer` per new key or changed mesh or changed class (old one
  retired), retires vanished keys, forgets an ended generation, releases everything past `retiredLimit` (16);
  `draw(context:clearColor:order:uniforms:) throws` clears an owned RGBA8 + depth target, draws the parts of each class
  in `order` (part order within a class) opaque with depth test LESS, calls `uniforms(key, class, program)` per draw,
  then blits colour to `context.framebuffer` (nearest) and restores depth, blend, framebuffer and viewport; counters
  `partBuilds`, `programBuilds` (first request of a class since release), `gpuParts`, `retiredCount`; seam
  `failAfterBuildsForTesting`; `release()` and `renderer(for:)`. Fail closed stays the caller's.
- **Rationale:** the exact table + target + blit of Ripple's and Helix's lit drawings; Prism would be the third copy.
- **Alternatives:** extend `PartMeshDrawing` with programs (changes a shipped type); keep a Prism copy (rejected).

### D4 — Part classes and programs

- **Decision:** four classes through a `PS_CLASS` define: 0 voice, 1 prism (glass), 2 ring, 3 link. One vertex
  stage passes world position, normal and uv. Ring sounded state, chord colour and beat are uniforms.
- **Rationale:** per-class parity; a setting change rebuilds only voices whose uvs changed; a ring state change is a
  uniform (FR-R03G0305-004).

### D5 — Glow budget on the 8-bit target

- **Decision:** threshold 0.55, knee 0.5 (soft start 0.275). Voice peak sRGB luminance ≥ 0.75 at wave crest, sounded
  rings ≥ 0.6, prisms (with rim) and links and unsounded rings capped at linear luminance 0.25 (prism rim highlight
  included). `softStartAbove` = 0.25.
- **Rationale:** only voices and sounded rings bloom; glass and links never wash out.

### D6 — Hue colouring of the voices (CPU)

- **Decision:** `PrismHueColoring.voices(level:settings:snapshot:crossOver:)` copies each voice part's mesh and
  writes uv.x = step ÷ 12 per vertex from its x: let the voice's prisms in path order sit at x₁ < … < x_m (from
  `PrismSceneLayout.centres[v]`), section k spans between them, and the cross-over of prism k covers
  [x_k − w_k/2, x_k + w_k/2] with w_k = min(crossOver, gap to each neighbour) (edge case); inside, f = (x − (x_k −
  w_k/2)) ÷ w_k, step = h(v, k − 1) + f · d_k where d_k is the short-way step count of δ_k (δ mod 12 in 0 … 11 → d
  = δ if δ ≤ 6 else δ − 12); outside, step = h(v, k). uv.y is kept. Cost O(vertices).
- **Rationale:** exact on the host; the twin reads the same uv; monotone and short-way by construction.

### D7 — Ring states

- **Decision:** `PrismRingStates(judgement:level:settings:)`: sounded[j] = !junctionRoots[j].isEmpty; colour[j] =
  OKLab mean of the three hue-wheel colours at the junction (h(v, k_v) of the junction's positions); unsounded rings
  use grey (0.18, 0.18, 0.2) linear. Passed as `u_sounded`, `u_chord`.

### D8 — Beat

- **Decision:** `beat = frameIndex mod beatPeriod` given by the caller (`setBeat(_:)`), 0 under Reduce Motion; the
  gain formula of the spec's input schema; on tier 3 waveAmplitude = 0.
- **Rationale:** deterministic, replayable; flash bound by arithmetic: a 120-frame sine of total amplitude ≤ 0.5 of
  the core gives one luminance cycle per 2 s (≤ 1 flash pair per 2 s per region, under 3 per second).

### D9 — Stills

- **Decision:** five curriculum levels at target setting, beat 0, tier 0, 512 × 512, written under
  `docs/apps/prism-symphony/stills-lit/<ios27|ios26>/ps-0X1.png` with SHA-256 in the test log; runtime difference ≤
  2/255 (clarification 4). Masks from `ProjectedCoverage` per part class (and per voice section by x range).
