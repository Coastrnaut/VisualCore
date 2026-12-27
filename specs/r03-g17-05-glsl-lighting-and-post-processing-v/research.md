# Research: R03-G17-05 — Photon Orchard lit look

Every number below that is not a citation comes from the g1705 model (`.autonomy/private/lead-scripts/g1705` once
the lead installs it, `python3 -I .autonomy/private/lead-scripts/g1705/run_all.py` from the repository root, 360 output
lines, prediction digest `efbd6b4d15b156e66ab0358434869a0624b52798e287c580df3a1dd5d622b90b`, proposed look-table digest
`a0113e2c6a47080ebf82568276283ace0b939f523433334667b8448531b1044b`; parts 4 and 5, the prism glass, were added at the
checklist step). Before it predicts anything the model reproduces, and stops on any difference:

- Color Vaults' pinned look digest `5c9ae0cc9571f070fdfa753cf85f9e42a574f9b7dbb1b718246a6af0bd3d0b30`
  (`ColorVaultsLookTests.swift:82`) and Polar Waveglass's `3a74d7d8…ec40b1d` with the shared encoders of the g1605
  model (`hue.py`, `look.py`, copied unchanged): **reproduced**;
- R03-G17-04's records digest of the 200 curriculum scenes
  `487de9e747ffc4a498ea288904071fd665dfd3eb88f6701f88b3ab4cc4036449`, its counts digest `ee5a696d…bfead4` and the
  five still-target records digests (`a44c6f2b…` po-001 … `323f5912…` po-081) with the g1704 rule and scene model
  (`porules.py`, `scene.py`, copied unchanged): **reproduced** (9 of 9 "reproduced yes" lines).

