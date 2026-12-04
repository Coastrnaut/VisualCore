# Research: R03-G04-05 — Harmonic Archipelago lighting and post-processing

## §0 Audit of the shared and game pieces (read from source on 2026-12-04)

| Piece | Signature (actual) | Use |
|---|---|---|
| `ShaderMeshRenderer` | streams `a_position` (0), `a_normal` (1), `a_uv` (2); `draw(blend:cullBackFaces:depthTest:uniforms:) throws` | One per part through `LitPartDrawing`. |
| `Mesh` (VisualCoreScenes) | `positions`, `normals`, `uvs: [Vec2]`, `indices` (all `var`); no colour stream | Membranes carry (value + 1) ÷ 2 in uv.x, islands a crown flag in uv.x (D5, D6). |
| `Mesh.strip` (R03-G04-04) | rings of sides + 1 vertices at i · (sides + 1), uv = (k ÷ sides, arc fraction); with caps 2 · (sides + 1) more vertices at the end | Ring index of a vertex = index ÷ (sides + 1) for the body; caps take their end ring (clarification 1). |
| `LitLight`, `LitShading` (VisualCoreShaderSource) | `LitLight(keyLight:keyIntensity:ambientSky:ambientGround:specularPower:specularIntensity:) throws(LitShadingError)`; `LitShading.base`, `.specular`, `.luminance`, `.capLuminance(_:cap:)`, `.encode`, `zeroLengthSquared` | Base terms of the twin. |
| `vc/lighting.glsl` | `vc_litBase(normal, toViewer, keyLight, keyIntensity, sky, ground)`, `vc_litSpecular`, `vc_capLuminance(c, cap)` | Base terms on the GPU. |
| `SurfaceShading` + `vc/surface.glsl` | `rimEmission(normal:toViewer:power:intensity:) throws`; `vc_rimEmission(normal, toViewer, power, intensity)` | Membrane rim and storm rim. |
| `GlowSetting` (VisualCoreEffectsGraph, R03-G03-05) | `init(threshold:knee:intensity:radius:quality:softStartAbove:) throws(GlowSettingError)`; `softStart`; `graph(reduceFlashing:)`; `intensityCap` 1.5 | Glow of tiers 0 … 2. |
| `LitPartDrawing<Key>` (VisualCoreRendering, R03-G03-05) | `init(label:programs:)`; `update(_ parts: [LitPart<Key>])`; `sync(_:) throws`; `draw(context:order:uniforms:) throws`; `release()`; counters; `failAfterBuildsForTesting` | The lit drawing's part table. |
| `EffectScene` (VisualCoreEffects, iOS) | `init(content:graph:)`; `bypassEffects`; `reduceFlashing`; `lastError` | Wraps the lit drawing. |
| `FrameTimeGovernor` (VisualCoreDiagnostics) | `init(level:levelCount:budget:) throws`; `step(delta:) -> Int` | Picks the tier, unchanged. |
| `StableHash` (VisualCoreMath) | `sha256Hex(_ bytes: [UInt8]) -> String` | Under `LookEncoding.digest`. |
| `HueWheel` (VisualCoreParameters) + `GLSL/vc/hue.glsl` (VisualCoreRendering) | Swift twin in the dependency-free target, GLSL in the rendering bundle, parity test in VisualCoreRenderingTests | Pattern for `TravellingWave` + `vc/wave.glsl` (D2). |
| `PrismLookTable.encoded()` / `RippleClockworkLook` | private `number(_:)` = `String(format: "%.17g", …)`, lines + `StableHash.sha256Hex` | The private copies `LookEncoding` lifts (D1); they stay as they are. |
| `PrismShading.voiceGain(look:x:beat:)` | core · (1 + wave · sin(2π fract(x ÷ length − b ÷ P)) + rhythm · sin(2π b ÷ P)), b = beat mod P | The formula `TravellingWave.gain` lifts (D2). |
| `HarmonicArchipelagoField` (R03-G04-01) | `samples(_:bridge:settings:tick:) -> [GridPoint]` (sample k = rounded chord + rounded kernel lift on z); `bridgeHolds(_:bridge:settings:)`; `clearanceHolds(_:first:second:settings:)`; `judge` | The truth the look portrays. |
| `HarmonicArchipelagoSceneCompiler` / `ArchipelagoSceneCache` (R03-G04-04) | `compile(_:settings:tick:tier:)`; `world(_:)` (x, z, −y) ÷ 16,384; `camera(_:)`; cache `snapshot(settings:tick:tier:)` | Meshes per tick; islands merge rock and crown. |
| `HarmonicArchipelagoGeometryDrawing` (R03-G04-04) | `init(snapshot:)`, `update(_:)`, `releaseGPU()`, `failureReason`, `color(_:)` | The unlit fallback. |
| `ShaderBundleTests` (VisualCoreRendering) | explicit list of the `GLSL/vc/` files | `vc/wave.glsl` is added to it. |

