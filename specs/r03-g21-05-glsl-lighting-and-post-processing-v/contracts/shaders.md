# Contract: R03-G21-05 — Phase Garden GLSL, uniforms, effects and flash budget

Files: `PhaseGardenShaders.swift` and `PhaseGardenLitDrawing.swift`.

**Proposed**; no GLSL here has been compiled. Row `sim-build-27-x` compiles the Swift, row `sim-27-look-x` is the
first shader compile. GLSL ES 3.00 bodies without a `#version` line, no `vc_` definition, every constant interpolated
from `BloomShading` through `GLSLLiteral`. Internal `enum PhaseGardenShaders`.

## Programs and uniform vectors

`#define PG_PROGRAM <n>` selects one `main`. Vectors are the declared uniforms without `u_mvp`: 7 shared (`u_eye`, six
light uniforms) and the list below. The limit is 32. The model counts the same lists.

| n | Program | Vertex stage | Own uniforms | Vectors |
|---|---|---|---|---|
| 0 | ground | shared `LitProgramUniforms.vertex` | `u_light`, `u_bed`, `u_rings`, `u_fade` | 11 |
| 1 | loop | shared | `u_palette[4]`, `u_cores`, `u_slots[2]`, `u_dial`, `u_wave`, `u_albedo` | 17 |
| 2 | pollen | shared | `u_palette[5]`, `u_source[3]`, `u_released`, `u_pollen` | 17 |
| 3 | plant | `pg_vertex` | `u_colour`, `u_plant`, `u_spent[2]`, `u_rise[2]` | 13 |
| 4 | corolla | `pg_vertex` | `u_colour`, `u_hue`, `u_corolla` | 10 |
| 5 | petals (translucent) | `pg_vertex` | `u_colour`, `u_hue`, `u_share[3]`, `u_rise[3]`, `u_glass`, `u_film`, `u_head` | 18 |
| 6 | trail | shared | `u_colour`, `u_light`, `u_night`, `u_ghost`, `u_bead`, `u_wave`, `u_stack` | 14 |
| 7 | cursor | `pg_vertex` | `u_cursor`, `u_pointer` | 9 |
| 8 | verdict | shared | `u_light`, `u_verdict`, `u_frame` | 10 |
| 9 | backdrop | `RadialBackdropFrame.vertexSource` | `u_centre`, `u_halfDiagonal`, `u_inner`, `u_outer`, `u_radial` | 5 |

The largest is petals with 18. `PROBE uniform-vectors <program> <count>` prints what the driver reports; it may be
lower, never higher.

| Name | Type | Value |
|---|---|---|
| `u_light`, `u_night` | `vec3` | the pollen light; the backdrop's inner colour |
| `u_bed` | `vec4` | bedAlbedo, bedCore, mandalaShare, scallop |
| `u_rings` | `vec4` | flower count n, τ, lineSharp, ghostLife |
| `u_fade` | `vec2` | ghostCurve, ghostFloor |
| `u_palette` | `vec4[4]` or `[5]` | linear stops 0 … 3, and the pollen light; w unused |
| `u_cores` | `vec4` | calmCore, gustCore, dimLevel, steelCore |
| `u_slots` | `vec4[2]` | per slot 0 calm or k + 1 |
| `u_dial` | `vec4` | L (−1 for an uncoded loop), slot of a, slot of b, p |
| `u_wave` (loop) | `vec4` | slotGain, pulseAmplitude, beat, period |
| `u_albedo` | `float` | steelAlbedo |
| `u_source` | `vec4[3]` | source flower of links 0 … 11 |
| `u_released` | `vec4` | ρ of flowers 0 … 3 (0 for an uncoded pollen part) |
| `u_pollen` | `vec4` | arcTint, arcCore, nudgeCore, releaseGain |
| `u_colour` | `vec3`; `vec4` in plant | flower k's colour; w 1 coded, 0 uncoded |
| `u_plant` | `vec3` | stemCore, dimLevel, spentCore |
| `u_spent`, `u_rise` (plant) | `vec4[2]` | u_i; the height scale of pip i |
| `u_hue` | `vec3` | m_k = tint(c_k, ash, ashShare · A) |
| `u_corolla` | `vec4` | corollaCore, o, β, level |
| `u_share`, `u_rise` (petals) | `vec4[3]` | share_j; the height scale of petal j |
| `u_glass` | `vec4` | petalTint, petalCore, petalAlpha, β |
| `u_film` | `vec4` | filmMin, filmMax, filmIndex, filmShare · (1 − A) |
| `u_head` | `vec2` | period P, level |
| `u_ghost` | `vec4` | ghostLife, ghostCurve, ghostFloor, ghostTrail |
| `u_bead` | `vec4` | pastTint, futureTint, trailShare, trailCore |
| `u_wave` (trail) | `vec4` | pulseLength, pulseAmplitude, beat, period |
| `u_stack` | `vec3` | τ, horizon H, presentLevel · breath |
| `u_cursor` | `vec3` | dimLevel, radius shift 0.40 p, coded 0/1 |
| `u_pointer` | `vec2` | the pointer's shift in x and z |
| `u_verdict` | `vec4` | 1 synced or 2 wilt, y, h, coded 0/1 |
| `u_frame` | `vec4` | syncCore, syncGain, holdLevel, dimLevel |

