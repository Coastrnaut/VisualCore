# Research: R03-G07-05 — Bessel Fountain lighting and post-processing

## §0 Audit of the shared and game pieces (read from source on 2026-12-06)

| Piece | Signature (actual) | Use |
|---|---|---|
| `ShaderMeshRenderer` | streams `a_position` (0), `a_normal` (1), `a_uv` (2); `draw(blend:cullBackFaces:depthTest:uniforms:) throws` | One per part through `LitPartDrawing`; one for the backdrop quad. |
| `Mesh` (VisualCoreScenes) | `positions`, `normals`, `uvs: [Vec2]`, `indices`; no colour stream | Part codes and the height ramp in uv.x (D1, D3). |
| `Mesh.band`, `Mesh.revolution`, `Mesh.sphere`, `Mesh.bevelledBox`, `Mesh.merged` | R03-G07-04 parts: crowns = one band per crown in level order; lids = one band per `lidSlabs` slab in order; emitter = stand, m mode-bead spheres, \|ℓ\| level beads (spheres for ℓ > 0, discs for ℓ < 0); pump = P bevelled boxes in tile order | Codes by merge order and exact counts (D3). |
| `FountainSceneSnapshot` (R03-G07-04) | `parts` (`kind`, `index`, `role`, `mesh`), `heights`, `crowns` (`crown`, `ring`, `low`, `high`, `height`, `passed`), `lids` (`lid`, `first`, `last`, `ceiling`, `touched`), `pump`, `pumpUsed`, `setting`, `detailTier`, `boundsCentre`, `boundsRadius`, `digest` | Meshes and records. |
| `BesselFountainSceneCompiler` (internal) | `lidSlabs(_:)`, `standMesh`, `emitterMesh`, `crownsMesh`, `lidsMesh`, `pumpMesh`, `detailRows` (64, 6, 3), (48, 5, 2), (32, 4, 2), (24, 3, 1); `beadRadius` 0.06; basin outer radius r_R + 0.25 | Exact run lengths are rebuilt from the same shared calls (D3); `lidSlabs` is internal to the scene target, which the new files share. |
| `BesselFountainBasin` (R03-G07-01) | `heights(_:setting:)`, `judge(_:setting:) -> FountainJudgement` (`crowns[c].passed`, `lidContacts`, `pumpUsed`, `rises`) | The truth the picture shows. |
| `DrumModes.scale` (VisualCoreMath) | 1,024; every row starts at 1,024 | \|h\| ≤ 1,024 · Σ \|level\| ≤ 1,024 · P (D10). |
| `BesselFountainGeometryDrawing` (R03-G07-04) | `init(snapshot:)`, `update(_:)`, `releaseGPU()`, `failureReason`, `gpuParts` | The flat fallback. |
| `LitLight`, `LitShading` (VisualCoreShaderSource) | `LitLight(keyLight:keyIntensity:ambientSky:ambientGround:specularPower:specularIntensity:) throws(LitShadingError)`; `base`, `specular`, `luminance`, `capLuminance(_:cap:)`, `fitted`, `encode` | Base terms on the CPU. |
| `GlassShading` + `vc/glass.glsl` (R03-G06-05 round 3) | `facing`, `rim`, `film`, `tint(white:colour:share:)`, `colour(tint:albedo:lit:specular:…)` | Frosted lids. |
| `SurfaceShading` + `vc/surface.glsl` | `rimEmission(normal:toViewer:power:intensity:)`; `vc_rimEmission` | Water rim. |
| `VertexCode` + `vc/code.glsl` (R03-G06-05) | `coded(_:runs:scale:) throws(VertexCodeError)`, `VertexCodeRun(count:code:)`, `value(code:scale:)`, `code(uvx:scale:)`, `uncoded(_:)`; `vc_vertexCode(uvx, scale)` | Crown, slab, bead and tile codes. |
| `TravellingWave` + `vc/wave.glsl` | `gain(core:wave:length:rhythm:position:beat:period:)`, `maxStep`, `reducedBeat`; `vc_travellingGain` | Ripple. |
| `RadialGradient` + `RadialBackdropFrame` + `vc/radial.glsl` | `init(inner:outer:radius:falloff:) throws(RadialGradientError)`, `color(at:)`, `encodingFields`; `RadialBackdropFrame.centre(_:viewProjection:width:height:)`, its vertex source and uniform writers | Backdrop. |
| `LookEncoding` (VisualCoreMath) | `number`, `vector`, `line`, `digest` | Look digest. |
| `GlowSetting` (VisualCoreEffectsGraph) | `init(threshold:knee:intensity:radius:quality:softStartAbove:) throws(GlowSettingError)`; `softStart`; `graph(reduceFlashing:)`; `intensityCap` 1.5 | Glow of tiers 0 … 2. |
| `FrameTimeGovernor` (VisualCoreDiagnostics) | `init(level:levelCount:budget:) throws`; `step(delta:) -> Int` | Picks the tier, unchanged. |
| `LitPartDrawing<Key>`, `LitProgramSource`, `LitPart`, `LitProgramUniforms`, `LitDrawingLifecycle`, `LitPartRenderScene` (VisualCoreRendering) | keyed parts and programs; `draw(context:order:syncFirst:uniforms:)` calls `uniforms(key, class, program)` once per part draw; lifecycle with fallback, memory warnings and test seams | The lit parts, per-part uniforms (emitters), lifecycle and fallback. |
| `EffectScene` (VisualCoreEffects) | `glowWrapped(content:glow:reduceFlashing:)`, `releaseTargets()`, `lastError` | Wraps the lit drawing. |
| Test kits | `FlashCounter`, `ParityRun`, `StillProbe`, `ProjectedCoverage` (with `glowBand`) | Parity, stills, safety. |
| Ripple Clockwork `ClockRippleSheet` (R03-G04-04/05) | after `Mesh.surface`, for every vertex: s = amplitude > 0 ? min(max((z − planeZ) ÷ amplitude, −1), 1) : 0; uv.x = (s + 1) ÷ 2, uv.y kept | The inline copy that becomes shared (D1). |

