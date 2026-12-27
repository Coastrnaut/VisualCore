# Contract: R03-G22-05 — Moire Observatory GLSL, uniforms, lit drawing, effects and flash budget

Files, agent C: `MoireObservatoryShaders.swift` and `MoireObservatoryLitDrawing.swift`; tests, agent D.

**Implemented** in `dcacf5ed5`; Swift and shaders compiled for iOS 27.2 (`sim-build-27-x`, `sim-27-look-x-r2`,
2026-12-27). GLSL ES 3.00 bodies without a `#version` line, no `vc_` definition (row `mo-no-vc-copy`), no `dFdx`,
`dFdy` or `fwidth` (row `mo-no-derivatives`), every constant interpolated from `MoireShading` through `GLSLLiteral`.
Internal `enum MoireObservatoryShaders`.

## Programs and uniform vectors

`#define MO_PROGRAM <n>` selects one `main`. Vectors are the declared uniforms without `u_mvp`: 7 shared ones (`u_eye`
and the six light uniforms `u_key`, `u_keyI`, `u_sky`, `u_ground`, `u_specPow`, `u_specI`) and the list below. The limit
is 32. The model counts the same lists. No own uniform may take a shared name: the sky's half sizes are therefore
`u_grid`, because `u_sky` is already the ambient colour (`vec3`) of `LitProgramUniforms`.

| n | Program | Vertex stage | Own uniforms | Vectors |
|---|---|---|---|---|
| 0 | board | shared `LitProgramUniforms.vertex` | `u_grid`, `u_caps`, `u_window`, `u_light`, `u_mix`, `u_lower[4]`, `u_upper[4]` | 20 |
| 1 | frame | shared | `u_caps` | 8 |
| 2 | marks | `mo_vertex` | `u_view`, `u_grid`, `u_caps`, `u_light` | 11 |
| 3 | field | shared | `u_caps` | 8 |
| 4 | dial | `mo_vertex` | `u_centres`, `u_ring`, `u_chosen`, `u_caps`, `u_colour` | 12 |
| 5 | stars | `mo_vertex` | `u_view`, `u_grid`, `u_sizes`, `u_levels`, `u_shares`, `u_light`, `u_strayColour` | 14 |
| 6 | tally | shared | `u_caps` | 8 |
| 7 | verdict | `mo_vertex` | `u_levels`, `u_centre`, `u_light` | 10 |
| 8 | grating (translucent) | `mo_vertex` | `u_view`, `u_grid`, `u_normal`, `u_motion`, `u_line`, `u_levels`, `u_wave`, `u_colour` | 15 |
| 9 | backdrop | `RadialBackdropFrame.vertexSource` | `u_centre`, `u_halfDiagonal`, `u_inner`, `u_outer`, `u_radial` | 5 |

The largest is the board with 20. `PROBE uniform-vectors <program> <count>` prints what the driver reports; it may be
lower, never higher.