`level` is bloomLevel · petalGlow · breath. `breath` is one number a frame, computed by the twin's function. Wind and
trail pulse depend on the slot or the tick and are computed in the fragment.

## Vertex stage `pg_vertex` (programs 3, 4, 5, 7)

Attributes and varyings match `LitProgramUniforms.vertex`; the text goes through
`LitProgramSource.expandIncludes(_:named:)`, because the shared table expands the fragment only. `code` is
`vc_vertexCode(a_uv.x, 64)`; the shared function takes an `int` scale, and GLSL ES converts nothing by itself. The
macros `PG_…` are interpolated from the public constants of `BloomShading`.

```glsl
#if PG_PROGRAM == 3
    int i = clamp(code - 24, 0, 5);
    if (u_colour.w > 0.5 && code >= 24) {
        p.y = PG_PIP_BASE + (p.y - PG_PIP_BASE) * u_rise[i / 4][i % 4];
    }
#elif PG_PROGRAM == 4
    p.y = PG_HEAD_Y + (p.y - PG_HEAD_Y) * u_corolla.y;
#elif PG_PROGRAM == 5
    int j = clamp(code - 8, 0, 11);
    p.y = PG_HEAD_Y + (p.y - PG_HEAD_Y) * u_rise[j / 4][j % 4];
#else
    if (u_cursor.z > 0.5) {
        if (code == 0) { p.xz += normalize(p.xz) * u_cursor.y; } else { p.xz += u_pointer; }
    }
#endif
    // after gl_Position:
#if PG_PROGRAM == 4
    if (u_corolla.y <= 0.0) { gl_Position = vec4(2.0, 2.0, 2.0, 1.0); }
#endif
```

The cursor's ring has radius 2.40 − 0.03 or more, so `normalize` never sees a zero. At rest every scale is 1 and every
shift 0. y′ at scale 1 is 0.86 + (y − 0.86), at most one rounding from y. An index into an array uses a value clamped
to its length in both twins; a legal code never reaches the clamp.

## Fragment functions (`pg_` prefix)

Includes: `vc/lighting`, `lamp`, `glass`, `glassfilm`, `ghosttrail`, `wave`, `radial`, `code`, `fit`, `color`,
`level`.

```glsl
vec3 pg_dim(vec3 c, float core, vec3 base, vec3 spec) {
    return vc_capLuminance(vc_litLamp(c, PG_LAMP, base, spec, core), PG_CAP);
}
float pg_rosette(vec2 xz) {
    float u = (length(xz) - PG_TICK_ORIGIN) / PG_TICK_PITCH;
    if (u < -0.5) { return 0.0; }
    float x = u - u_bed.w * (1.0 - cos(u_rings.x * atan(xz.x, -xz.y))) * 0.5;
    float wave = max(0.5 + 0.5 * cos(PG_TWO_PI * x), 0.0);
    return pow(wave, u_rings.z) * vc_ghostWeight(abs(x - u_rings.y), u_rings.w, u_fade.x, u_fade.y, 1.0);
}
```

Class rules of the `main`s, repeated by the twin:

- **ground**: slate tinted toward the light by mandalaShare · line; bedAlbedo, bedCore, cap 0.07.
- **loop**: L < 0: calm, use 1. Code < 8: gust or calm by `u_slots`, use = 1 + (slotGain − 1) · ((1 − p)[code = slot
  a] + p[code = slot b]), wind by `vc_travellingGain`. 8 … 15 glyph; 16 frosted; 17 steel.