Verdict: lighting, glass, rim, vertex code, travelling wave, radial backdrop, encoding, governor, glow, lit drawing
lifecycle and the test kits exist. One piece is missing in VisualCore: the height ramp (D1), which Ripple Clockwork
writes inline and this game would copy. It is added; so the public API baseline, `check_documented_api.py` and the
two-chunk reference regression are required.

## Decisions

### D1 — `MeshHeightRamp` (shared, VisualCoreScenes)

- **Decision:** `public enum MeshHeightRamp` with `static func ramped(_ mesh: Mesh, axis: Vec3, plane: Double, scale:
  Double) -> Mesh`: a copy whose uv.x for vertex i is (s + 1) ÷ 2 with s = scale > 0 ? min(max((p_i · axis − plane) ÷
  scale, −1), 1) : 0, uv.y kept, positions, normals and indices unchanged; and `static func ramp(_ value: Double,
  plane: Double, scale: Double) -> Double` for one height (the same expression; the twin uses it). Non-finite inputs:
  a non-finite s gives 0.5 (s = 0), never NaN. The dot product is written x · a.x + y · a.y + z · a.z; for the axes
  (0, 0, 1) and (0, 1, 0) it equals the coordinate exactly (adding signed zeros of finite products), so Ripple
  Clockwork's uv.x values are bit-equal.
- **Adoption:** `ClockRippleSheet` replaces its loop by `MeshHeightRamp.ramped(mesh, axis: Vec3(0, 0, 1), plane:
  planeZ, scale: amplitude)`; proven by `RippleClockworkLookTests` and `RippleClockworkSceneTests` (host), its golden
  frame and lit still tests (simulator) with every pinned value unchanged. If any value moves, the loop stays and the
  reason is recorded.
- **Rationale:** one rule for "normalised height in uv.x" shared by every game that colours a surface by its height.
- **Alternatives:** a GLSL twin computing t from the world height (needs plane and scale uniforms per part, and the
  CPU twin would still need the same expression; rejected); a Bessel Fountain copy (owner ruling; rejected).

### D2 — Part classes, programs and the twin (proposal; constants tuned by the probe and recorded in plan
§Implementation decisions)

