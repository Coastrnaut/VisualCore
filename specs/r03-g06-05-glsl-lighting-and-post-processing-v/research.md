# Research: R03-G06-05 — Gradient Locksmith lighting and post-processing

## §0 Audit of the shared and game pieces (read from source on 2026-12-05)

| Piece | Signature (actual) | Use |
|---|---|---|
| `ShaderMeshRenderer` | streams `a_position` (0), `a_normal` (1), `a_uv` (2); `draw(blend:cullBackFaces:depthTest:uniforms:) throws` | One per part through `LitPartDrawing`; one for the backdrop quad. |
| `Mesh` (VisualCoreScenes) | `positions`, `normals`, `uvs: [Vec2]`, `indices`; no colour stream | Part codes in uv.x (D3). |
| `Mesh.tube` (shared) | one ring of sides + 1 vertices per path point, uv = (k ÷ sides, arc fraction); with caps two fans of sides + 1 vertices (centre then rim) after the rings | Belt arc fraction from uv.y; cap fans re-marked (D4). |
| `Mesh.flatPrism`, `Mesh.revolution`, `Mesh.sphere`, `MeshOutline.annularSector` | R03-G06-04 parts: wheel = S block prisms in sector order, then a handle sphere (free) or S tooth prisms (geared); pins = one peg revolution per pin in pin order; belt = two capped two-point tubes; hub = sphere | Codes by merge order and exact counts (D3). |
| `LockSceneSnapshot` (R03-G06-04) | `parts` (`kind`, `index`, `role`, `mesh`, `hues` per spoke), `pins: [LockPinRecord]` (`pin`, `seam`, `spoke`, `delta`, `holds`), `detailTier`, `boundsCentre`, `boundsRadius`, `digest` | Meshes, spoke hues, pin records. |
| `LockSceneDetail.table` | rows (arcSteps, tubeSides, revolutionSegments, sphereSegments) = (8, 12, 12, 8), (6, 10, 10, 6), (4, 8, 8, 5), (2, 6, 6, 4) | The counts of one block, tooth, peg and belt tube per row. |
| `GradientLocksmithSceneCompiler` constants | `pegProfile` (radius, height) (0, 0), (0.04, 0), (0.04, 0.26), (0.07, 0.28), (0.07, 0.34), (0, 0.36); `handleCentre` 0.28; hub radius 0.30 at y 0.30 | Head ring y ≥ 0.27 (clarification 2). |
| `GradientLocksmithLock` (R03-G06-01) | `shown(_:offsets:wheel:spoke:)`, `judge(_:offsets:) -> LockJudgement` (`pins: [LockPinState]` with `holds`, `inner`, `outer`; `isOpen` = `reason == nil`) | The truth the picture shows. |
| `GradientLocksmithLevel` | sectors 3 … 12, wheels 2 … 6, pins 1 … 60 (curriculum at most 10), δ 1 … 11 | Code scales (D3); δ 0 cannot occur. |
| `GradientLocksmithGeometryDrawing` (R03-G06-04) | `init(snapshot:)`, `update(_:)`, `releaseGPU()`, `failureReason` | The Lambert fallback. |
| `LitLight`, `LitShading` (VisualCoreShaderSource) | `LitLight(keyLight:keyIntensity:ambientSky:ambientGround:specularPower:specularIntensity:) throws(LitShadingError)`; `base`, `specular`, `luminance`, `capLuminance(_:cap:)`, `fitted`, `encode` | Base terms on the CPU. |
| `vc/lighting.glsl` | `vc_litBase`, `vc_litSpecular`, `vc_capLuminance(c, cap)` | Base terms on the GPU. |
| `SurfaceShading` + `vc/surface.glsl` | `rimEmission(normal:toViewer:power:intensity:) throws`; `thinFilm(cosTheta:thicknessNm:filmIndex:) throws(SurfaceShadingError)` (index 1.2 … 2.0); `vc_rimEmission`, `vc_thinFilm` | Glass rim and sheen. |
| `HueWheel` + `vc/hue.glsl` | `HueWheel.z12`; `linear(step:)`; `uniforms: SIMD4<Float>`; `vc_hueWheel(step, steps, l, c, startRad)` | Block tints, peg rings, dim pegs. |
| `TravellingWave` + `vc/wave.glsl` | `gain(core:wave:length:rhythm:position:beat:period:)`, `maxStep`, `reducedBeat`; `vc_travellingGain` | Belt pulse. |
| `RadialGradient` + `vc/radial.glsl` (R03-G05-05) | `init(inner:outer:radius:falloff:) throws(RadialGradientError)`, `color(at:)`, `uniforms`; `vc_radialGradient` | Backdrop. |
| `LookEncoding` (VisualCoreMath) | `number`, `vector`, `line`, `digest` | Look digest. |
| `GlowSetting` (VisualCoreEffectsGraph) | `init(threshold:knee:intensity:radius:quality:softStartAbove:) throws(GlowSettingError)`; `softStart`; `graph(reduceFlashing:)`; `intensityCap` 1.5; `encodingFields(_:)`, `noneField`; `GlowSettingError.prefixed(_:)` | Glow of tiers 0 … 2. |
| `FrameTimeGovernor` (VisualCoreDiagnostics) | `init(level:levelCount:budget:) throws`; `step(delta:) -> Int` | Picks the tier, unchanged. |
| `LitPartDrawing<Key>`, `LitProgramSource`, `LitPart`, `LitProgramUniforms`, `LitDrawingLifecycle` (VisualCoreRendering) | keyed parts and programs; shared vertex shader with `v_normal`, `v_toViewer`, `v_uv`, `v_world`; `setLight`, `setCamera`, `frame`; lifecycle with fallback, memory warnings and test seams | The lit parts, lifecycle and fallback. |
| `EffectScene` (VisualCoreEffects) | `glowWrapped(content:glow:reduceFlashing:)`, `applyGlow`, `releaseTargets()`, `lastError` | Wraps the lit drawing. |
| Test kits (VisualCoreTestSupport, VisualCoreScenes) | `FlashCounter`, `LightPlane`, `ParityGrid`, `HueReading`, `ParityRun`, `StillProbe`, `ProjectedCoverage.glowBand` | Parity, stills, safety. |
| Color Alchemy Spires (R03-G05-05) | `SpireDiscCodes.code(uvx:)` = round(uv.x · 8) clamped 0 … 7 (non-finite → 0); writes `Double(code) / 8`; `SpireBeamShading.coded(_:cells:sides:)` sets the cap fans to (0, 0) and (0, 1); GLSL `clamp(int(v_uv.x * 8.0 + 0.5), 0, 7)` | The private copy that becomes shared (D1). |
| `ShaderBundleTests` (VisualCoreRendering) | explicit list of the `GLSL/vc/` files | `vc/code.glsl` is added. |