- **pollen**: even code arc of link code ÷ 2; odd code its beads with ρ of the source. Uncoded vertices have code 0:
  the arc.
- **plant**: w < 0.5 or code 0: stem. 1: glyph. 24 + i: pip with u_i.
- **corolla**: `vc_glassTint(pg_dim(u_hue, …), vc_litLevelled(u_colour, level), β)`.
- **petals**: glass by `vc_glassTint` and `vc_glassFilmFlat` with thickness by j and P, cap, times share_j, then the
  bloom light by β. Opacity α = petalAlpha + (1 − petalAlpha) β; output `vec4(encoded * α, α)`.
- **trail**: t = `vc_ghostTick(length(v_world.xz), PG_TICK_ORIGIN, PG_TICK_PITCH)`; `vc_ghostPast`, `vc_ghostWeight`,
  `vc_ghostPresence`. The trail's vertex stage never moves a bead.
- **cursor**: frosted. **verdict**: kind 2 contact; code 0 or uncoded sync ring (y = 0 when uncoded); code 1 hold
  ring.
- Every `main` ends in `vc_srgbEncode(vc_fitLuminance(colour))`.

`highp` is forced in every stage. The expanded sources' SHA-256 are printed (`PROBE shader-digest <program> <hex>`);
their pins belong to R03-G21-09.

## Drawing (iOS, main actor)

The shape of the sibling drawings, on the main actor, in `#if os(iOS)`:

```swift
@MainActor public final class PhaseGardenLitDrawing: LitPartRenderScene {
    public init(level: PhaseGardenLevel, gusts: GustLoop, tick: Int, look: BloomLook, palette: BloomPalette,
                variety: BloomVariety, reduceFlashing: Bool = false) throws(PhaseGardenSceneError)
    public func update(gusts: GustLoop, tick: Int)                       // at rest: a cut
    public func setStep(from: Int, to: Int, frame: Int, length: Int? = nil)   // nil: look.stepLength(variety:)
    public func setLook(_ look: BloomLook)
    public func setBeat(_ frameIndex: Int)                               // reduced modulo the beat period when drawn
    public var camera: OrbitCamera?                                      // nil: PhaseGardenSceneCompiler.camera
    public func setReduceMotion(_ on: Bool)                              // on: beat 0, a running step is cut to its end
    public func setReduceFlashing(_ on: Bool)
    public func releaseGPU()
    public static func effectScene(level: PhaseGardenLevel, gusts: GustLoop, tick: Int, look: BloomLook,
                                   palette: BloomPalette, variety: BloomVariety, reduceFlashing: Bool)
        throws(PhaseGardenSceneError) -> EffectScene
    public private(set) var codeReason: String?                          // "codes: <kind> <index>: <failure>; …"
    public private(set) var sceneReason: String?                         // "scene: <error>"
    // LitPartRenderScene: litLifecycle, litContent (the lower snapshot), unlitDrawing(), drawLit(_:content:)
}
extension PhaseGardenLitDrawing: GlowLitScene {
    public static func glow(of look: BloomLook) -> GlowSetting?
}
struct PhaseGardenDrawKey: Hashable, Sendable {                          // internal
    let kind: BloomDrawKind?                                             // nil: the backdrop
    let index: Int                                                       // flower, trail or 0
}
```

`fallbackReason`, `gpuParts` and `partBuilds` come from the shared protocol. The camera follows six sibling drawings
(`public var camera: OrbitCamera?`); the flat fallback keeps the authored one. Internal and read by the tests: `look`,
`present`, `states`, the uncoded keys. **Seams**, all under `#if DEBUG || VISUALCORE_AUTOMATION` and internal, with the
siblings' names: `var drawOrderForTesting: [Int]?` (the program order of the next frames; without 5 no petal is drawn)
and `func useSnapshotForTesting(_ snapshot: BloomSceneSnapshot)` (drawn at rest as if the cache had made it, until the
next request). A failure is forced through the shared `failSetupForTesting` and `failAfterBuildsForTesting`.

`LitPartDrawing.translucentClasses` is `[5]`. Blend and cull state belong to it (row `pg-no-own-pass`). The one GL call
of the drawing's own is `vcglDepthMask`, as in the siblings: off for the backdrop, on for every part. For the petals the
shared drawing sets it off again after the uniforms.

Within a step a frame writes uniforms only: no cache call, no buffer. A new eye may permute a petal part; that part
alone is rebuilt.