Program classes: 0 rim (basin), 1 emitter, 2 pump, 3 crowns, 4 lids, 5 sheet, 6 backdrop. Twin classes
(`FountainPartClass`): water, waterRising, metal, crownPassed, crownDim, lidClear, lidTouched, modeBead, beadPositive,
beadNegative, tileUsed, tileUnused, plus the backdrop. Let base = `LitShading.base`, spec = `LitShading.specular`,
rim = `SurfaceShading.rimEmission`, t the sheet's ramp, g the ripple gain.

- water (sheet, not rising): waterTint · waterAlbedo · base + specI · spec + waterTint · rim(waterRimPower,
  waterRimIntensity) + waterTint · (glowBase + glowSpan · t) · g. waterRising: the same with (glowBase + glowSpan · t)
  · risingGain. The look keeps (glowBase + glowSpan) · L(waterTint) · (1 + ripple + rhythm) below the glow threshold
  and the rising peak above it (D10).
- metal (rim, stands code 0, unused tiles): silver (0.78, 0.80, 0.85) · metalAlbedo · base + specI · spec; capped at
  `metalCap`.
- crownPassed: gold (1.0, 0.78, 0.35) · (crownAlbedo · base + crownCore) + specI · spec; no cap. crownDim: gold ·
  (crownAlbedo · base + dimLevel) + specI · spec; capped at 0.25.
- lidClear: `GlassShading.colour` with tint white (0.90, 0.92, 0.95), sheen `lidSheen`; capped at `glassCap` 0.25.
  lidTouched: tint = `GlassShading.tint(white:colour: amber (1.0, 0.55, 0.15), share: lidTint)`, same terms, capped
  at 0.25.
- modeBead: cool (0.85, 0.90, 1.0) · (beadAlbedo · base + beadCore) + specI · spec; beadPositive cyan (0.30, 0.90,
  1.0), beadNegative magenta (1.0, 0.35, 0.80), same terms; all capped at `beadCap` 0.25.
- tileUsed: amber (1.0, 0.70, 0.30) · (metalAlbedo · base + pumpCore) + specI · spec; capped at 0.25. tileUnused:
  metal.
- backdrop: `RadialGradient.color(at: q)`.
- Encode: `LitShading.fitted` then `LitShading.encode`. `softStartAbove` = 0.25 (the highest non-emissive cap), so the
  glow's soft start 0.275 at threshold 0.55 and knee 0.5 lies above every non-emissive class.
- SC-002's order (passed crown > sheet > beads > metal > backdrop) is a tuning target: proposal metalCap 0.07 (as
  Gradient Locksmith's implementation log), crownCore 1.4, beadCore 0.15, glowBase 0.10, glowSpan 0.30, risingGain 2.5. The
  first still runs raised glowBase to 0.15 and risingGain to 4.0 so that SC-005's band gain holds on every still
  (plan §Implementation decisions).

### D3 — Part codes by merge order and exact counts

- **Decision:** run lengths are the vertex counts of one piece built with the same shared call and detail row the
  compiler used: a crown band (a column on ring 0, a sleeve elsewhere; the two have different counts), a slab band
  (a column when `first` is 0), a stand (fixed or column), a mode-bead sphere, a level bead (sphere or disc), a tile
  (tall or low: bevelled boxes of one bevel row have equal counts). The runs are summed and must equal the part's
  vertex count, else `.codes(part:)`; scales 32 (crowns), 16 (lids, emitter, pump). The sheet and the rim carry no
  code (the sheet carries the ramp, D10).
- **Rationale:** `Mesh.merged` appends vertices in order (R03-G07-04 research D2), and the counts depend only on the
  shared calls and the row, so the codes are exact.
- **Alternatives:** codes from positions (rejected, clarification 1).

### D4 — State uniforms

- **Decision:** `FountainStateUniforms(level:setting:)` from `judge` only: `crowns: [Float]` (17 slots, 1 for passed,
  0 else and padding), `lids: [Float]` (8 slots, 1 for a slab of which a covered lid is touched; slabs in `lidSlabs`
  order, a lid covered by the slab whose span contains it), `rises: Bool`, `pumpUsed: Int`, per slot `modes: Int`
  (m of the term) and `sign: Int` (−1, 0, 1). Uploaded as `u_crowns[17]`, `u_lids[8]`, `u_glow` (with the rising gain
  applied), `u_pump`, and per emitter part `u_emitter`.