Verdict: lighting, surface terms, hue wheel, travelling wave, radial backdrop, encoding, governor, glow, lit drawing
lifecycle and the test kits exist. One piece is missing in VisualCore: the per-vertex part code (D1), which Color
Alchemy Spires holds privately and this game would copy. It is added; so the public API baseline,
`check_documented_api.py` and the two-chunk reference regression are required.

## Decisions

### D1 — `VertexCode` (shared, VisualCoreScenes + `GLSL/vc/code.glsl`)

- **Decision:** `public enum VertexCode` in VisualCoreScenes:
  - `coded(_ mesh: Mesh, runs: [VertexCodeRun], scale: Int) throws(VertexCodeError) -> Mesh` — a copy whose uv.x is
    `code ÷ scale` for consecutive runs of vertices (`VertexCodeRun(count:code:)`), keeping positions, normals,
    indices and uv.y; the run counts must add up to the vertex count, every count ≥ 1, every code 0 … scale − 1,
    scale 2 … 256 (a power of two keeps code ÷ scale exact in float), uv count equal to the vertex count; else
    `VertexCodeError.runs(reason:)` with "scale", "count", "code", "total" or "uvs".
  - `value(code:scale:) -> Double` = code ÷ scale (the written uv.x).
  - `code(uvx:scale:) -> Int` = round(uvx · scale) clamped 0 … scale − 1; non-finite → 0.
  - `cappedTube(_ mesh: Mesh, start: Int, points: Int, sides: Int) throws(VertexCodeError) -> Mesh` — the arc fix of
    one capped `Mesh.tube` whose vertices start at `start`: the first cap fan's uv.y becomes 0, the second's 1 (rings
    and uv.x untouched); refused when the tube's (points + 2)(sides + 1) vertices do not fit ("tube").
  - GLSL twin `int vc_vertexCode(highp float uvx, int scale)` = `clamp(int(floor(uvx * float(scale) + 0.5)), 0,
    scale - 1)` in `GLSL/vc/code.glsl` (guard `VC_CODE_GLSL`, no includes); coded copies only ever hold finite
    uv.x, so the CPU's non-finite rule has no GPU counterpart to test.
- **Adoption:** Color Alchemy Spires' `SpireDiscCodes.code(uvx:)` forwards to `VertexCode.code(uvx:scale: 8)`, its
  writes use `VertexCode.value(code:scale:)`, and `SpireBeamShading.coded` applies `VertexCode.cappedTube` for its
  cap fans; its spire program's decode becomes `vc_vertexCode(v_uv.x, 8)` only if its lit stills keep their
  SHA-256 on both runtimes (identical arithmetic: for x ≥ −0.5, `int(x + 0.5)` = `int(floor(x + 0.5))`), else the
  inline expression stays and the reason is recorded in the implementation log.