Verdict: lighting, governor, glow, lit part drawing, surface terms, the emissive pass and the flash limit exist. Two
pieces a third game would copy are missing in VisualCore: the canonical look encoding (D1) and the beat-driven
travelling-wave gain (D2). They are added; so the public API baseline, `check_documented_api.py` and the two-chunk
reference regression are required.

## Decisions

### D1 — `LookEncoding` (shared, VisualCoreMath)

- **Decision:** `public enum LookEncoding` with `number(_ value: Double) -> String` (`%.17g`, C locale; −0 written
  "-0"; non-finite values written "nan", "inf", "-inf" so a refused value can still be logged), `vector(_ v:
  SIMD3<Double>) -> String` (three numbers joined by one space), `line(_ fields: [String]) -> String` (fields joined
  by one space, then one LF), `digest(_ lines: [String]) -> String` (`StableHash.sha256Hex` of the UTF-8 of the
  concatenated lines, 64 lowercase hex).
- **Rationale:** Prism and Ripple each hold the same private `number(_:)` and digest; Harmonic Archipelago would be
  the third copy (owner ruling 2026-12-03). Equal text to Prism's for the same numbers, so a later adoption keeps
  Prism's digest (a test checks `number` against `String(format: "%.17g")` on a fixed set).
- **Alternatives:** a game copy (rejected); a `Codable` JSON encoding (key order and number text are not canonical).

### D2 — `TravellingWave` (shared, VisualCoreParameters + `GLSL/vc/wave.glsl`)

