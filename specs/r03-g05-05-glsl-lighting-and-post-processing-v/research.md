# Research: R03-G05-05 — Color Alchemy Spires lighting and post-processing

## §0 Audit of the shared and game pieces (read from source on 2026-12-05)

| Piece | Signature (actual) | Use |
|---|---|---|
| `ShaderMeshRenderer` | streams `a_position` (0), `a_normal` (1), `a_uv` (2); `draw(blend:cullBackFaces:depthTest:uniforms:) throws` | One per part through `LitPartDrawing`; one for the backdrop quad. |
| `Mesh` (VisualCoreScenes) | `positions`, `normals`, `uvs: [Vec2]`, `indices`; no colour stream | Disc codes and beam part flags in uv.x (D4, D5). |
| `Mesh.tube` (shared) | one ring of sides + 1 vertices per path point, uv = (k ÷ sides, arc fraction); with caps two fans of sides + 1 vertices (centre then rim) with uv around (0.5, 0.5) | Beam segment from uv.y; cap fans re-marked (D5). |
| `Mesh.sphere`, `Mesh.extrusion` + `laidFlat` | R03-G05-04 parts: plinth = base, discs bottom first; fixed = base, discs, tip; beam = merged tube, emitter, receiver; tray = pads and discs in slot order | Codes by position (D4), beam flags by merge order (D5). |
| `LitLight`, `LitShading` (VisualCoreShaderSource) | `LitLight(keyLight:keyIntensity:ambientSky:ambientGround:specularPower:specularIntensity:) throws(LitShadingError)`; `base`, `specular`, `luminance`, `capLuminance(_:cap:)`, `encode` | Base terms on the CPU. |
| `vc/lighting.glsl` | `vc_litBase`, `vc_litSpecular`, `vc_capLuminance(c, cap)` | Base terms on the GPU. |
| `SurfaceShading` + `vc/surface.glsl` | `rimEmission(normal:toViewer:power:intensity:) throws`; `thinFilm(cosTheta:thicknessNm:filmIndex:) throws(SurfaceShadingError) -> SIMD3<Double>`; `vc_rimEmission`, `vc_thinFilm` | Glass rim and sheen. |
| `HueWheel` (VisualCoreParameters) + `vc/hue.glsl` | `HueWheel.z12`; `linear(step:) -> SIMD3<Double>`; `uniforms: SIMD4<Float>` (steps, l, c, startRad); `vc_hueWheel(step, steps, l, c, startRad)` | Disc tints and segment hues. |
| `TravellingWave` + `vc/wave.glsl` (R03-G04-05) | `gain(core:wave:length:rhythm:position:beat:period:)`, `maxStep`, `reducedBeat`; `vc_travellingGain` | Pulse of held beams. |
| `LookEncoding` (VisualCoreMath, R03-G04-05) | `number`, `vector`, `line`, `digest` | Look digest. |
| `GlowSetting` (VisualCoreEffectsGraph) | `init(threshold:knee:intensity:radius:quality:softStartAbove:) throws(GlowSettingError)`; `softStart`; `graph(reduceFlashing:)`; `intensityCap` 1.5 | Glow of tiers 0 … 2. |
| `LitPartDrawing<Key>` (VisualCoreRendering) | `init(label:programs:)`; `update(_:)`; `sync(_:) throws`; `draw(context:order:uniforms:) throws`; `release()`; counters; `failAfterBuildsForTesting` | The lit parts. |
| `EffectScene` (VisualCoreEffects, iOS) | `init(content:graph:)`; `bypassEffects`; `reduceFlashing`; `lastError` | Wraps the lit drawing. |
| `FrameTimeGovernor` (VisualCoreDiagnostics) | `init(level:levelCount:budget:) throws`; `step(delta:) -> Int` | Picks the tier, unchanged. |
| `ImageStatistics` (VisualCoreTestSupport) | `meanLuminance`, `distinctColors` | No flash counter there yet (D2). |
| Four lit still tests | identical private `flashCount` bodies (same MD5 of the body text), `worstWindow` (Harmonic Archipelago), `appendRegionMeans`, `luminance(_:_:)`; constants swing 0.1, darker 0.8, window 60 | The copies `FlashCounter` lifts (D2). |
| `ColorAlchemySpiresField` (R03-G05-01) | `trace(_:stacks:beam:) -> [HueStep]`; `beamHolds(_:beam:stacks:)`; `judge`; `trayLeft` | The truth the picture shows. |
| `ColorAlchemySpiresSceneCompiler` / `SpireSceneCache` (R03-G05-04) | snapshots with parts (kind, index, role, mesh, hues), `camera`, bounds | Meshes; hues of a beam part equal `[source] + trace`. |
| `ColorAlchemySpiresGeometryDrawing` (R03-G05-04) | `init(snapshot:)`, `update(_:)`, `releaseGPU()`, `failureReason`, `color(_:)` | The Lambert fallback. |
| `ShaderBundleTests` (VisualCoreRendering) | explicit list of the `GLSL/vc/` files | `vc/radial.glsl` is added. |