## Effects graph and flash budget

`GlowSetting.graph(reduceFlashing:)` through `EffectScene.glowWrapped`: threshold, blur, add; with Reduce Flashing
half the intensity and the shared flash limit. Tier 3 has no graph. No other pass.

| Source of change | Bound or prediction |
|---|---|
| breathing | at most 2 · 0.05 · 0.888 = 0.089 of luminance before the glow, below the counter's swing of 0.1 (E) |
| step 2 ↔ 3 of pg-001 at N = 16, 128 px, to and fro | largest region change 0.2807; 2 flashes in any 60 frames with 0, 1, 2, 3 or 4 resting frames at each turn (model) |
| played forward | two common blooms are at least 2 ticks apart, so at most the same (E) |
| cuts (Reduce Motion, jumps, edits) | no bound here; R03-G21-06 leaves at least 10 frames between two cuts |

So the spec's flash scene holds: it changes enough to be counted and stays inside 3.

**Glow band before measurement** (model, tier 0, 4-px band, one half-size blur as the shared pass does):

| Still | Emitting px at 512 | Gain at 512 | Gain at 1,024 |
|---|---|---|---|
| pg-001 tick 3 | 1,447 | 0.0341 | 0.0453 |
| pg-021 tick 4 | 1,804 | 0.0696 | 0.0922 |
| pg-041 tick 5 | 78 | 0.0202 | 0.0477 |
| pg-061 tick 10 | 666 | 0.0401 | 0.0613 |
| pg-081 tick 7 | 46 | **0.0101** | 0.0386 |

pg-081 would miss the bound 0.02 at 512 px, because only three small beads glow there: ruling R4. Far backdrop pixels
stay at or below 0.0205 in all five.

## Simulator tests

All three suites are Swift Testing (`@Suite(.serialized) @MainActor struct`), as `PhaseGardenStillTests` is, so that the
log's `Test run with <n> tests` counts them.

- `PhaseGardenLookParityTests`, 5 tests: `gpuMatchesTwin` (28 grids of 64 × 64: 23 surface cases and 5 backdrops),
  `petalsCompositeLikeTheTwin` (8 backgrounds, one and two petals), `movedVerticesProjectLikeTheTwin` (0.5 px),
  `uniformVectorsStayInBudget`, `lookDigestOnTheSimulator` (prints the digest and checks its form; it holds no second
  literal, `PhaseGardenLookPinTests` compares in the same row).
- `PhaseGardenLitSafetyTests`: `beatNeverFlashes` (pg-021's target at tick 4, one period of 255 frames),
  `bloomToAndFroNeverFlashes` (pg-001, ticks 2 and 3), `reduceMotionCutsAndHolds` (with `joins` for two snapshots that
  differ in level, gusts, tier or tick), `reduceFlashingHalvesTheGlow` (pg-021 at 512 px: the band gain is 0.3 … 0.7 of
  the full one, and the flash limit pass runs), `forcedFailureDrawsFlat`, `lifecycleLeavesNothing`,
  `refusedCodesDrawDark` (and a refused tick: `sceneReason`, same pixels), `playIsUntouchedByDrawing`,
  `quotaHoldsOnEveryTier` (every tier's graph fits the quota at 2,048 × 2,732 px; then a graph made heavier until the
  validator refuses it at 2,048 px, over 256 MiB, records `EffectGraphError.overQuota` and shows the lit scene without a
  glow): 9 tests.
- `PhaseGardenLitStillTests`, 5 tests:
  - `litStillsShowTheLook`: the class order at 512 px, five PNGs at 256 px, and per still level the stored
    moves, `PhaseGardenReplay.actions(for:in:)` applied to a new `PhaseGardenPlay`, whose gust loop is then compiled,
    draw the same PNG at the still's tick;
  - `glowBandAndDarkBackdrop`: gain, far backdrop and tier 3 (SC-005), at 1,024 px for all five
    stills (R4), on coverage masks only;
  - `cascadeStepIsReversible` (pg-042);
  - `drawnChecks` (pg-022, pg-005, pg-061 start, pg-001 tick 4);
  - `tiersKeepTheLook`: pg-021 at tiers 1, 2 and 3 at 512 px keeps the class order (US5 AC1).

Band and far backdrop are two calls of `ProjectedCoverage.glowBand`: for the band the emitters are both `source` and
`parts`; for the far backdrop `parts` is the mask of every part.