| Name | Type | Value |
|---|---|---|
| `u_view` | `vec4` | half width and half height in pixels, focal length in pixels, short side in pixels |
| `u_grid` (board) | `vec4` | (W − 1) ÷ 2, (H − 1) ÷ 2, layer count n, unused |
| `u_grid` (marks) | `vec4` | the same two, linePixels, ringLimit |
| `u_grid` (stars) | `vec4` | the same two, capShare, linePixels |
| `u_grid` (grating) | `vec4` | the same two, longer side max(W, H), coded 0/1 |
| `u_caps` (board) | `vec4` | boardAlbedo, boardCap, skyCap, coded |
| `u_caps` (frame) | `vec4` | lampAlbedo, frameCap, unused, unused |
| `u_caps` (marks) | `vec4` | skyCap, ringCore, redCore, coded |
| `u_caps` (field) | `vec4` | boardCap, postCap, n, coded |
| `u_caps` (dial) | `vec4` | consoleCap, sectorLow, raisedTint, coded |
| `u_caps` (tally) | `vec4` | consoleCap, sectorLow, coded, unused |
| `u_window` | `vec4` | windowInner, windowOuter, fringeVeil, fringePower |
| `u_light` (board) | `vec3` | `levelled`(star light, fringeLevel · fringeGlow) |
| `u_light` (marks) | `vec3` | the star light |
| `u_light` (stars, verdict) | `vec3` | the star light |
| `u_mix` | `float` | q of a change; 1 at rest |
| `u_lower`, `u_upper` | `vec4[4]` | per layer a, b, o, p of the lower and the upper setting; at rest both the drawn one; (0, 0, 0, 1) past n |
| `u_centres` | `vec4` | centre of the rotation and of the offset dial, x and y |
| `u_ring` | `vec4` | P, inward factor toothInner ÷ dialInner, the edge radius 0.32 P, unused |
| `u_chosen` | `vec4` | code of the raised rotation sector, code of the raised offset sector, locked 0/1, unused |
| `u_colour` | `vec3` | the layer's colour |
| `u_sizes` | `vec4` | capLimit, capSmall, starOuter, capRadius |
| `u_levels` (stars) | `vec4` | starLevel · breath, strayLevel, faultCap, mastCap |
| `u_shares` | `vec2` | share of codes 0 … 3 (always 1), share of codes 4 … 7 |
| `u_strayColour` | `vec3` | tint(frosted, layer 0, strayTint) |
| `u_levels` (verdict) | `vec4` | kind (1 rods, 2 round hoop, 3 four-cornered hoop), rodLevel or skyCap, share, hoopCore |
| `u_centre` (verdict) | `vec3` | the hoop's centre |
| `u_normal` | `vec4` | a, b, \|n\|, tag weight 0/1 |
| `u_motion` | `vec4` | cos and sin of the turn, slide, weight of the grating |
| `u_line` | `vec4` | linePixels, lineLimit, fadeFloor, barAlpha |
| `u_levels` (grating) | `vec4` | barLevel, ballLevel, skyCap, ballPixels |
| `u_wave` | `vec4` | w = shimmerAmplitude · shimmer, shimmerLength, beat, period |

Arrays are padded with `UniformArrayPadding`. The focal length is height ÷ 2 ÷ tan(fov ÷ 2) of the drawn camera.

**Block B7** (internal members of `MoireObservatoryShaders`; type-checked at the analyze step, 2026-12-27; every public
line gets its own `///`):

```swift
static let programOrder: [Int]                   // [9, 0, 1, 2, 3, 4, 5, 6, 7, 8]
static let backdropProgram: Int                  // 9
static let backdropMesh: Mesh                    // Mesh.screenQuad
static func programSource(classIndex: Int) -> LitProgramSource
// setBeat: u_wave and the stars' u_levels. setState: u_view, u_grid of board and grating, u_mix, u_lower, u_upper,
// u_centres, u_chosen, u_shares, u_normal, u_motion, u_centre. setLook: the light and every other uniform.
@MainActor
static func setLook(_ program: ShaderProgram, look: MoireLook, levels: MoireLevels, palette: MoirePalette,
                    variety: MoireVariety, state: MoirePartState)
@MainActor
static func setState(_ program: ShaderProgram, state: MoirePartState, view: MoireView)
@MainActor
static func setBeat(_ program: ShaderProgram, look: MoireLook, levels: MoireLevels, variety: MoireVariety,
                    state: MoirePartState, beat: Int)
@MainActor
static func setBackdrop(_ program: ShaderProgram, look: MoireLook, palette: MoirePalette, increasedContrast: Bool,
                        centre: SIMD2<Float>, halfDiagonal: Float)
```

## Pixel size in the vertex stage

```glsl
// World units of one pixel across the unit direction n of a plane z = const, at world position p.
highp float mo_unitsPerPixel(vec3 p, vec2 n) {
    vec4 c = u_mvp * vec4(p, 1.0);
    vec2 q = c.xy / c.w;
    vec2 jx = (vec2(u_mvp[0][0], u_mvp[0][1]) - q * u_mvp[0][3]) / c.w * u_view.xy;
    vec2 jy = (vec2(u_mvp[1][0], u_mvp[1][1]) - q * u_mvp[1][3]) / c.w * u_view.xy;
    float det = jx.x * jy.y - jy.x * jx.y;
    return length(vec2(n.x * jy.y - n.y * jx.y, n.y * jx.x - n.x * jy.x)) / max(abs(det), 1e-9);
}
```