Verdict: lighting, surface terms, hue wheel, travelling wave, encoding, governor, glow and lit part drawing exist. Two
pieces are missing in VisualCore: a radial gradient backdrop (D1) and the flash counter (D2). They are added; so the
public API baseline, `check_documented_api.py` and the two-chunk reference regression are required.

## Decisions

### D1 — `RadialGradient` (shared, VisualCoreParameters + `GLSL/vc/radial.glsl`)

- **Decision:** `public struct RadialGradient: Sendable, Equatable` with `inner`, `outer` (`SIMD3<Double>`, every
  channel finite and 0 … 1), `radius` (finite, > 0) and `falloff` (finite, > 0); `init(inner:outer:radius:falloff:)
  throws(RadialGradientError)` with `RadialGradientError.range(field:value:)` naming the first refused field
  ("inner.r" … "outer.b", "radius", "falloff"); `color(at q: Double) -> SIMD3<Double>` = mix(inner, outer,
  clamp(q ÷ radius, 0, 1)^falloff), non-finite q counted as 0; `uniforms: (inner: SIMD3<Float>, outer: SIMD3<Float>,
  shape: SIMD2<Float>)`. GLSL `highp vec3 vc_radialGradient(highp float q, highp vec3 inner, highp vec3 outer,
  highp float radius, highp float falloff)` in `vc/radial.glsl` (guard `VC_RADIAL_GLSL`, no includes). Parity within
  2/255 per channel on a 64 × 64 grid of (q, falloff) on both runtimes.
- **Rationale:** the hero art asks for luminous radial gradients; a backdrop gradient is generic and the next game
  would copy it (owner ruling 2026-12-03). Checked construction keeps refusals out of the shader.
- **Alternatives:** a game copy (rejected); the shared analytic sky `vc_sky` (a horizon model, not a radial glow).

### D2 — `FlashCounter` (shared, VisualCoreTestSupport)

- **Decision:** `public enum FlashCounter` with `flashes(_ series: some Collection<Double>, swing: Double = 0.1,
  darker: Double = 0.8) -> Int` (the four copies' body: swings of at least `swing` between local extremes, each
  direction change ending a swing; a swing counts when its darker end is below `darker`; two counted swings are one
  flash, the result `counted / 2`), `mostInWindow(_ series: [Double], window: Int = 60, swing:darker:) -> Int` (the
  most flashes in any `window` consecutive values; the whole series when it is not longer than the window),
  `regionMeans(rgba: [UInt8], width: Int, height: Int, region: Int) -> [Double]` (each region × region block's mean
  linear luminance, row-major, whole blocks only) and `linearLuminance(rgba: [UInt8], offset: Int) -> Double` (Rec.
  709 of the sRGB-decoded channels). Adoption: each game's `flashCount`, `worstWindow`, `appendRegionMeans` and
  `luminance` becomes a one-line forward; their flash tests on iOS 27.2 prove the counts unchanged.