- **Rationale:** two games shading parts of one merged mesh differently need the same encode, decode and tube fix;
  the owner ruling of 2026-12-03 puts the second copy into VisualCore. VisualCoreScenes owns `Mesh`.
- **Alternatives:** a Gradient Locksmith copy (rejected, duplicate); a colour or code vertex stream (a change to
  `Mesh` and `ShaderMeshRenderer`, rejected by the no-fork boundary).

### D2 — Part classes, programs and the twin (proposal; constants tuned by the probe and recorded in plan
§Implementation decisions)

Programs through a `GL_PROGRAM` define: 0 wheel (glass blocks code 1 … 12, metal code 0), 1 pins, 2 belt, 3 hub; the
backdrop quad is one more keyed part with its own program (as Color Alchemy Spires, research I4 there). Twin classes
(`LockPartClass`): glass, silver, gold, stem, ring, dim, belt, hubOpen, hubClosed, plus the backdrop. Let base =
`LitShading.base`, spec = `LitShading.specular`, rim = `SurfaceShading.rimEmission`, film = `SurfaceShading.thinFilm`,
hue(s) = `HueWheel.z12.linear(step: s)`, cosθ = max(n · v, 0).

- glass (wheel code p + 1): tint = mix(glassWhite, hue(hues[p]), glassTint); tint · glassAlbedo · base + specI · spec
  + tint · rim(glassRimPower, glassRimIntensity) + filmStrength · film(cosθ, filmThickness, filmIndex) ·
  (1 − cosθ)^sheenEdgePower (p = 8, the edge weight of Color Alchemy Spires' research I7); whole colour capped at
  `glassCap` 0.25.
- silver (code 0 on a free wheel: the handle; the closed hub and peg stems use the same colour): silverColor ·
  metalAlbedo · base + specI · spec; capped at `metalCap`. gold (code 0 on a geared wheel: the teeth): goldColor,
  same terms.
- stem (pins, held or not, y < 0.27): as silver for a held pin.
- ring (pins, held, y ≥ 0.27): h = hue(outer); h · pegAlbedo · base + specI · spec + h · pegCore; no cap.
- dim (pins, not held, whole peg): d = hue((inner + δ) mod 12); d · (pegAlbedo · base + dimLevel) + specI · spec;
  whole colour capped at 0.25.
- belt: amber (1.0, 0.70, 0.35); amber · (beltAlbedo · base + gain), gain = `TravellingWave.gain(core: beltCore,
  wave: pulseAmplitude, length: pulseLength, rhythm: rhythmAmplitude, position: s, beat, period)`, s = uv.y per
  fragment; whole colour capped at 0.25.
- hubOpen: warm (1.0, 0.92, 0.75); warm · (metalAlbedo · base + hubCore) + specI · spec; no cap. hubClosed: silver.
- backdrop: `RadialGradient.color(at: q)`.
- Encode: `LitShading.fitted` then `LitShading.encode`. `softStartAbove` = 0.25 (the highest non-emissive cap), so
  the glow's soft start 0.275 at threshold 0.55 and knee 0.5 lies above every non-emissive class.
- Order of SC-002 (hub open > held peg > glass > metal > backdrop) is a tuning target: proposal metalCap 0.18, glass
  reaching its 0.25 cap at the rim, pegCore 1.6, hubCore 2.0.

### D3 — Part codes by merge order and exact counts

- **Decision:** `LockPartCodes` derives the runs from the R03-G06-04 layout and the snapshot's detail row, never from
  positions:
  - wheel w: one block's vertex count b = `Mesh.flatPrism` of the wheel's `MeshOutline.annularSector` at the row's
    arc steps (built once per wheel and row; the compiler's own outline call); runs (b, (j + r_w) mod S + 1) for
    j = 0 … S − 1, then (rest, 0) for the handle or teeth; rest ≥ 1 (the fixed wheel 0 has neither handle nor teeth,
    so its rest is 0 and no run is added); scale 16 (codes 0 … 12).
  - pins: one peg's vertex count g = `Mesh.revolution(profile: pegProfile, segments: row)`; runs (g, i + 1) for
    i = 0 … P − 1; scale 64 (codes 0 … 60, the level format's 60 pins; the curriculum has at most 10).
  - belt: `VertexCode.cappedTube` for each of its two tubes (2 points each, the row's tube sides; uv.x untouched,
    the belt program does not read it); hub: no copy.
  - A total that differs from the mesh's vertex count, a shorter uv array or any `VertexCodeError` throws
    `LockLookError.codes(part:)`; the drawing then draws that part lit untinted (every vertex code 0) and records
    `codeReason`.
- **Rationale:** the merge order is exact; positions would need angle tolerances near the sector boundaries
  (clarification 1). Building one reference block or peg is O(arc steps) or O(segments).
- **Alternatives:** codes from the vertex angle (rejected: boundary tolerances); one part per block (up to 72 more
  draw calls); the scale 16 for pins (rejected: the format allows 60 pins).

### D4 — Pin, hub and wheel uniforms

- **Decision:** `LockPinUniforms(level:offsets:)` from `GradientLocksmithLock.judge` only: per pin `held`, `glow` =
  `outer`, `dim` = (`inner` + δ) mod 12, packed for the shader as one float per pin `held ? glow + 1 : −(dim + 1)`
  (`float u_pins[60]`, unused entries 0); `open` = `isOpen`; per wheel part its 12 spoke hues (`part.hues`, padded
  with 0 beyond S) as `float u_hues[12]`, and `u_metal` (0 silver, 1 gold). Computed once per offsets change
  (O(pins + W · S)); a state change alone updates uniforms only.
- **Rationale:** the core's verdicts only; 60 floats plus 12 stay well inside the 224 fragment uniform vectors of
  GLSL ES 3.0. At every curriculum target all pins hold and the lock is open.

### D5 — Look validation order

- **Decision:** tier (0 … 3) → `.tier`; then fields in declaration order, each non-finite or out of range, first
  refusal thrown as `.range(field:value:)`; the shared `LitLight`, `GlowSetting` and `RadialGradient` refusals mapped
  to "light.<field>", "glow.<field>", "backdrop.<field>"; pulse + rhythm amplitude ≤ 0.8 ("amplitudeSum", implied by
  the ranges, kept as a guard); beat period 60 … 720; backdrop channels ≤ 0.05. Reason code `r3-g06.look`.

### D6 — Beat

- **Decision:** `beat = frameIndex mod beatPeriod` from the caller (`setBeat(_:)`), 0 under Reduce Motion; the belt
  pulse is the only animation; geometry never moves with the beat.
- **Bound by arithmetic:** `TravellingWave.maxStep` at core beltCore ≤ 1, amplitudes 0.30 + 0.10, P = 480 is at most
  2π · 0.40 ÷ 480 ≈ 0.0052 per frame, and the belt is capped at 0.25 linear, below the soft start, so a belt cannot
  make a flash on its own (a flash needs a 0.1 swing in both directions within a window); measured by the flash test.

### D7 — Safety and stills

- **Decision:** the flash test draws 480 frames (one period) at 128 × 128 px for the curriculum still with the most
  belts at tier 0 and counts with `FlashCounter.mostInWindow` per 8 × 8 region over 60-frame windows; limit 3.
  Stills: gl-001, gl-021, gl-041, gl-061, gl-081 at target offsets, beat 0, tier 0, 256 × 256, under
  `docs/apps/gradient-locksmith/stills-lit/<ios27|ios26>/gl-0X1.png` with SHA-256 in the test log (`StillProbe`);
  runtime difference ≤ 2/255. Masks per class from `ProjectedCoverage` of sub-meshes split by vertex code (triangles
  whose three vertices share one code), the peg rings by y ≥ 0.27; glow band by `ProjectedCoverage.glowBand`. The dim
  check uses the first of the five levels whose start offsets leave a pin unheld (drawn, not stored).

### D8 — Look table values

- **Decision:** the spec's input-schema table; light as Color Alchemy Spires' (key (0.35, −0.45, 0.82) normalised,
  intensity 0.9, sky (0.10, 0.11, 0.14), ground (0.03, 0.03, 0.04), specular 48 / 0.35); glass rim 2.5 / 0.35;
  glassTint 0.7; film 420 nm, index 1.45; pegCore 1.6; hubCore 2.0; beltCore 0.15; pulse length 0.25; beat period
  480; backdrop inner (0.020, 0.025, 0.050), outer (0.003, 0.004, 0.010), radius 1, falloff 1.5. Encoded with
  `LookEncoding`: header "gl-look 1", a constants line with the `LockShading` constants, one line per tier. Digest
  pinned by the RECORD rule (two agreeing host runs), then checked on both simulators.
- **Rationale:** values in the shared ranges; tuned by the probe and recorded in plan §Implementation decisions.

### D9 — Backdrop centre

- **Decision:** the backdrop is centred on the projection of the snapshot's `boundsCentre` (the whole lock), with q
  the pixel's distance from it divided by the frame's half-diagonal (Color Alchemy Spires' research I6).