Caps, masts and rings use the plain pixel size w ÷ focal length at their centre, with w = (`u_mvp` · centre).w. Along a
bar the interpolated g is good enough: the mean of its two ends differs from g at the middle by less than 0.005 % over
909 bars (M).

## Vertex rules (`mo_vertex`)

Attributes and varyings match `LitProgramUniforms.vertex`; the grating adds `out vec4 v_line`. `round` is written as
floor(x + 0.5). At rest every rule is a pure widening; the CPU twin repeats each.

- **marks.** centre = round(p.xy + `u_grid`.xy) − `u_grid`.xy. outer = 0.38 (code 0) or 0.40 (code 1). width = max(outer
  − 0.30, min(ringLimit, linePixels · pixel)). A vertex inside the edge radius (0.34 for a ring, 0.306 for a frame)
  moves to centre + (p.xy − centre) · (outer − width) ÷ 0.30.
- **dial.** Only code = `u_chosen`.y, and only vertices nearer than 0.32 P to the offset centre: p.xy = centre + (p.xy −
  centre) · 0.14 ÷ 0.24. Height stays.
- **stars.** centre as for marks; pixel at (centre, p.z). A mast scales by max(1, linePixels · pixel ÷ 2 ÷ 0.035). A cap
  scales by max(1, f · min(capLimit, capShare · short side · pixel) ÷ r) with f = 1, r = 0.26 for a star and f = 0.75,
  r = 0.13 (ball) or 0.13 √2 (cube). Then every star of codes 4 … 7 scales by `u_shares`.y. Depth stays.