- **Rationale:** four identical copies already exist; a fifth would follow (owner ruling 2026-12-03).
  VisualCoreTestSupport is the test-only target every game test target already depends on.
- **Alternatives:** keep the copies (rejected); put it in VisualCoreDiagnostics (a product target; the counter is test
  evidence only).

### D3 — Part classes, programs and the twin (proposal; constants tuned by the probe T-002 and recorded in plan
§Implementation decisions)

Programs through a `CAS_PROGRAM` define: 0 spire (plinth, fixed and tray parts; class from the vertex code), 1 rock,
2 beam (class from the part flag). Twin classes (`SpirePartClass`): stone, glass, tip, rock, beam, emitter, receiver,
plus the backdrop. Let base = `LitShading.base`, spec = `LitShading.specular`, rim = `SurfaceShading.rimEmission`,
film = `SurfaceShading.thinFilm`, hue(s) = `HueWheel.z12.linear(step: s)`, cosθ = max(n · v, 0).

- stone (code 0 on plinth, fixed and tray; pale): stoneColor (0.80, 0.86, 1.00) · stoneAlbedo · base + specI · spec;
  capped at `stoneCap`.
- glass (code k + 1): tint = mix(glassWhite, hue(turn of kind k), glassTint); tint · glassAlbedo · base + specI · spec +
  tint · rim(glassRimPower, glassRimIntensity) + filmStrength · film(cosθ, filmThickness, filmIndex) · (1 − cosθ)^8 (the
  edge power of research I7); whole colour capped at 0.25 (clarification 3).
- tip (code 7, fixed spire tip; gold): (1.00, 0.85, 0.45) · tipAlbedo · base + specI · spec; capped at 0.25.
- rock: (0.45, 0.40, 0.38) · rockAlbedo · base + specI · spec; capped at `rockCap`.
- beam tube, held: h = hue(segment hue); h · beamAlbedo · base + h · gain, gain = `TravellingWave.gain(core: beamCore,
  wave: pulseAmplitude, length: pulseLength, rhythm: rhythmAmplitude, position: s, beat, period)`; no cap.
- beam tube, dim: h · (beamAlbedo · base + dimLevel) + specI · spec; whole colour capped at 0.25.
- emitter: as the tube with the source hue; receiver: as the tube with the target hue (held: with the gain at s = 1).
- backdrop: `RadialGradient.color(at: q)`.
- Encode: the luminance-preserving fit (mix towards its own grey until the largest channel is 1), then
  `LitShading.encode`. `softStartAbove` = 0.25 (the highest non-emissive cap), so the glow's soft start 0.275 at
  threshold 0.55 and knee 0.5 lies above every non-emissive part.
- Order of SC-002 (held beam > glass > stone > rock > backdrop) is a tuning target: proposal stoneCap 0.18, rockCap
  0.08, glass reaching its 0.25 cap at the rim, held beam core ≥ 0.6.

### D4 — Disc codes (CPU)

- **Decision:** `SpireDiscCodes.coded(_ part: SpireScenePart, level:, stacks:) throws(SpireLookError) -> Mesh` copies
  a plinth, fixed or tray mesh and writes uv.x = code ÷ 8 per vertex (clarification 1): plinth and fixed — y within
  0.08 + 1e-9 of 0.20 + 0.20 i for i < stack count → kind of disc i + 1; y ≤ 0.10 + 1e-9 → 0 (base); fixed and y
  above the top disc's top + 0.01 → 7 (tip); tray — y ≥ 0.06 − 1e-9 → kind of the nearest slot centre x_k + 1, else
  0 (pad). Any other vertex throws `.codes(part:)`. Rocks are not copied. Cost O(vertices).
- **Rationale:** merged parts need a per-vertex kind; position follows from the R03-G05-04 layout (research D1, D2,
  D4 there) and needs no change to the compiler.

### D5 — Beam flags and segments

