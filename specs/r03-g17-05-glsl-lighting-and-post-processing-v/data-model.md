# Data model: R03-G17-05 — Photon Orchard look

All entities are implemented (contracts/look.md, contracts/level.md); counts come from the g1705 model (research).

| Entity | Fields | Rules |
|---|---|---|
| `LitShading.levelled` (shared, new) | colour, luminance → linear RGB | `colour / Y(colour) * luminance`, `.zero` for Y ≤ 0, pure, O(1); GPU twin `vc_litLevelled` (`vc/level.glsl`, guard max(Y, 1e-5)) within 2/255 after the fit for Y ≥ 1e-3; bit-identical to Color Vaults' inline pool (`VaultShading.swift:97` … `:101`) |
| `OrchardLook` | tier, light (`LitLight`), lanternTint, prismTint, prismAlpha, warnTint, fruitCore, crownCore, beamCore, pointerCore, badgeCore, tailLevel, filmMin, filmMax, filmIndex, filmShare, pulseLength, pulseAmplitude, rhythmAmplitude, beatPeriod (Int), backdrops (5 `RadialGradient`, palette order), glow (`GlowSetting?`) | ranges and refusal order of research D9; refusals `OrchardLookError` (`r3-g17.look`), first failure named; filmMin < filmMax; pulse + rhythm amplitude ≤ 0.8; beatPeriod 60 … 720; every backdrop channel ≤ 0.05; glow soft start above 0.25; tailLevel ≤ 0.5; prismAlpha 0.35 … 0.6 |
| `OrchardLookTable` | looks[4] | tiers 0 … 3 in order; film share 0.50/0.50/0.35/0, pulse 0.25/0.25/0.15/0, rhythm 0.10/0.10/0.08/0.08, glow 1.1/0.9/0.8 intensity, none at tier 3; light, tints, cores, backdrops equal on every tier; `digest` = SHA-256 of 6 `LookEncoding` lines (model `a0113e2c…044b` at the proposed values; pinned by the RECORD rule), equal on the host and iOS 27.2 (iOS 26.5 at X-R03-G17) |
| `OrchardPalette` | dawn, verdant, prism, dusk, aurora | `init(name:)` gives prism for an unknown name; index = encoding order = `varietySpec` order (PhotonOrchardCompiler.swift:1305 … 1317) |
| `OrchardVariety` | fruitGlow, glassSheen, beamPulse | 0.8 … 1.2, 0.85 … 1.15, 0.9 … 1.1 (refusals `variety.*`); `.neutral` (1, 1, 1); `init(entry:)` never throws; effects: fruit and crown levels × fruitGlow (0.56 … 0.84), film share × glassSheen (≤ 1), pulse length × beamPulse (0.45 … 0.55) |
| `OrchardPartClass` | ground, foliage, lantern, badge, prismLit, prismDark, pointerTurn, pointerPinned, crystalRipe, crystalDark, warn, crownHeld, crownBlaze, beam, backdrop | classes of spec §Classes; class by kind, code and state uniforms (`OrchardShading.partClass`); a code at or past its count → the part's non-emitting case (lantern hue 0 unlit, warn for fruits and flares, prism body) |
| `OrchardProgram` | ground 0, foliage 1, emitters 2, prism 3, fruits 4, beam 5, flares 6, backdrop 7, pointers 8 | one GLSL program per case (`PO_PROGRAM`); backdrop drawn first, prism (translucent) last |
| `OrchardPartCodes` | `scale` 16, `runs`, `coded` | runs by merge order and exact vertex counts at the snapshot's detail row (research D1); total ≠ vertex count → `.codes(part:)`; ground and foliage as compiled; beam parts carry no code but get their caps re-marked by `VertexCode.cappedTube` (uv.y 0 and 1), or uv.y 1 everywhere with `.knots(beam:)` when the vertex count is wrong; 200 scenes: 579,504 coded vertices at row 0, 0 mismatches |
| `OrchardBeamKnots` | knots[≤ 8] (`SIMD4`: s_in, s_out, unreduced step entering, shift), beam (`SIMD4`: h_0, bends, s_L, arrives) | from the record's bends and the beam part's uv.y at ring 1 + j(K + 1) and 1 + j(K + 1) + K (research D4); count ≠ (m + 2)(n + 1) → `.knots(beam:)`, then `.failed(hue:)` = no knots, beam (h_0, 0, 0, 0), drawn with uv.y 1 (the end of a lost beam, ≤ 0.25); s_in < s_out and s_L < 1 on rows 0 … 3 (model); padded to 8 knots |
| `OrchardStateUniforms` | emitters[4] (hue), fruits[6] (`SIMD2`: target, state 0/1/2), crowns[6] (`SIMD2`: target, 0/2), prisms[8] (`SIMD4`: entered, pinned, shift, centre y), beams[≤ 4] (`OrchardBeamKnots`), knotReason, solved, counts (emitters, fruits, crowns, prisms), palette, variety | from the snapshot's records and judgement and the drawing's palette and variety only; arrays flattened and padded with `UniformArrayPadding.padded(_:count:)` to the rules maxima; uploaded by `ShaderProgram.setIfPresent(_:vec4Floats:)`, `(_:vec2Floats:)`, `(_:floats:)` (ShaderProgram.swift:179, :189) |
| `OrchardShading` | constants (steel, frosted, red, soil, leaf, albedo, lampAlbedo, cap, metalCap, glassCap, darkGlassCap, rimPower, rimIntensity, glowThreshold, filmEdgePower; each a public static, `constants` as `[LookConstant]`); `bodyHeight` 0.50 (not encoded); `filmHeight(y:centreY:)`, `hue(step:)`, `crystal`, `crown`, `beamGain`, `warnColour(look:)`, `opacity`, `colour(...)` with the film height 0 … 1 for the prism classes, `backdrop(q:palette:look:)`, `partClass(kind:index:code:states:coded:)`; the fade is `OrchardBeamKnots.fade(at:tailLevel:)` | Double twin of the GLSL, term by term (`LitShading.base`, `specular`, `lamp`, `levelled`, `capLuminance`, `GlassShading`, `HueWheel.z12`, `TravellingWave.gain`, `RadialGradient`); colours fitted to ≤ 1 before encoding |
| `OrchardLitKey` (iOS, internal) | kind (`PhotonPartKind?`, nil for the backdrop quad), index (prism or beam index, else 0), pointer (Bool: a prism's pointer part) | key of `LitPartDrawing` and `CodedPartCache` (the cache only with pointer false); `OrchardLitKey.backdrop` = (nil, 0, false) |
| `PhotonOrchardLitDrawing` (iOS, `@MainActor`) | level, cache (`PhotonSceneCache`), setting, snapshot, look, palette, variety, states, coded parts (`CodedPartCache<OrchardLitKey>`), uncoded keys (per part, so one refused prism leaves the others' pointers alone), beat, reduceMotion, reduceFlashing, `codeReason`, `sceneReason`; `fallbackReason` from the shared `LitPartRenderScene` extension | GL objects owned by its context, made, used and released on the main actor with the context current; released on teardown, memory warning and context loss; falls back to `PhotonOrchardGeometryDrawing`; the static `glow(of:)` of `GlowLitScene` |

Translucent bodies: `LitPartDrawing.translucentClasses` = [3] (shared, contracts/translucent.md); the prism parts' order
is `SphereFraming.farToNear` of the prisms' cell centres (from the level's size) from the eye (research D15).

State transitions:

- A turn (new setting) → `PhotonSceneCache.snapshot(setting:tier:)` → `CodedPartCache.code` recodes only parts whose
  mesh changed (the turned prism's part, the flares; a changed beam's caps are re-marked, its knots are uniforms) → new
  `OrchardStateUniforms` → uniforms only for the rest; the body order is derived again.
- A tier change (governor) → `look(tier:)` → a new snapshot at that detail row (all coded parts recoded once per row,
  knots re-derived from the row's elbow samples 8/6/4/2) and a new glow graph (`GlowLitScene.apply`).
- A frame → `setBeat(frameIndex)`, reduced modulo `beatPeriod` when drawn; Reduce Motion → beat 0 (the picture is
  still; the lost-beam fade and the knots are not animated); Reduce Flashing → glow intensity 0.55/0.45/0.40 plus the
  flash limit (by the wrapping effect scene).
- A program build or draw failure → flat fallback (terminal for the context); a code failure → `codeReason`, that part
  uncoded and the count uniform written 0 in its own draw; a knot failure (cannot fire) → that beam as the end of a
  lost beam in its emitter's hue (no sweep, tailLevel, ≤ 0.25), `codeReason`; a refused later snapshot →
  `sceneReason`, previous picture kept.
- Unripe → solved (the last turn that ripens every fruit): crowns change from held (capped 0.25) to blazing; the
  flares part is recoded (its crown count can change), the rest only takes uniforms.

Validation rules come from the spec (FR-R03G1705-011) and research D9; impossible states (spec §Impossible states)
each have a test named in tasks.md.