Sources were read at HEAD `55bc531ba` (2026-12-26). Since the spec's HEAD `c2a675fc2`, `git diff --stat c2a675fc2
HEAD` over `Packages/ExperiencesRound03/PhotonOrchard`, `Packages/ExperiencesRound03/ColorVaults`,
`Packages/ExperiencesRound03/Package.swift`, `Packages/VisualCore`, `Packages/VisualCoreRendering`, `.github`,
`docs/api` and `docs/apps` is empty; the commits between are other gates' specify and clarify steps. R03-G18-04's
forwarding of `cellCentre` and the ground slab to `LatticeLayout` (commit `c2a675fc2`) is recorded pass; the scene
compiler is re-read here (`cellCentre` :147 now calls `LatticeLayout.cellCentre(_:size:lift:)`, LatticeLayout.swift:17;
`groundMesh` calls `LatticeLayout.bed`, :30) and nothing in this look depends on the forwarding beyond the five scene
pins, which stay equal.

## §0 Audit of the shared and game pieces (read from source and grepped on 2026-12-26)

- Used unchanged (VisualCore): `LitLight` (VisualCoreShaderSource/LitShading.swift:32), `LitShading.base` (:97),
  `specular` (:113), `luminance` (:126), `capLuminance` (:156), `fitted` (:170), `encode` (:187);
  `LitShading.lamp(colour:albedo:base:specular:core:)` (LitShading+Lamp.swift:24, the R03-G16-05 lift);
  `GlassShading.tint(white:colour:share:)` (GlassShading.swift:55) and `colour(tint:…)` (:65);
  `SurfaceShading.rimEmission` (:47) and `thinFilm` (:70) inside `GlassShading`; `HueWheel.z12`
  (VisualCoreParameters/HueWheel.swift:24), `linear(step:)` (:86), `uniforms` (:97), `linear(wrapping:)` (:107);
  `TravellingWave.gain` (TravellingWave.swift:30), `reducedBeat`, `maxStep`; `RadialGradient` (RadialGradient.swift:39),
  `color(at:)` (:76), `uniforms` (:86), `encodingFields` (RadialGradientEncoding.swift:13); `LitLight.encodingFields`
  (LitLightEncoding.swift:16); `VertexCode.uncoded` (VisualCoreScenes/VertexCode.swift:47), `coded(_:runs:scale:)`
  (:71), `code(uvx:scale:)` (:113), `cappedTube(_:start:points:sides:)` (:137); `Mesh.tube` (MeshShapes.swift:228:
  rings of `sides + 1` vertices at the distinct path points, uv.y the chord-length fraction `lengths[i] ÷ total`,
  then the two cap fans); `LatticeLayout` (LatticeLayout.swift:11); `LookEncoding`
  (VisualCoreMath/LookEncoding.swift:14),
  `LookConstant` (LookConstant.swift:10) and `LookEncoding.constantsLine` (LookConstant.swift:23);
  `FieldRangeCheck.firstRefusal` (FieldRangeCheck.swift:9, :30); `UniformArrayPadding.padded(_:count:)`
  (UniformArrayPadding.swift:8, :13); `GlowSetting` (VisualCoreEffectsGraph/GlowSetting.swift:28),
  `graph(reduceFlashing:)` (:119), `GlowSetting.encodingFields` (GlowSettingEncoding.swift:18); `FrameTimeGovernor`
  (VisualCoreDiagnostics/FrameTimeGovernor.swift:30); `ProjectedCoverage` (ProjectedCoverage.swift:21),
  `CoverageLayers.glowBand` (CoverageLayers.swift:104); `FlashCounter` (VisualCoreTestSupport/FlashCounter.swift:8,
  `mostInWindow` :64); `HueGlyphClue` (VisualCoreParameters/HueGlyphClue.swift:11, not used here, clarify Q4).
- Used unchanged (VisualCoreRendering package): `LitPartDrawing` (LitPartDrawing.swift:96), `LitProgramSource.table`
  and `lookup` (LitProgramTable.swift:35, :55), `LitProgramUniforms` (LitProgramUniforms.swift:22),
  `LitDrawingLifecycle` (LitDrawingLifecycle.swift:28), `LitPartRenderScene` (LitPartRenderScene.swift:81),
  `CodedPartCache` (CodedPartCache.swift:20), `ShaderProgram.setIfPresent(_:vec2Floats:)` and `(_:vec4Floats:)`
  (ShaderProgram.swift:179, :189), `RadialBackdropFrame` (RadialBackdropFrame.swift:12), `StillProbe`
  (StillProbe.swift:23), `ParityRun` (ParityRun.swift:57); target VisualCoreEffects: `EffectScene.glowWrapped`
  (EffectSceneGlow.swift:20) and `GlowLitScene` (GlowLitScene.swift:16).
- GLSL used unchanged: `vc/lighting.glsl` (`vc_litLuminance` :35, `vc_capLuminance`, `vc_litBase`, `vc_litSpecular`),
  `vc/fit.glsl`, `vc/color.glsl`, `vc/glass.glsl`, `vc/glassfilm.glsl`, `vc/hue.glsl`, `vc/wave.glsl`, `vc/radial.glsl`,
  `vc/code.glsl`, `vc/lamp.glsl` (`vc_litLamp`). The bundle holds 24 `vc/*.glsl` files; `ShaderBundleTests.includes`
  lists all 24, ending with `"vc/lamp.glsl"]` (ShaderBundleTests.swift:26).
- Not found (proposed by this gate): `LitShading.levelled`, `vc/level.glsl`, every `Orchard*` type (no type named
  `Orchard…` exists in `Packages`, grep 2026-12-26), `PhotonOrchardShaders`, `PhotonOrchardLitDrawing`.
- Photon Orchard (R03-G17-01 … 04, verified in source): `PhotonPartKind` (PhotonOrchardScene.swift:24),
  `PhotonBeamRecord` (:66; `emitter`, `cells`, `end`, `finalHue`, `bends`), `PhotonPrismRecord` (:99; `cell`,
  `direction`, `shift`, `pinned`, `entries`), `PhotonFruitRecord` (:134; `target`, `state`, `arrivals`),
  `PhotonScenePart` (:167), `PhotonSceneDetail.table` (:211; tube sides 10, 8, 6, 4 and elbow samples 8, 6, 4, 2),
  `PhotonSceneSnapshot` (:261; `detailTier` :269, `judgement` :279); `PhotonOrchardSceneCompiler.cellCentre` (:147),
  `compile` (:174), `camera` (:193), `drawnChain` (:249), `tubePoints` (:356), `chainPoints` (:387), `emittersMesh`
  (:481), `prismMesh` (:514), `fruitsMesh` (:534), `beamMesh` (:547; `Mesh.tube(radius: 0.05, caps: true, closed:
  false)`), `crownMesh` (:556); `PhotonSceneCache(level:)` (:1014) and `snapshot(setting:tier:)` (:1059);
  `PhotonOrchardGeometryDrawing` (Experience, :49; `init(snapshot:)`, `update(_:)`, `releaseGPU()`,
  `failureReason`) is the fallback. The curriculum: `PhotonOrchardCurriculum.load()`
  (PhotonOrchardCurriculum.swift:661),
  `entries` (:536), `PhotonCurriculumEntry` (:453; `level` :469, `target` :471, `turns` :473, `palette` :489,
  `variety` :491). `PhotonOrchardField.trace` (PhotonOrchardField.swift:253), `readout` (:262), `judge` (:290),
  `FruitState` (:140), `BeamEnd` (:81); `PhotonOrchardPlay.fingerprint` (PhotonOrchardPlay.swift:192);
  `PhotonOrchardReplay` (PhotonOrchardReplay.swift:34).
- Structural precedent (never imported): Color Vaults' look of R03-G16-05 (`ColorVaultsLook`, `VaultPartCodes`,
  `VaultShading`, `ColorVaultsShaders`, `ColorVaultsLitDrawing`), the record this plan copies.

## D0 — Copy check and the lift (clarify Q1)

- Decision: lift `LitShading.levelled(_ colour:, luminance:)` = colour ÷ Y(colour) · luminance (zero for Y ≤ 0) in a
  new file `LitShading+Levelled.swift` (VisualCoreShaderSource) with the GLSL twin `vc_litLevelled` in a new include
  `GLSL/vc/level.glsl` (guard `VC_LEVEL_GLSL`, `#include "vc/lighting.glsl"`); API baseline +1 line (N at T-001, then
  N + 1; `check_public_api.py` prints 6,560 at analyze). Nothing else moves.
- Callers: Color Vaults' pool (`VaultShading.pool`, VaultShading.swift:97–101: `h / y * (look.poolLevel(variety:) *
  poolWeight(q:look:))`, zero guard `y > 0`) and its GLSL (`cv_pool`, ColorVaultsShaders.swift:255–256: `h /
  max(vc_litLuminance(h), 1e-5) * u_pool.x * cv_poolWeight(q)`); Photon Orchard's ripe crystals and full crowns (this
  gate); Pendulum Timeglass's look (R03-G19-05, specified 2026-12-26: "glowing emission is normalised by the colour's
  luminance") would be the third, so the lift lands before that gate's look is implemented (plan O6, ruled).
- CPU twin of the lift: `let y = LitShading.luminance(colour); guard y > 0 else { return .zero }; return colour / y *
  luminance`. Color Vaults adopts it as `LitShading.levelled(h, luminance: look.poolLevel(variety: variety) *
  poolWeight(q: q, look: look))`: the same operations in the same order (`/ y` then `* k` with k formed first), so its
  twin is bit for bit (asserted by `LitLevelledTests.matchesTheInlinePoolFormula` against the inline expression over 12
  hues × 64 q).
- GPU twin: `return colour / max(vc_litLuminance(colour), 1e-5) * luminance;` — exactly the arithmetic of `cv_pool`'s
  first two factors, so Color Vaults' GLSL can read `vc_litLevelled(h, u_pool.x) * cv_poolWeight(q)` with the same
  association ((h ÷ m) · a) · w as today. Adopted only if its stored lit stills redraw byte-equal (D10).
- The guard differs by design between twins for 0 < Y < 1e-5 (CPU: luminance L; GPU: Y ÷ 1e-5 · L): no caller passes
  such a colour (the twelve hues have Y ≥ 0.347688, model), and the parity grid keeps Y ≥ 1e-3 (contracts/level.md).
- Not lifted: the beam knot table (only this game bends tubes inside prisms), the lost-beam fade (the R03-G16-05
  tubes never end lost), the crown states and the palettes.
- Alternatives: a Photon Orchard copy (rule 13: the second game writing it); raw hues for crystals (luminance ratio
  1.148190 between the brightest and darkest hue, so equal fruits would blaze unequally).

## D1 — Part codes (clarification 1)

- Decision: `VertexCode.coded(_:runs:scale: 16)` per coded part, runs by R03-G17-04's merge order (emittersMesh,
  fruitsMesh, prismMesh, the flares loop) and the shared builders' exact vertex counts at the snapshot's detail row:
  - emitters: per emitter e code 2e for the lantern `6(2b + 2)² − 4` (380, 212, 212, 92) and 2e + 1 for its badge and
    marks `6 · outline points + marks · (4s² + 1)` (outline 12, 3, 4, 4 by glyph shape; marks 1 … 3; sphere 145, 101,
    65, 37);
  - fruits: per fruit i code 2i for the crystal (`4 · 3² + 1` = 37 on every row) and 2i + 1 for its badge and marks;
  - prism k: code 0 for the body (18) and 1 for the pointer (a sphere 4s² + 1 when it turns, a cube when pinned);
  - flares: code j for the j-th reached fruit's crown (`6 · 6 · (2a + 2)`: 288, 216, 216, 144);
  - ground and foliage: as compiled. Beam parts: no code, but their caps are re-marked by `VertexCode.cappedTube` (start
    0, m points, the row's sides), because `Mesh.tube` gives cap vertices uv.y 0.5 and 0.5 ± 0.5 and an unmarked end cap
    of a lost beam would show its full core (FR-006).
- A total that differs from the part's vertex count is `OrchardLookError.codes(part:)`; the drawing uses
  `VertexCode.uncoded` for that part, writes the count uniform 0 in that part's own draw and names it in `codeReason`.
- Model over the 200 curriculum scenes at row 0: 579,504 coded vertices, 0 run mismatches, largest scene 6,616
  (po-092 target); largest codes emitters 5, fruits 5, prism 1, flares 2 (all below 16). Rules maxima (4 emitters, 6
  fruits, 8 prisms, 6 crowns, every badge a circle with 3 marks): 3,548 + 3,264 + 3,184 + 1,728 = 11,724 vertices,
  375,168 bytes at 32 bytes per vertex; largest codes 7, 11, 1, 5.
- Alternatives: one part per lantern, crystal or crown (up to 16 more draw calls); codes from positions (badges and
  marks sit inside their object's cell cube).

## D2 — State uniforms (clarification 2)

- Decision: `OrchardStateUniforms(snapshot:level:palette:variety:)` built from the records, the judgement and the
  level whose fingerprint equals `snapshot.levelFingerprint`: `emitters` (4 × hue), `fruits` (6 × (target, state
  0 ripe / 1 dark / 2 bruised)), `crowns` (6 × (target hue, 0 ripe / 2 bruised) of the reached fruits in fruit order),
  `prisms` (per prism (entries > 0, pinned, shift, cell-centre y)), `beams` (one `OrchardBeamKnots` per beam record,
  D4), `solved` (judgement "solved"), counts, palette, variety. A level whose fingerprint differs is the edge
  "level mismatch": the drawing keeps the previous picture and sets `sceneReason`.
- Model over the 200 scenes (start / target): fruits ripe 7 / 163, bruised 4 / 0, dark 152 / 0; beams arriving 11 /
  163, lost 152 / 0; drawn chains ending at an object 19 / 163, out 109 / 0, at a repeat 35 / 0; prisms entered 205 /
  266, not entered 130 / 69; pointers pinned 155 / 155, turnable 180 / 180; crowns held 7 / 0, blazing 0 / 163, broken
  4 / 0; solved 0 / 100; foliage parts 56 / 56; 89 starts and 0 targets without a flares part. First starts showing
  a class: lost out po-001, reversal to the emitter po-002, pinned pointer and dark prism po-021, loop po-026, ripe
  crystal and held crown po-045, bruised crystal and broken crown po-047, foliage po-042, leaf end po-053.
- Alternatives: re-reading `PhotonOrchardField` in the drawing (a second path to the same truth); tracing in GLSL
  (shaders only portray truth).

## D3 — Classes and constants (fixed by the probe at implement)

- Fourteen surface classes and the backdrop (spec §Classes). Constants (one owner, `OrchardShading`, read by the
  GLSL): steel (0.78, 0.80, 0.85), frosted (0.90, 0.92, 0.95), red (1.0, 0.20, 0.15), soil (0.10, 0.12, 0.10), leaf
  (0.066, 0.176, 0.088), albedo 0.30, lamp albedo 0.15, cap 0.25, metal cap 0.07, glass cap 0.20, dark-glass cap 0.12,
  rim power 2.5, rim intensity 0.35, glow threshold 0.55, film edge power 0.
- Model checks at the proposed values (no specular unless named): base luminance 0.030722 (facing −z) … 1.002944
  (facing the key); hue luminance 0.347688 … 0.399212; `levelled` luminance error ≤ 2.2e-16 over the 12 hues, peak
  channel 2.517377 at luminance 1; ripe crystal 0.564509 (fruitGlow 0.8, darkest normal) … 0.991054 (fruitGlow 1.2,
  brightest), at lamp albedo 0.30 it would reach 1.142107 (rejected); the emitted part is equal for every hue (spread
  2.2e-16); crown blaze at fruitGlow 0.8 ≥ 0.564509; crown held capped 0.25; beam at gain 1 ≥ 0.557730 over 48
  fractional steps, crest ≤ 0.922465, trough ≤ 0.475348; lost tail end at gain 1 ≤ 0.219852 and at the crest 0.275742
  before the cap (so the 0.25 cap from the leg's midpoint is needed and binds); the tail's midpoint factor 0.625 keeps
  ≥ 0.349185 at gain 1 (still visible, capped); badge before its cap ≥ 0.177052; turnable pointer before its cap ≥
  0.467424; warn colour (0.956, 0.320, 0.290), Y 0.453048, before its cap ≤ 0.712446; dark crystal before its cap ≤
  0.470335; soil before its cap ≤ 0.384392; leaf at the darkest normal 0.001335.
  The bed lies below the backdrop by design: its visible top faces +y, which the key light (0.35, −0.45, 0.82) never
  reaches, so only the ambient lights it. A drafting raster of the seven still and start scenes (checklist step,
  approximate meshes, class terms of this model) gives ground means 0.0037 … 0.0046 against backdrop means 0.0113 …
  0.0147, while foliage (0.0391 … 0.0425), lanterns (0.20) and prism glass over the ground (D15) lie above. The probe
  prints the ground at its real face normals (+y, ±x, ±z) as well. Glow soft start 0.55 · (1 − 0.5) = 0.275 above the
  largest cap 0.25.
- Probe acceptance (T-probe): with pulse and rhythm amplitudes 0, over 64 fixed normals facing a fixed view: ripe
  crystals, solved crowns and beams (gain 1) above prism bodies, prism bodies at opacity 0.50 over the ground above the
  ground, entered ones above the foliage too, every class but the ground above the backdrop centre, every compared mean
  below 1; every capped class's maximum at or below its cap; beam, ripe crystal (fruitGlow 0.8) and solved crown reach
  0.55 face-on; else only cores, albedos, tints, tailLevel and the film range are adjusted inside their ranges and the
  probe reruns (`probe-a2` …). The caps (0.25, 0.07, 0.20, 0.12), the glow threshold 0.55 and tailLevel's maximum 0.5
  are requirement values and are never tuned.
- Tuned once at the probe (2026-12-26): with leaf (0.06, 0.16, 0.08) the foliage mean over the probe's 64 normals was
  0.025043, below the aurora backdrop centre 0.025178, so the leaf tint alone went up by 10 % to (0.066, 0.176, 0.088):
  foliage 0.026847, all seven rules pass. The margin belongs to the probe's normals: over 64 area-uniform normals the
  foliage mean is 0.022278, below the aurora, verdant and dawn centres. The stills decide what a player sees (raster of
  po-047, po-061 and po-081: foliage 0.0401 … 0.0433 against backdrop 0.0113 … 0.0137).

- Tuned once at the stills (2026-12-26): with a tier-0 glow intensity of 1.0 the first iOS 27.2 run gave band gains of
  0.0367, 0.0250, 0.0228, 0.0347 and 0.01976 (po-001 … po-081); the last is below SC-005's 0.02. The limit stays. A
  brighter beam core was rejected: at 1.7 one hue step behind the glass falls from 0.0200 to 0.0174. The glow is added
  in proportion to its intensity, so 1.1 (range up to 1.5) predicts 0.0217 for po-081. No other look value changes.

## D4 — Beam knots, sweep, pulse and fade (clarifications 2, 3; clarify Q2, Q3)

- Knots: for beam e with record bends b_0 … b_(p−1) at detail row r (K elbow samples, n tube sides), the tube has m
  = 2 + p(K + 1) rings; bend j's first ring is 1 + j(K + 1) and its last 1 + j(K + 1) + K; s_in(j) and s_out(j) are
  the uv.y of vertex `ring · (n + 1)` of the beam part's mesh (`Mesh.tube` lays ring r at vertices r(n + 1) …
  r(n + 1) + n, all with the same uv.y). Step entering bend j: h_0 + δ_(b_0) + … + δ_(b_(j−1)) with h_0 the emitter's
  hue (`level.emitterHues[e]`) and δ the prism record's `shift`; last-leg start s_L = s_out(p − 1), or 0 without a
  bend; arrives = the record's end is `.fruit`. A part whose vertex count is not (m + 2)(n + 1) is
  `OrchardLookError.knots(beam:)` (cannot fire; asserted over 200 scenes × 4 rows). Its rings cannot be told from its
  caps then, so its drawn copy has uv.y 1 everywhere: with the table (h_0, 0, 0, 0) the whole tube shows a lost beam's
  end, tailLevel of the core and at most 0.25. (A fade over a tube with unmarked caps could reach the full core.)
- Colour at s: the step is h_0 for s ≤ s_in(0); h_j + δ_j · (s − s_in) ÷ (s_out − s_in) inside bend j; h_j + δ_j
  between bends and after the last; `HueWheel.z12.linear(step:)` / `vc_hueWheel` reduce the unreduced step once
  (step ≤ 11 + 8 · 11 = 99 by the rules; ≤ 29 in the curriculum).
- Core: beamCore · `TravellingWave.gain(core: 1, wave: pulseAmplitude, length: pulseLength · beamPulse, rhythm:
  rhythmAmplitude, position: s, beat:, period: beatPeriod)` · f(s); f(s) = 1 for an arriving beam and before s_L,
  falling linearly to tailLevel at s = 1 after s_L for a lost beam; the class is capped at 0.25 for s ≥ (s_L + 1) ÷ 2
  when lost. The beat is the frame index reduced modulo the period on the CPU; Reduce Motion writes 0.
- Model over the 200 scenes: 326 beams, 438 elbows, knots per beam 0: 26, 1: 176, 2: 110, 3: 14 (most 3; rules 8);
  shifts 0 … 11 at elbows 68, 43, 35, 44, 27, 34, 29, 37, 36, 19, 31, 35; 0 leg-hue mismatches (every leg's step mod
  12 equals the field's hue after the same prisms); 0 fruit-end hue mismatches over the 174 fruit-ending beams; 18
  readings whose drawn end hue differs from the record's final hue, all starts, all record end `emitter`, chain stop
  `repeat` with 0 drawn bends (po-025, po-033, po-049, po-050, po-057, po-060 ×2, po-061, po-063, po-065, po-068,
  po-071, po-073, po-077, po-094, po-095, po-098, po-099); s_in < s_out for every elbow and s_L < 1 for every beam on
  all four detail rows; smallest tube segment 0.053446 at row 0.
- Still knots (row 0, (s_in, s_out, step in, δ)): po-001 [0.310997, 0.689003, 7, 0]; po-021 [0.270669, 0.364666, 11,
  10] [0.442000, 0.535996, 21, 7] [0.613330, 0.729331, 28, 1] (hues 11 → 9 → 4 → 5); po-041 [0.126089, 0.279345, 11,
  0] [0.405433, 0.558690, 11, 5]; po-061 beam 0 [0.174964, 0.387626, 4, 6] [0.562590, 0.825036, 10, 10], beam 1
  [0.310997, 0.689003, 0, 3]; po-081 beam 0 [0.575213, 0.691738, 2, 0] [0.787606, 0.904131, 2, 2], beam 1 [0.335541,
  0.452066, 6, 1] [0.547934, 0.664459, 7, 3]. Start checks: po-047 beam 0 [0.368261, 0.815869, 4, 7], out, s_L
  0.815869 (lost); beam 1 [0.612374, 0.825036, 11, 4] into fruit 0 (bruised, hue 3 against target 1); po-025 beam 0 no
  knot, s_L 0, lost (reversal at prism 0, shift 4, back to its emitter: the tube keeps hue 3, record hue 7).
- Visibility: the elbow lies in the prism body (circumradius 0.30, height 0.50). With opaque bodies the drafting raster
  of D3 (256 px, authored camera) shows 119 of the 504 elbow pixels of the five targets, and 7 of 243 in the middle half
  of the sweeps. The bodies are therefore translucent (D15, plan O9).
- Alternatives: the record's final hue for the whole tube (counterexample 2); a sweep over the whole tube
  (counterexample 3); a linear RGB blend (greys mid-elbow); a hard step at the elbow's midpoint (no visible
  transform).

## D5 — Fruits and crowns (clarification 4)

- Ripe crystal: `lamp(levelled(h_t, 1), 0.15, base, spec, fruitCore · fruitGlow)`, uncapped; dark crystal: capped
  0.07 smoked hue; bruised crystal and broken crown: the warn class (`lamp(warn, 0.30, base, spec, badgeCore)` capped
  0.25); full crown: the same levelled lamp at crownCore · fruitGlow, capped 0.25 unless the judgement is "solved".
- The certified-impossible fixture `r03-g17-cube` (judgement `impossible`) never blazes; the curriculum has none.

## D6 — Programs and draw order

- One program per part kind (`OrchardProgram`): 0 ground, 1 foliage, 2 emitters, 3 prism (the body), 4 fruits, 5 beam, 6
  flares, 7 backdrop, and 8 pointers (a prism's pointer, split from its part, D15); built once by
  `LitProgramSource.table(programs: [0, …, 6, 8], vertex: LitProgramUniforms.vertex, …, backdrop:
  LitBackdropProgram(program: 7, vertex: RadialBackdropFrame.vertexSource, …))` and looked up by
  `programSource(classIndex:)` through `lookup(… game: "Photon Orchard" …)`; each fragment includes the shared files and
  `#define PO_PROGRAM <n>` selects `po_shadeLinear`'s branch.
- Draw order: backdrop (depth writes off), ground, foliage, emitters, pointers 0 … P − 1, fruits, beams 0 … E − 1,
  flares, all opaque in the snapshot's part order; then the prism bodies, translucent, far to near (D15). Class order
  [7, 0, 1, 2, 8, 4, 5, 6, 3].
- Uniform vectors per program (model, counted as R03-G16-05 counted them): ground 16, foliage 16, emitters 20, prism 17,
  pointers 17, fruits 22, beam 25, flares 22, backdrop 5; at most 25, asserted ≤ 32 per program on iOS 27.2 (`PROBE
  uniform-vectors`); compiled counts may be lower (the compiler drops unread uniforms, as Color Vaults' 41/29/28/28/16/5
  against its model's 44/33/31/31/20/4).

## D7 — Safety, glow and tiers

- Tier table (spec): film share 0.50, 0.50, 0.35, 0; pulse amplitude 0.25, 0.25, 0.15, 0; rhythm 0.10, 0.10, 0.08,
  0.08; glow (0.55, 0.5, 1.1, 8, half), (0.55, 0.5, 0.9, 6, half), (0.55, 0.5, 0.8, 4, quarter), none; Reduce Flashing
  intensities 0.55, 0.45, 0.40 plus the shared flash limit. With the variety: film share 0.425 … 0.575 at tier 0,
  pulse length 0.45 … 0.55, fruit and crown levels 0.56 … 0.84; the glow is never scaled.
- The largest per-beat change of the pulse gain at tier 0 is 2π · 0.35 ÷ 240 = 0.009163 of the core (shared
  `TravellingWave.maxStep`), far below the flash counter's 0.1 change.
- Safety runs: one beat period (240 frames) at 128 × 128 px through `FlashCounter.mostInWindow` (≤ 3 flashes per 8 × 8
  region in any 60-frame window); Reduce Motion frames 0 and 137 byte-equal; Reduce Flashing keeps 0.3 … 0.7 of the
  band gain and runs the limiter; glow graphs validated at 1,290 × 2,796 and 2,048 × 2,732 px within the default
  quota; tier 3 has no graph and its band changes by < 0.005.

## D8 — Stills (clarify Q5)

- po-001, po-021, po-041, po-061, po-081 at their stored targets (all solved), tier 0, beat 0, 256 × 256, palettes
  verdant, dusk, prism, prism, dawn, varieties (fruitGlow, glassSheen, beamPulse) (1.062520, 0.857607, 1.045128),
  (0.998489, 0.969449, 0.929974), (1.045428, 1.101747, 0.963749), (1.117831, 1.054022, 0.936053), (1.131555,
  0.862734, 0.968311), under `docs/apps/photon-orchard/stills-lit/ios27/po-0X1.png` with `SHA256SUMS` (`ios26/` at
  X-R03-G17, plan O4).
- Contents (model, target): po-001 1 lantern, 1 lit prism with a turnable pointer, 1 ripe crystal and blazing crown,
  1 beam with 1 knot (δ 0); po-021 4 prisms (3 lit, 1 dark, 3 pinned), 1 beam with 3 knots; po-041 3 prisms (2 lit),
  1 beam with 2 knots; po-061 foliage, 2 lanterns, 4 prisms, 2 ripe crystals, 2 beams with 3 knots; po-081 foliage, 2
  lanterns, 4 lit prisms (1 pinned), 2 ripe crystals, 2 beams with 4 knots.
- Not stored, drawn and measured (clarify Q5): po-047 start (palette dawn; a bruised crystal and broken crown, a dark
  crystal, a lost beam leaving the lattice, a pinned pointer, a dark prism; judgement `unripe:1:0:0`) and po-025 start
  (palette dusk; a reversal with no knot, a dark crystal, two dark prisms with pinned pointers).
- The flat stills of R03-G17-04 (`docs/apps/photon-orchard/stills/`) stay byte-unchanged; both still suites read
  `VC_WRITE_STILLS` and write `po-0X1.png`, so the write switch is exported only for the runs that select
  `PhotonOrchardLitStillTests` alone.

## D9 — Look encoding and refusal order

- Encoding: line "po-look 1"; the constants line (`LookEncoding.constantsLine` of D3's constants in the order steel,
  frosted, red, soil, leaf, albedo, lampAlbedo, cap, metalCap, glassCap, darkGlassCap, rimPower, rimIntensity,
  glowThreshold, filmEdgePower); per tier 0 … 3: tier, `LitLight.encodingFields`, lanternTint, prismTint, prismAlpha,
  warnTint, fruitCore, crownCore, beamCore, pointerCore, badgeCore, tailLevel, filmMin, filmMax, filmIndex, filmShare,
  pulseLength, pulseAmplitude, rhythmAmplitude, beatPeriod, the five backdrops' `encodingFields` (dawn, verdant,
  prism, dusk, aurora), `GlowSetting.encodingFields` (or "none"). Model: 6 lines (fields 2, 26, 76, 76, 76, 72), digest
  `a0113e2c6a47080ebf82568276283ace0b939f523433334667b8448531b1044b` at the proposed values (changes with any tuning;
  the pin comes from two agreeing host runs).
- Refusal order (first failure, reason code `r3-g17.look`): tier (0 … 3); non-finite fields; the shared light
  ("light." prefix); lanternTint, prismTint (0 … 1), prismAlpha (0.35 … 0.6), warnTint (0 … 1); fruitCore, crownCore (0
  … 2); beamCore (0 … 4); pointerCore, badgeCore (0 … 1); tailLevel (0 … 0.5); filmMin, filmMax (100 … 800),
  "filmOrder"; filmIndex (1.2 … 2.0: `SurfaceShading.thinFilm` refuses outside it while `vc_thinFilm` clamps, so a wider
  range would split the twins); filmShare (0 … 1); pulseLength (0.05 … 1), pulseAmplitude (0 … 0.5), rhythmAmplitude (0
  … 0.3), "amplitudeSum" (≤ 0.8; cannot fire, because the two ranges end there); beatPeriod (60 … 720); backdrops per
  palette (`backdrop.<palette>.` prefix, then any
  channel above 0.05, then `outer.r`, `outer.g`, `outer.b`, `radius` or `falloff` unlike the first palette's; a number
  of palettes other than five is "backdrops" with that number, checked before them); glow
  (`glow.` prefix, soft start above 0.25, intensity ≤ 1.5). Variety (`OrchardVariety`):
  "variety.fruitGlow" 0.8 … 1.2, "variety.glassSheen" 0.85 … 1.15, "variety.beamPulse" 0.9 … 1.1. Codes:
  `.codes(part:)`; knots: `.knots(beam:)`.
- 17 invalid looks are tested (SC-007 asks ≥ 10): NaN key intensity, lanternTint 1.1, prismAlpha 0.61,
  fruitCore 2.1, filmIndex 2.1,
  tailLevel 0.6, filmMin 600 with filmMax 500, pulse 0.5 with rhythm 0.31, beatPeriod 59, beatPeriod 721, backdrop
  channel 0.06, glow intensity 1.6, glow soft start ≤ 0.25, tier 4, variety fruitGlow 1.3, variety beamPulse 0.8,
  four backdrops.

## D10 — Color Vaults adoption (clarify Q1)

- CPU twin: `VaultShading.pool` returns `LitShading.levelled(h, luminance: look.poolLevel(variety: variety) *
  poolWeight(q: q, look: look))`; bit for bit (D0), so the pinned look digest (an encoding of the table, not of the
  twin) and every parity grid stay as they are; `cv-unchanged` proves the digest, the look suites and R03-G16-06's
  highlight twin.
- GLSL: `cv_pool` returns `vc_litLevelled(h, u_pool.x) * cv_poolWeight(q)` with `#include "vc/level.glsl"`. The
  expanded fragment text changes (Color Vaults has no shader-source pins; it is integrated only at X-R03-G16), and the
  pixels may change by GLSL rounding only if the compiler treats the call differently from the inline expression.
  `cv_pool` has two callers after R03-G16-06: `cv_floor` and the highlighted solved floor, whose `cv_solvedGlass`
  repeats the glass expression of `cv_floor`; the edit is checked in both.
  Condition (clarify Q1, plan O4): its five stored iOS 27 lit stills and R03-G16-06's nine input stills redraw
  byte-equal (`cv-stills-27`, `cv-input-stills-27` at `--limit 0`) and the look and highlight parity grids stay within
  2/255 (`cv-sim-27`). The nine stills are a witness only because they were recorded from a commit before the adoption;
  the five iOS 26 stills and grids are checked at X-R03-G17 with
  the same revert. If either fails, the GLSL edit is reverted by a
  new commit (`cv-glsl-revert`), the CPU adoption stays, and this section records the failing check.
- Shared files: R03-G16-06's plan (2026-12-26) edits `VaultShading.swift` (highlight term, lead) and
  `ColorVaultsShaders.swift` (highlight variants, its agent F). This gate's hunks are disjoint (`pool`, `cv_pool`, one
  include line); the lead installs them only after R03-G16-06 has released both files and re-reads both at HEAD first
  (plan O3, ruled 2026-12-26). The hunks are drafted after the commit of T-R03G1606-035 and installed after the export
  commit of T-R03G1606-036 is made.
- Not adopted: Polar Waveglass, Color Alchemy Spires and the other sealed looks (no hue-normalised term).
- Alternatives: re-recording Color Vaults' stills (rule 10: sealed evidence); no adoption (two copies of one term).

## D11 — CI group a timing

- Group a filter today (`.github/workflows/ci.yml:296`): `BesselFountain|GradientLocksmith|ColorAlchemySpires|
  HarmonicArchipelago|PhotonOrchard|AuroraGeode|SnowflakeFoundry|GeodeLocksmith`; last local mirrors 379.7 s
  (`R03-G23-02.ci-mirror-a`), 344.1 s (`R03-G24-02.ci-mirror-a`), 335.4 s (`R03-G25-02.ci-mirror-a`).
- New host test time (prediction by arithmetic): R03-G17-04's host scene run was 55.4 s of test time for 31 tests
  (`R03-G18-04.po-unchanged`: 128.1 s with the build); the look's 200 compiles at row 0 through the per-level cache
  take about 2 … 4 s, coding 579,504 vertices about 0.5 … 1 s, knots and states under 0.5 s, 19 twin grids of 4,096
  cells under 1 s, refusals, governor and glow graphs under 0.5 s; total about 5 … 12 s against the 30 s budget.
  `LitLevelledTests` (< 0.1 s) run in the VisualCore job; Color Vaults' adoption adds no test to group f.
- Predicted mirror: 345 … 400 s, before the curriculum suites that R03-G24-03 and R03-G25-03 (Snowflake Foundry,
  Geode Locksmith, both in group a) will add. 432 … 459 s: research records a warning, nothing moves. Above 459 s:
  the heaviest group-a game (by one `ci-time-<game>` run each over every game of group a's committed filter) moves
  to group e (`ci.yml:333`, filter `PendulumTimeglass`, last mirror 143.3 s, `R03-G19-04.ci-mirror-e`) when e's
  mirror plus that game's time stays ≤ 432 s, else to a new group at the next free letter (g since `ca378e829` gave
  Color Vaults its own group f); never to b, c, d or f. R03-G20-04 (clarified 2026-12-26) also plans Time-Lock
  Labyrinth into group e, so the receiving group is decided from the committed ci.yml at the time of the move, with a
  dated comment, `ci-mirror-<new>` and `ci-mirror-a-r2`. ci.yml is a shared file: the lead edits it only in a window
  in which no other gate's ci.yml task is open.

## D12 — Fixtures

No fixture files. The tests read the bundled curriculum through `PhotonOrchardCurriculum.load()` (100 entries, each
with level, target setting, turns, palette and variety; resource SHA-256 `219456cc…`, catalog digest `135b76fe…`);
a case is (level id, start or target); parity cells are formulas of (x, y) in the test; stills are PNG files plus a
`SHA256SUMS` file of `shasum -a 256` lines, read by `compare_stills.py`.

## D13 — Simulator runs outside ~/Documents (2026-12-26)

- Since 2026-12-26 simulator test processes started from the repository under ~/Documents block in `open()` (R04-F03
  T-012: the runner timed out preparing; a test reading docs through `#filePath` hit its 180 s limit). R04-F03 ran
  its simulator checks from a `git archive` of HEAD outside ~/Documents, invoking the export's own
  `scripts/xcodebuild_package.py` by a path relative to the repository (`R04-F03.math-27-x`, exit 0, 62.0 s), and
  the reference chunk 2 from an APFS clone (`R04-F03.reference-2-x`, exit 0, 59.1 s); host `swift test` and
  `reference-1` ran in the repository.
- This gate does the same: every simulator check runs from an export `<export>` of HEAD, invoking
  `python3 <export>/scripts/xcodebuild_package.py` by its path relative to the repository root
  (`xcodebuild_package.py` resolves `--package` against its own root, `ROOT = Path(__file__).resolve().parent.parent`,
  :94 … :101, so the package, DerivedData and result bundle all live in the export), and `reference-2` from an APFS
  clone `<clone>` the same way. `<export>` and `<clone>` stand for relative paths into the lead's scratch area outside
  ~/Documents; the exact path is recorded in each attestation's argv, never in these documents (the R03-G16-06 plan's
  convention).
- Unlike R04-F03's VisualCore-only export, `Packages/VisualCoreRendering` names two binary targets under
  `External/projectm-ios/Build/ANGLEFrameworks` (Package.swift:25, :27; 18 MB, untracked build output of the pinned
  submodule), which `git archive` does not carry. The export therefore gets an APFS clone of that folder
  (`cp -c -R`), not a symlink back into ~/Documents; nothing inside `External` or `Vendor/angle` is changed.
  Settled on 2026-12-26 (plan O1): an ExperiencesRound03 export with the cloned frameworks ran a 61-test suite on iOS
  27.2.
- A fresh `git archive` gives every file the commit's time, so a re-extracted export rebuilds ExperiencesRound03
  from nothing (R03-G17-04's `sim-27` took 440.6 s in the repository, mostly build). The export is therefore built
  once with `--action build-for-testing` (its own run-check, `sim-build-27`) and refreshed
  later by extracting only the files changed since the exported commit (plan O2). VisualCoreRendering has its own
  derived data, so the first of its runs builds that package cold.
- Because an export is of HEAD, the code a simulator check proves is committed first. It may be pushed once its host
  checks pass; the simulator evidence follows in a later commit, and the commit message says that it is open. Stills are
  written into the export and copied into the repository, and the copy is proved byte-equal (`stills-copied-27`). iOS
  26.5 uses the same route at X-R03-G17.

## D14 — Quality tiers declaration (carried forward)

The look has four tiers. Photon Orchard has no experience core yet (R03-G17-06 … 10 add it); when it is made,
`PhotonOrchardExperienceCore.qualityTiers` must equal `OrchardLookTable.standard.looks.count` (4) with a package test
(lesson "declare quality tiers at P05"). This gate asserts the table's four looks now and carries the declaration to
R03-G17-06 … 10.

## D15 — Translucent prism glass (plan O9, ruled 2026-12-26)

- Decision: prismLit and prismDark are drawn through the shared translucent classes (contracts/translucent.md) at one
  opacity, `prismAlpha` = 0.50, the same on every tier. One value for both states, because over an equal background the
  composites then differ by α times the difference of the two bodies alone: the state can never be cancelled by what
  lies behind. Range 0.35 … 0.6.
- Blend: colours are fitted and encoded before the target, so the composite is `encode(body) · α + behind · (1 − α)` in
  encoded space. sRGB decoding is convex, hence Y(composite) ≤ max(Y(body), Y(behind)): glass adds no light, no cap is
  passed and no glow starts. Rejected: additive glass (`body + (1 − α) · behind`), which lifts capped classes over the
  soft start 0.275.
- Model scan (part 4; authored view, five body normals, five film heights, every tier's and variety's film share):

  | α | Elbow ÷ body | At the trough | One hue step (OKLab) | Two steps | Entered over ground | Not entered |
  |---|---|---|---|---|---|---|
  | 0.35 | 6.13 | 4.41 | 0.0258 | 0.0530 | ≤ 0.0300 | ≤ 0.0205 |
  | 0.40 | 5.21 | 3.82 | 0.0239 | 0.0489 | ≤ 0.0371 | ≤ 0.0248 |
  | 0.45 | 4.46 | 3.33 | 0.0219 | 0.0449 | ≤ 0.0452 | ≤ 0.0297 |
  | **0.50** | **3.82** | **2.92** | **0.0200** | **0.0408** | **≤ 0.0541** | **≤ 0.0351** |
  | 0.55 | 3.29 | 2.57 | 0.0180 | 0.0368 | ≤ 0.0640 | ≤ 0.0410 |
  | 0.60 | 2.85 | 2.27 | 0.0160 | 0.0327 | ≤ 0.0748 | ≤ 0.0474 |
  | 0.70 | 2.11 | 1.80 | 0.0121 | 0.0245 | ≤ 0.0996 | ≤ 0.0620 |

  0.50 is the largest value that keeps one hue step at about 0.02 (a just noticeable difference in OKLab) and it lifts
  entered bodies above the foliage (0.039 … 0.043); below 0.45 an entered body over the bed no longer clears it. A body
  no beam enters may lie below the foliage; it stays above the ground and the backdrop.
- Orbit scan at 0.50 (72 views, pitch −1.2 … 1.2): elbow ÷ body 3.59, trough 2.70, one step 0.0180, two steps 0.0371.
  Seen from below, an uncapped underside is equal entered or not, with opaque bodies too.
- No glow: the brightest composite over a background that does not glow is 0.2242, below 0.275. A ripe crystal behind
  glass is at least 1.41 times the brightest capped or dark class behind the same glass (1.20 over the orbit).
- Raster (part 5; 256 px, authored camera, approximate meshes): 501 of the 504 elbow pixels of the five targets are at
  least twice as luminous as without the beam (opaque bodies left 119 visible), all 504 differ by at least 0.117 in
  OKLab, median ratios 4.8 … 7.0. Leaving out pixels another opaque part's mask covers, as the still test does: 494 of
  494 (87, 126, 61, 131, 89). Entered bodies 0.054 … 0.078, not entered 0.034 … 0.052, ground ≤ 0.0046, backdrop ≤
  0.0147. The same bodies entered against not entered: 1.35 … 1.53 on average, tiers 0 and 3. In the twin over the
  ground and the backdrops the mean is 1.41 or more; a single face without film light can fall to 1.06, so the state is
  judged on the body, not on one face.
- Acceptance: US2 AC4 and AC5, SC-001, SC-002 and SC-004. Hosts prove the twin bounds (`PROBE glass`), the simulator the
  composite (`PROBE glass-composite`: 8 backgrounds — black, ground, leaf, a backdrop centre, capped warn, a beam, a
  ripe crystal, white — one and two bodies deep, ≤ 2/255) and the stills (`PROBE elbow-visible`).
- Body and pointer: one prism part holds both, and a pointer without depth writes could be painted over by its own body.
  After coding, the part is split by its vertex runs (body 0 … 17, pointer the rest) with `Mesh.subMesh(triangles:)`:
  body, program 3, translucent; pointer, program 8, opaque. At most 8 more draw calls. `Mesh.flatPrism` and `laidFlat`
  wind outward, so culling back faces leaves one front layer per body.
- Order, prism over prism: far to near by the distance of cell centres from the eye, ties by index
  (`SphereFraming.farToNear`). It is exact here: bodies are convex and lie inside disjoint, axis-aligned lattice cells
  around their centres (half extents 0.30, 0.25, 0.30 below 0.5), and the first cell a ray meets has the nearer centre
  on every axis where the two cells differ. Entered and not entered bodies are one class, so they sort together.
- Fallback: the flat drawing of R03-G17-04 stays opaque. Elbows are hidden, the hue turn and the entered state are not
  shown by glass; roles and shapes remain and `fallbackReason` tells why.
- Branches: A lifts (four Swift files, API +2, both READMEs, T2 … T5), B adopts (T6). Color Vaults' five stills, parity
  and digest prove the shared drawing unchanged on A.
- Alternatives: opaque bodies (hue turn hidden); two opacities (the state would depend on the background); dithering
  (noise in stills, no clean composite check); a cut-away body (changes the R03-G17-04 mesh).

## Analyze additions (2026-12-26)

The model was rerun: 9 "reproduced yes", prediction digest unchanged, 14.9 s; no number above changed. The amendments
are listed at the end of tasks.md (A1 … A30). New facts, read or computed at analyze:

- `Mesh.tube` caps have uv.y 0.5 and 0.5 ± 0.5; `VertexCode.cappedTube` writes 0 on the first cap and 1 on the second
  and refuses a wrong vertex count (reason "tube"), the same count that `.knots(beam:)` checks.
- Re-marked beam copies at the rules maximum: m ≤ 2 + 8 · 9 = 74 points, (74 + 2) · 11 = 836 vertices per beam at row 0,
  3,344 for four beams, 107,008 bytes.
- The ten callers of `LitPartDrawing` named in contracts/translucent.md are the ten found by grep; seven of them switch
  the depth mask in their uniforms closure.
- `static func levelled(_:luminance:)` with the bare call `luminance(colour)` fails to compile ("cannot call value of
  non-function type 'Double'"); `LitShading.luminance(colour)` compiles.
- The contract's public lines beside the committed sources: 424 declarations (302 + 122), 0 undocumented.
- `ci.yml` at `ca378e829`: group f is `ColorVaults`, e `PendulumTimeglass`; group a's filter is unchanged.