- **Decision:** `SpireBeamShading.coded(_ part:, cells n:, sides:) throws(SpireLookError) -> Mesh`
  copies a beam mesh: the first (n + 2)(sides + 1) vertices keep uv.y, set uv.x 0; the next 2(sides + 1) (cap fans)
  get (0, 0) for the first fan and (0, 1) for the second; then the emitter's sphere vertices (0.5, 0) and the
  receiver's (1, 1); the vertices after the tube's (n + 4)(sides + 1) are split into two equal halves (both spheres
  share their segment count; analysis A1), and a remainder that is odd or zero throws `.codes(part:)`.
  `segment(arc s: Double, cells n: Int) -> Int` = 0 when s · (n + 0.5) < 0.75 − 1e-4, else min(n, ⌊s · (n + 0.5) −
  0.75 + 1e-4⌋ + 1) — the same expression in GLSL.
- **Rationale:** crisp turns at cell centres, no new stream (clarification 2). Interpolation across a ring at a cell
  centre is harmless: the segment comes from the fragment's interpolated uv.y.

### D6 — Beam uniforms and states

- **Decision:** `SpireBeamUniforms(level:stacks:)`: per beam `hues` (7 entries: source, then trace, padded by the
  last), `target`, `cells`, `held` = `beamHolds`. Computed once per stacks change (O(beams · 6)).
- **Rationale:** the field's verdicts only; at every curriculum target all beams hold (judge solved).

### D7 — Look validation order

- **Decision:** tier (0 … 3) → `.tier`; then fields in declaration order, each through its range, first refusal
  thrown as `.range(field:value:)`; the shared `LitLight`, `GlowSetting` and `RadialGradient` refusals are mapped to
  "light.<field>", "glow.<field>", "backdrop.<field>"; pulse + rhythm amplitude ≤ 0.8 → else `.range(field:
  "amplitudeSum", …)`. Reason code `r3-g05.look`.

### D8 — Beat

- **Decision:** `beat = frameIndex mod beatPeriod` given by the caller (`setBeat(_:)`), 0 under Reduce Motion; the
  pulse is the only animation; geometry never moves with the beat.
- **Rationale:** deterministic and replayable; flash bound by arithmetic: `TravellingWave.maxStep` at core 1.6,
  amplitudes 0.20 + 0.10 and P = 480 is 1.6 · 2π · 0.30 ÷ 480 ≈ 0.0063 per frame, so a 0.1 swing takes at least
  16 frames and a region cannot swing more than once per pulse wavelength passing it; measured by the flash test.

### D9 — Safety and stills

- **Decision:** the flash test draws 480 frames (one period) at 128 × 128 px for cas-081 at tier 0 and counts with
  `FlashCounter.mostInWindow` per 8 × 8 region over 60-frame windows; limit 3. Stills: five curriculum levels at
  target stacks, beat 0, tier 0, 512 × 512, under `docs/apps/color-alchemy-spires/stills-lit/<ios27|ios26>/cas-0X1.png`
  with SHA-256 in the test log; runtime difference ≤ 2/255 (clarification 4). Masks per part class from
  `ProjectedCoverage` of sub-meshes split by vertex code (the triangles whose three vertices share one code, so stone
  and glass of one plinth part are measured apart; analysis A2); segment masks by projecting each segment's tube
  vertices.

### D10 — Look table values

- **Decision:** the spec's input-schema table; light as Harmonic Archipelago's (same convention): key (0.35, −0.45,
  0.82) normalised, intensity 0.9, sky (0.10, 0.11, 0.14), ground (0.03, 0.03, 0.04), specular 48 / 0.35; glass rim 2.5
  / 0.35; glassTint 0.7; film 420 nm, index 1.45; beamCore 1.6; pulse length 0.25; beat period 480; backdrop inner
  (0.030, 0.020, 0.045), outer (0.004, 0.003, 0.008), radius 1, falloff 1.5. Encoded with `LookEncoding`; header
  "cas-look 1", a constants line with the `SpireShading` constants, one line per tier. Digest pinned by the RECORD rule
  (two agreeing host runs), then checked on both simulators.