- **Decision:** `public enum TravellingWave` with `gain(core:wave:length:rhythm:position:beat:period:) -> Double` =
  core · (1 + wave · sin(2π fract(position ÷ length − b ÷ P)) + rhythm · sin(2π b ÷ P)), b = beat mod P made
  non-negative; non-finite position counts as 0; `period < 1` or `length ≤ 0` or non-finite returns `core` (documented
  total function, checked by callers' look validation). `maxStep(core:wave:length:rhythm:period:) -> Double` = |core| ·
  2π (|wave| + |rhythm|) ÷ P, the per-beat bound at a fixed position (implement-log I1). GLSL:
  `highp float vc_travellingGain(highp float core, highp float wave, highp float len, highp float rhythm, highp float
  x, highp float beat, highp float period)` in `vc/wave.glsl`. Parity within 1e-4 relative on a 64 × 64 grid of
  (x, beat).
- **Rationale:** the same formula as Prism's `voiceGain` (equal values to 1e-12 on its grid; Prism keeps its copy).
- **Alternatives:** a game copy (rejected); folding the wave into `SurfaceShading` (unrelated to surfaces).

### D3 — Part classes and programs

- **Decision:** four classes through an `HA_CLASS` define: 0 island, 1 membrane, 2 stone, 3 storm. One vertex stage
  passes world position, normal and uv. Membrane state, beat and look values are uniforms. Key
  `ArchipelagoLitKey(kind, index)`.
- **Rationale:** per-class parity; a state change is a uniform (FR-R03G0405-004).

### D4 — Shading of the classes (proposal; constants tuned at implement, recorded in plan §Implementation decisions)

Let base = `LitShading.base`, spec = `LitShading.specular`, rim(p, i) = `SurfaceShading.rimEmission`, role = the
R03-G04-04 role colour, v the interference value (−1 … 1), s the arc fraction (uv.y), g = `TravellingWave.gain(core:
membraneCore, wave: shimmerAmplitude, length: shimmerLength, rhythm: rhythmAmplitude, position: s, beat, period)`.

- island: capLuminance(role · base + specI · spec, `islandCap` 0.26) · (rockShade (0.60) + (1 − rockShade) · uv.x):
  the crown (uv.x = 1) reaches the cap, the rock (uv.x = 0) is 0.60 of it (implement-log I2, I6).
- membrane held: role · membraneAlbedo (0.12) · base + role · g · (1 − interference + interference · (v + 1) ÷ 2)
  + role · rim(rimPower, rimIntensity); no cap (the glow takes it).
- membrane ghost: ghost (0.32, 0.36, 0.40) · base · (0.6 + 0.4 · (v + 1) ÷ 2) + specI · spec; whole colour capped at
  0.25 (clarification 3).
- stone: role · stoneAlbedo (0.12) · base + specI · spec; capped at 0.25.
- storm: role · stormAlbedo (0.05) · base + (0.5, 0.6, 1.0) · rim(rimPower, stormRim); capped at `stormCap` 0.20.
- Encode: luminance-preserving fit of Prism (`fitted`: mix towards its own grey until the largest channel is 1), then
  `LitShading.encode`.
- `softStartAbove` = 0.26 (the island cap, the highest non-emissive cap), so the glow's soft start 0.275 at threshold
  0.55 and knee 0.5 is above every non-emissive part.

### D5 — Interference values (CPU)

- **Decision:** `ArchipelagoInterference.lifts(level:bridge:settings:tick:) -> [Int]`: for k in 0 … M, lift_k =
  samples[k].z − roundedQuotient(p.z · (M − k) + q.z · k, M) (exactly the field's chord rounding; 0 at both
  anchors). `scale(level:settings:) -> Int` = max |lift| over bridges and ticks 0 … 6, at least 4,096.
  `values` = lift ÷ scale clamped −1 … 1. `membrane(_ part:, values:, sides:) throws(ArchipelagoLookError)` copies the
  membrane mesh and writes uv.x = (value + 1) ÷ 2 per vertex by ring (body ring = index ÷ (sides + 1); the two cap
  rings after the body take rings 0 and M); a vertex count other than (M + 1 + 2) · (sides + 1) throws
  `.interference(bridge:)`. Cost O(vertices + M · bridges · 7).
- **Rationale:** exact integers; the twin reads the same uv; no new vertex stream.

### D6 — Island crown flag

- **Decision:** `ArchipelagoInterference.island(_ part:, anchor: Vec3)` copies the island mesh and writes uv.x = 1 for
  vertices with world y > anchor.y + 0.02 (the crown lies 0.04 above the rock's top pole, R03-G04-04 header), else 0.
- **Rationale:** rock and crown are merged in one mesh (R03-G04-04); the flag separates them with no mesh change.

### D7 — Membrane states

- **Decision:** `ArchipelagoMembraneStates(level:settings:)`: held[b] = `bridgeHolds(b)` ∧ ∀ pairs (b, c) or (c, b):
  `clearanceHolds`. Computed once per setting (O(bridges² · 7) at most). Passed as `u_held`.
- **Rationale:** the field's verdicts only; at every curriculum target all are held (judge solved).

### D8 — Beat and tick

- **Decision:** `beat = frameIndex mod beatPeriod` given by the caller (`setBeat(_:)`), 0 under Reduce Motion;
  `tick(beat:) = 7 · beat ÷ period` (integer division; period a multiple of 7); the drawing asks the cache for the
  snapshot at that tick and keeps the coloured copies of the seven ticks per setting (bounded by 7 × membranes).
- **Rationale:** deterministic, replayable; flash bound by arithmetic: at P = 420 the shimmer and rhythm give at most
  one luminance cycle per 7 s per region; the tick step is a geometry move, measured by the flash count test.

### D9 — Safety and stills

- **Decision:** the flash test draws 420 frames (one period) at 128 × 128 px for ha-081 at tier 0 and counts flashes
  per 8 × 8 region (pairs of opposing changes ≥ 0.1, darker below 0.8) over each 60-frame (1 s) window; the limit is
  3 per window. Stills: five curriculum levels at target setting, beat 0, tier 0, 512 × 512, under
  `docs/apps/harmonic-archipelago/stills-lit/<ios27|ios26>/ha-0X1.png` with SHA-256 in the test log; runtime
  difference ≤ 2/255 (clarification 4). Masks per part class from `ProjectedCoverage`.
- **Rationale:** WCAG 2.x counts flashes per second; 420 frames at 128 px stay a short test.

### D10 — Look table values

- **Decision:** the spec's input-schema table; light: key (0.35, −0.45, 0.82) normalised, intensity 0.9, sky
  (0.10, 0.11, 0.14), ground (0.03, 0.03, 0.04), specular 48 / 0.35; rim 2.5 / 0.25; membraneCore 1.6; interference
  1.0 (tuned at implement, implement-log I6); stormRim 0.5; shimmer length 0.25; beat period 420. Encoded line per
  tier with `LookEncoding`; header "ha-look 1". Digest pinned by the RECORD rule (two agreeing host runs), then checked on both simulators.