- **Rationale:** a setting change changes these values only; no mesh is rebuilt for a state change (FR-004).

### D5 — Look validation order

- **Decision:** tier (0 … 3) → `.tier`; then fields in declaration order, each non-finite or out of range, first
  refusal thrown as `.range(field:value:)`; the shared `LitLight`, `GlowSetting` and `RadialGradient` refusals mapped to
  "light.<field>", "glow.<field>", "backdrop.<field>"; ripple + rhythm amplitude ≤ 0.8 ("amplitudeSum"); beat period
  60 … 720; backdrop channels ≤ 0.05. Reason code `r3-g07.look`.

### D6 — Beat

- **Decision:** `beat = frameIndex mod beatPeriod` from the caller (`setBeat(_:)`), 0 under Reduce Motion; the ripple
  is the only animation; geometry never moves with the beat. Ripple position = the vertex's radius ÷ the basin's outer
  radius (`u_reach`), per fragment from `v_world`.
- **Bound by arithmetic:** `TravellingWave.maxStep` at core 1, amplitudes 0.25 + 0.10, P = 480 is at most 2π · 0.35 ÷
  480 ≈ 0.0046 of the sheet's emission per frame; a flash needs a 0.1 swing in both directions within 60 frames, which
  a change of at most 0.28 per 60 frames in one direction followed by its return cannot make more than once per
  half period (240 frames); measured by the flash test.

### D7 — Safety and stills

- **Decision:** the flash test draws 480 frames (one period) at 128 × 128 px for bf-081 at its target setting at tier 0
  and counts with `FlashCounter.mostInWindow` per 8 × 8 region over 60-frame windows; limit 3. Stills: bf-001, bf-021,
  bf-041, bf-061, bf-081 at target settings, beat 0, tier 0, 256 × 256, under
  `docs/apps/bessel-fountain/stills-lit/<ios27|ios26>/bf-0X1.png` with SHA-256 in the test log (`StillProbe`); runtime
  difference ≤ 2/255. Masks per class from `ProjectedCoverage` of sub-meshes split by vertex code (triangles whose
  three vertices share one code); glow band by `ProjectedCoverage.glowBand`. The dim-crown check uses the first of the
  five levels whose start setting leaves a crown unpassed; the touched-lid check the first curriculum entry whose
  start setting touches a lid (both drawn, not stored).

### D8 — Look table values

- **Decision:** the spec's input-schema table; light as the round-three games' (key (0.35, −0.45, 0.82) normalised,
  intensity 0.9, sky (0.10, 0.11, 0.14), ground (0.03, 0.03, 0.04), specular 48 / 0.35); water rim 2.5 / 0.35; water
  tint (0.20, 0.65, 0.95); lid tint 0.8; ripple length 0.30; beat period 480; backdrop inner (0.010, 0.030, 0.040),
  outer (0.002, 0.005, 0.008), radius 1, falloff 1.5. Encoded with `LookEncoding`: header "bf-look 1", a constants line
  with the `FountainShading` constants, one line per tier. Digest pinned by the RECORD rule (two agreeing host runs),
  then checked on both simulators.

### D9 — Backdrop centre

- **Decision:** the backdrop is centred on the projection of the snapshot's `boundsCentre` through the shared
  `RadialBackdropFrame.centre`, q the pixel's distance from it divided by the frame's half-diagonal.

### D10 — Height ramp scale and the rising threshold

- **Decision:** the sheet's lit copy is `MeshHeightRamp.ramped(sheet, axis: (0, 1, 0), plane: 0, scale: Y)` with
  Y = 1,024 · P · 2⁻¹² world units (the level's reach). The sheet's top surface lies at y(h) and its underside 0.04
  below; both carry the ramp of their own y, so the underside is slightly dimmer. The rising gain multiplies the glow
  term only. The probe (T-002) checks that the not-rising peak luminance of water at t = 1 stays below the glow
  threshold 0.55 and the rising peak exceeds it.
- **Alternatives:** clarification 2.

### D11 — Test time and CI

- **Decision:** the look tests sweep 200 scenes once (codes, ramp, states) and grids of 4,096 cells per class; a few
  seconds on the host. Bessel Fountain is in CI's round03-host-tests half a (R03-G07-04 T-022), so no workflow change.