- **verdict.** A hoop scales about `u_centre`.xy by the share; rods do not change their size.
- **grating.** With s = p.xy + `u_grid`.xy, unit normal m = (a, b) ÷ |n|, along t = (−m.y, m.x):
  1. bar: i = round(a s.x + b s.y); d₀ = (a s.x + b s.y − i) ÷ |n|; middle c = p.xy − d₀ m. ball: c = round(s) −
     `u_grid`.xy. tag: position as compiled, no motion.
  2. motion: c′ = R(turn) · (c + slide · m), m′ = R(turn) · m.
  3. g = `mo_unitsPerPixel`(c′ on the bar's middle plane, m′); a ball uses the same g as a bar through it.
  4. bar: d = max(0.09, min(lineLimit, linePixels · g)); position c′ + sign(d₀) · (d + g) ÷ 2 · m′; `v_line` =
     (sign(d₀) · (d + g) ÷ 2, 0, g, place), place = dot(c, t) ÷ longer side.
  5. ball: r = max(0.07, min(0.15, 0.9 g)); position c′ + R(turn) · (p.xy − c) · (r + g ÷ 2) ÷ (0.07 · 0.84), z on the
     front plane of its bars (0.84 = `ballInset`, look.md §The CPU twin: the outline of the mesh then holds the whole
     disc); `v_line` = (offset from c′, g, place).

Side faces of a bar's box lie at ± (d + g) ÷ 2, where the edge opacity is 0, so they draw nothing. A ball becomes a flat
disc, its rear half turns away and is culled. The lines a x + b y = whole number lie at least 0.447 apart and compiled
vertices are 0.045 from theirs, so `round` in step 1 always finds the vertex's own bar. Bars stand at least 0.894 apart
(period 2 or more) and half a strip is at most 0.272 at 256 px (M), so strips of one layer do not touch.

## Fragment functions (`mo_` prefix)

Header: `precision highp float;` in both stages, then `vc/lighting`, `lamp`, `glass`, `level`, `wave`, `radial`, `code`,
`fit`, `color`. `mo_vertex` gets its own `#define MO_PROGRAM` and `vc/code`, and is expanded with
`LitProgramSource.expandIncludes`, because `LitProgramSource.table` expands fragments only. A function that reads a
uniform stands inside an `#if` over the programs that declare it.

```glsl
#if MO_PROGRAM == 0
float mo_product(vec4 layers[4], vec2 s, int n) {
    float f = 1.0;
    for (int k = 0; k < 4; k++) {
        if (k < n) {
            float phase = fract((dot(layers[k].xy, s) + layers[k].z) / layers[k].w);
            f *= 0.5 + 0.5 * cos(MO_TAU * phase);
        }
    }
    return f;
}
float mo_fringe(vec4 layers[4], vec2 s, int n) {
    vec2 q = floor(s + 0.5);
    float window = 1.0 - smoothstep(u_window.x, u_window.y, distance(s, q));
    float clue = window > 0.0 ? pow(mo_product(layers, q, n), u_window.w) * window : 0.0;
    return u_window.z * mo_product(layers, s, n) + (1.0 - u_window.z) * clue;
}
#endif
#if MO_PROGRAM == 8
float mo_edge(float halfWidth, float s, float g) { return clamp(0.5 + (halfWidth - s) / g, 0.0, 1.0); }
#endif
```

`main` per program computes the base terms with `vc_litBase` and `vc_litSpecular`, picks the class by code, applies the
row of the spec's surface table with R1 and R2, and writes `vec4(vc_srgbEncode(vc_fitLuminance(colour)), 1.0)`.

- **board**: code 0 on the front face (world z above −1e-6 and the normal's z above 0.5) and with |x| ≤ `u_grid`.x + 0.5
  and |y| ≤ `u_grid`.y + 0.5 adds `u_light` · (`(1 − u_mix) · fringe(lower) + u_mix · fringe(upper)`) and caps at
  skyCap; elsewhere the board has its own light alone. At rest `u_mix` is 1 and the lower term is skipped, so a resting
  frame costs 8 cosines.
- **field**: cap boardCap + (postCap − boardCap) · (code ÷ n)².
- **grating**: bar: opacity = barAlpha · weight · fade · `mo_edge`(d ÷ 2, |v_line.x|, g), with d and fade from g again;
  ball: opacity = barAlpha · weight · `mo_edge`(r, |v_line.xy|, g), without the fade. Colour `vc_litLevelled`(colour,
  barLevel · shine or ballLevel), shine = `vc_travellingGain`(1 ÷ (1 + w), w, shimmerLength, 0, place, beat, period).
  Output (encoded · opacity, opacity). A tag is lit, opaque, times its tag weight.
- **verdict** (share 1 at rest and when `sameVerdict`): rods `vc_litLevelled`(light, rodLevel · share); hoops the lamp
  row with the cap skyCap · share.
- **stars** of codes 4 … 7 multiply level or cap by `u_shares`.y.

## Lit drawing

`@MainActor public final class MoireObservatoryLitDrawing: LitPartRenderScene`, in the form of
`PendulumTimeglassLitDrawing`.

| Member | Rule |
|---|---|
| `init(level:setting:look:palette:variety:reduceFlashing:)` | compiles the first snapshot through `MoireSceneCache`; throws its error |
| `camera: OrbitCamera?` | the camera of every frame; nil (the default) is the authored camera for the view's aspect (look.md §The CPU twin). Never reaches the flat fallback |
| `update(_ setting:)` | a cut; a refusal sets `sceneReason` and keeps the picture |
| `setChange(from:to:frame:length:)` | a frame of an edit; `length` nil takes the look's; cuts to `to` when `MoireChange` or its frame is nil (also N = 0 or a length outside 18 … 60), the two snapshots differ in tier or detail row, or Reduce Motion is on. A setting the cache refuses, at either end, sets `sceneReason` and keeps the picture |
| `setLook(_:)`, `setBeat(_:)`, `setReduceMotion(_:)`, `setReduceFlashing(_:)`, `setIncreasedContrast(_:)` | store inputs; no GL call. `setLook` with another tier and `setReduceMotion(true)` end a running change on its `to` |
| `releaseGPU()` | memory warning |
| `codeReason`, `sceneReason`, `fallbackReason` | why a part is uncoded, a picture was kept, the flat drawing is on |
| `effectScene(…)`, `glow(of:)` | the wrapped scene for `EffectScene.glowWrapped`, the tier's `GlowSetting` |
| `useSettledPartsForTesting(_:)` | tests only (`#if DEBUG \|\| VISUALCORE_AUTOMATION`): dials, field and tally from a given setting (R4) |
| `refuseCodesForTesting(_:)`, `codings` | tests only, same flag: the next hand-over codes no such part; internal: coded copies made so far |
| `unlitDrawing()` | the flat drawing of the `to` snapshot, with its own camera (no aspect): a view narrower than high is framed closer and may be cut at the sides |

**Block B8** (signatures of the lit drawing; type-checked at the analyze step, 2026-12-27; every public line gets its
own `///`):

```swift
public init(level: MoireObservatoryLevel, setting: MoireSetting, look: MoireLook, palette: MoirePalette,
            variety: MoireVariety, reduceFlashing: Bool = false) throws(MoireObservatorySceneError)
public var camera: OrbitCamera?
public func update(_ setting: MoireSetting)
public func setChange(from: MoireSetting, to: MoireSetting, frame: Int, length: Int? = nil)
public func setLook(_ look: MoireLook)
public func setBeat(_ frameIndex: Int)
public func setReduceMotion(_ on: Bool)
public func setReduceFlashing(_ on: Bool)
public func setIncreasedContrast(_ on: Bool)
public func releaseGPU()
public private(set) var codeReason: String?
public private(set) var sceneReason: String?                                 // fallbackReason is the protocol's
public var litLifecycle: any LitLifecycleControl<MoireObservatoryGeometryDrawing> { get }
public var litContent: MoireSceneSnapshot? { get }                           // the `to` snapshot
public func unlitDrawing() -> MoireObservatoryGeometryDrawing?
public func drawLit(_ context: RenderContext, content: MoireSceneSnapshot) throws
public static func effectScene(level: MoireObservatoryLevel, setting: MoireSetting, look: MoireLook,
                               palette: MoirePalette, variety: MoireVariety,
                               reduceFlashing: Bool) throws(MoireObservatorySceneError) -> EffectScene
public static func glow(of look: MoireLook) -> GlowSetting?                  // in `extension …: GlowLitScene`
var codings: Int { get }                                                     // internal: coded copies made so far
#if DEBUG || VISUALCORE_AUTOMATION
func useSettledPartsForTesting(_ setting: MoireSetting?)                     // nil: the real ones again
func refuseCodesForTesting(_ kind: MoirePartKind?)                           // the next hand-over codes no such part
#endif
```

**As implemented (2026-12-27).** A stars or verdict part whose share is below `leastShare` is moved outside the clip
volume. `mo_fringe` raises max(product, 0), which changes no value and keeps `pow` defined. An uncoded stars part has
cap share and line width 0. The verdict's share stands in `u_levels`, so `setLook` writes it.

`MoireDrawKey`: kind or nil for the backdrop, index, side (0 single or upper, 1 lower). During a change the parts are:
every part of the new setting's snapshot, except that stars, verdict and grating k come from the upper setting on side 0
and from the lower one on side 1. Lower stars hold only the stars that the upper setting lacks; with `sameVerdict` there
is no lower verdict part and the upper one has share 1. At p = 1 the drawing hands over the new snapshot alone, with
every uniform neutral. Draw calls: at most 16 at rest, 19 in a change.

`parts.translucentClasses = MoireProgram.translucent`; the drawing sets no blend and no cull state itself, and of the
depth state only the mask: off for the backdrop, on for every part (as `PendulumTimeglassLitDrawing`).

An edit retires at most nine renderers (grating twice, dial, field, stars twice, tally, verdict twice; E); the shared
limit is 16. So about every second edit rebuilds all parts once. R03-G22-06 measures that cost.

## Effects and flash budget

| Tier | Glow (threshold, knee, intensity, radius, quality) | Band gain at 1,024 px, five stills (M) |
|---|---|---|
| 0 | 0.55, 0.5, 1.0, 8, half | 0.0364 … 0.0498 |
| 1 | 0.55, 0.5, 0.9, 6, half | 0.0315 … 0.0429 |
| 2 | 0.55, 0.5, 0.8, 4, quarter | 0.0214 … 0.0371 |
| 3 | none | 0 |

Reduce Flashing keeps 0.500 of the gain. At 256 px tier 0 gives only 0.0038 … 0.0200, so the band is judged at 1,024
px. The soft start 0.275 lets a star give 28.1 % of its light to the blur, a stray 4.6 %, a rod 0.2 %.

| Series at 128 × 128, 8 × 8 regions (M) | Largest region change | Most flashes in 60 frames |
|---|---|---|
| mo-001's edit to and fro, N = 22, 0 … 3 resting frames | 0.1281 | 1 |
| the eight edits with the largest change | 0.1625 … 0.2422 | 2 |
| cuts between two settings every 10 frames | the same | 3 |
| cuts every 8, 6 frames | the same | 4, 5 |
| mo-061's target over its beat of 237 frames | 0.0108 | 0 |

## Simulator tests (agent D)

`MoireObservatoryLookParityTests` (5):

1. `surfacesMatchTheTwin`: 31 grids of 64 × 64 within 2/255: 24 classes, edge opacity, fringe, five backdrops. The grids
   of sky, star and backdrop run all five palettes in bands.
2. `verticesMatchTheTwin`: marks, tooth, mast, three caps, bar, ball, and one turned and one slid grating, within 0.5 px
   at 256 × 256 (mo-082, where the rules widen) and 1,024 × 1,024: the pixels that differ divided by the outline's
   pixels, and none of them farther than one pixel from the twin's outline (amended 2026-12-27; the first form compared
   the centres of area, which one flipped pixel of a piece in far-apart islands moves by 0.9 px).
3. `uniformVectorsFit`: at most 32 per program; prints the counts.
4. `compositeMatchesTheTwin`: mo-041's target through the drawing's own route, gratings blended, within 2/255. Amended
2026-12-27: pixels at
   the twin's outlines are set aside and may differ on at most 1 % of all pixels, and at most 4 settled pixels may
   exceed the limit; measured 4 at outlines and 1 settled of 59,207, the others within 1/255.
5. `lineStaysCalm`: a grating at 0.55 px, 16 shifts of 1/16 px, summed encoded light within 12 % (SC-003).

`MoireObservatoryLitSafetyTests` (9): `editsDoNotFlash` (mo-001 with a given N of 22, its own pace gives 23; 180 frames
built from the 23 distinct ones,
every 60-frame window; prints the largest change, at least 0.1), `beatDoesNotFlash` (mo-061, every 6th frame of one
period, windows of 10 samples), `cutsTenFramesApart` (at most 3), `reduceFlashingHalves` (0.3 … 0.7),
`reduceMotionHolds` (two frames byte-equal; a change cuts to its `to`, also for a tier step), `changesAreMirrored` (one
turn, one slide, three frames each, byte-equal with R4's seam), `brokenShaderFallsBack`, `badInputKeepsThePicture` (a
refused setting, also as an end of a change), `nothingLeaks` (loss, resize, memory warning, teardown: 0 objects).

`MoireObservatoryLitStillTests` (5): `fiveStills` (write switch), `starsAreFoundOnScreen` (visibility rule on the five
targets, mo-082's target and mo-004's start), `glowBand` (1,024 px, tiers 0 and 3, band at least 0.02 and below 0.005),
`drawnChecks` (the scenes of spec §GL-still acceptance that are not stored), `tiersKeepEveryClue` (mo-081 at tier 3 and
with increased contrast).

At 1,024 px each host is destroyed before the next one is made; coverage masks take 1 byte per pixel.