- **Rationale:** values in the shared ranges; tuned by the probe and recorded in plan §Implementation decisions.

## Implementation log (2026-12-05)

- **I1** (input schema, data model): `SurfaceShading.thinFilm` accepts film indices 1.2 … 2.0 only, so the look's
  `filmIndex` range is the shared one (was proposed as 1.0 … 2.5); the refusal case of T-022 uses 2.1.
- **I2** (adoption, contract): Harmonic Archipelago's input tests decoded pixels with its lit still tests' private
  `decodeTable`, so `FlashCounter.decodeTable` (the same 256-entry sRGB decode) is public and that test uses it;
  Harmonic Helix and Ripple Clockwork input tests keep calling their lit tests' `luminance`, which now forwards.
- **I3** (disc codes, D4): the code rule is stricter than D4 and codes every valid mesh the same: base vertices lie in
  y 0 … 0.10, tip vertices 0.01 … 0.32 above the top disc's top, tray pads in y 0 … 0.04 and tray discs only up to the
  top of slot k's last disc; a vertex in no band (such as a pad vertex in 0.04 … 0.06), a kind outside 0 … 5 or a uv
  count that differs from the vertex count throws `.codes` instead of taking code 0. Heights are read from the scene
  compiler's constants, not repeated. `segment(arc:cells:)` gives 0 for fewer than one cell or a non-finite arc, on
  both sides.
- **I4** (stills, SC-002): the segment hue is read as the direction of the mean colour's chroma vector c − mean(c)
  (the plane normal to grey), compared by angle with the 12 wheel colours. The first draft compared rgb ÷ (r + g + b)
  by distance and misread 20 segments by one or two steps, because the luminance-preserving fit mixes a bright beam
  towards grey (which keeps the chroma direction exactly but moves the normalised rgb towards white) and paler wheel
  colours then lie nearer. With the angle all 55 measured segments read their hue, the closest by 0.23 rad of the
  0.52 rad between neighbours. The drawing keeps the backdrop quad as one more keyed part with its own program, so the
  build counts include it.
- **I5** (tiers, T-019): "at tier 3 the gain is constant over the period" contradicted the tier table, where tier 3
  keeps rhythm 0.08 (data model, spec "no glow, no pulse and no sheen"). The test checks what the spec says: at tier 3
  the gain has no travelling pulse (equal along the beam at every beat) and stays within core · (1 ± 0.08).
- **I6** (backdrop, amplitudes; T-044): the backdrop centre is the projected bounding-sphere centre of the whole
  composition (board and tray), not of the board alone, so the brightest point sits where the eye rests on the frame;
  FR-R03G0505-006 now says so. The rule pulse + rhythm ≤ 0.8 can never fail while the ranges are 0 … 0.5 and 0 … 0.3;
  it stays in the check order as a guard and the data model says it is implied.
- **I7** (glass tint, sheen; T-038): the first GPU check of the disc tints failed at tier 0: every kind's glass read
  turn 1 or 2 (orange), because the thin-film sheen weighted by (1 − cosθ) covered the whole disc and gave about 60 %
  of its light (mean linear luminance 0.22 at tier 0 against 0.09 at tier 3, where every kind read its own turn by at
  least 0.21 rad). A linear model of the measured means said only filmStrength ≤ 0.03 would make all 12 kinds read,
  which would remove the sheen. The spec asks for a sheen "at its edges" and "at grazing angles", so the weight is now
  (1 − cosθ)^p with `SpireShading.sheenEdgePower` p = 8 (one owner, in the constants line, GLSL and twin alike): p = 4
  still misread five kinds by one step; with p = 8 all 12 measured kinds read their turn at tier 0 (margin ≥ 0.13 rad)
  and at tier 3. The look digest is re-pinned (6bb8f349…), glass parity stays 0/255 and the stills are re-recorded on
  iOS 27.2 and 26.5 (identical, 0/255).
