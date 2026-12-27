# Contract: R03-G20-05 — Time-Lock Labyrinth GLSL (`Experience/TimeLockLabyrinthShaders.swift`, agent D)

Internal `enum TimeLockLabyrinthShaders` (tests use `@testable import`). GLSL ES 3.00 bodies without a `#version` line,
no `vc_` definition (row `tl-no-vc-copy`), every constant interpolated from `LabyrinthShading` through `GLSLLiteral`.
**Implemented** in `bdb883507` and compiled for iOS 27.2 (2026-12-27). Existing shared functions are used under their
names; `vc_ghost*` of
`vc/ghosttrail.glsl` come with this gate's lift ([ghost-trail.md](ghost-trail.md)). Row 32 was the first compile.

## Programs

`#define TL_PROGRAM <n>` selects one `main`. Vectors are the declared uniforms without `u_mvp`: 7 shared ones (`u_eye`
and six light uniforms) and the list below. The model counts the same lists.

| n | `LabyrinthProgram` | Vertex stage | Parts | Own uniforms | Vectors |
|---|---|---|---|---|---|
| 0 | board | `LitProgramUniforms.vertex` | ground, corridors | `u_palette[5]`, `u_albedo`, `u_cores`, `u_metal`, `u_tints`, `u_board` | 17 |
| 1 | route | same | route | `u_palette[5]`, `u_albedo`, `u_cores`, `u_walk`, `u_steps` | 16 |
| 2 | door | same | door without its pane | `u_palette[5]`, `u_albedo`, `u_metal`, `u_door` | 15 |
| 3 | pane | `tl_vertex` | the pane of a closed or moving door | `u_palette[5]`, `u_pane`, `u_slats[2]`, `u_film`, `u_panel` | 17 |
| 4 | dial | standard | dial | `u_palette[5]`, `u_albedo`, `u_metal`, `u_tints`, `u_open[2]`, `u_dial`, `u_phase`, `u_period` | 20 |
| 5 | echoes | standard | path, sweep | `u_palette[5]`, `u_ghost`, `u_echo`, `u_wave`, `u_night`, `u_stack` | 17 |
| 6 | bodies | `tl_vertex` | traveler, sentinel | `u_palette[5]`, `u_albedo`, `u_metal`, `u_tints`, `u_body`, `u_glow` | 17 |
| 7 | cursor | `tl_vertex` | cursor | `u_metal`, `u_cursor`, `u_shifts[3]` | 12 |
| 8 | verdict | standard | verdict | `u_palette[5]`, `u_metal`, `u_verdict` | 14 |
| 9 | backdrop | `RadialBackdropFrame.vertexSource` | screen quad | `u_centre`, `u_halfDiagonal`, `u_inner`, `u_outer`, `u_radial` | 5 |

Draw order: backdrop, board, route, door, dial, echoes, bodies, cursor, verdict, pane. The pane is the one
translucent class (`parts.translucentClasses = [LabyrinthProgram.pane.rawValue]`) and comes last, so every glowing part
behind a pane is seen through it. The simulator test asserts at most 32 per program and prints `PROBE uniform-vectors
<program> <count>`; the compiler may drop an unused one, so a printed count can be lower, never higher.

## Uniforms

| Name | Type | Value |
|---|---|---|
| `u_palette` | `vec4[5]` | linear traveler light, door light, sentinel 0 … 2; w is the colour's luminance (unused by the GLSL) |
| `u_albedo` | `vec4` | bedAlbedo, stoneAlbedo, brassAlbedo, steelAlbedo |
| `u_cores` | `vec4` | bedCore, tileCore, goalCore, railCore |
| `u_metal` | `vec4` | brassCore, steelCore, bodyCore, dimLevel |
| `u_tints` | `vec4` | railTint, bodyTint, slotGain, closedShade |
| `u_board` | `vec2` | 0 bed or 1 corridors; coded pieces: 6, the count padded to three sentinels (0 for an uncoded corridors part) |
| `u_walk` | `vec4` | walkedTint, walkedGain, goalLevel · g, tile count n (−1 for an uncoded route) |
| `u_steps` | `vec3` | route index at a, route index at b, p |
| `u_door` | `vec3` | openness o, openLevel · doorGlow · breath, coded 0/1 |
| `u_pane` | `vec4` | closure c, loop L, slatDark, panelAlpha |
| `u_slats` | `vec4[2]` | the gate's 8 pattern flags |
| `u_film` | `vec4` | filmMin, filmMax, filmIndex, filmShare |
| `u_panel` | `vec4` | door centre x, z; across 0 along x or 1 along z; panelTint |
| `u_open` | `vec4[2]` | the dial's 8 open flags |
| `u_dial` | `vec4` | L (−1 for an uncoded dial), slot of a, slot of b, locked 0/1 |
| `u_phase` | `vec4` | p, openCore, pulseAmplitude, beat |
| `u_period` | `float` | beat period |
| `u_ghost` | `vec4` | ghostLife, ghostCurve, ghostFloor, trailOpacity (1 for a sweep) |
| `u_echo` | `vec4` | pastTint, futureTint (both 0 for a sweep), pathShare or sweepShare, echoCore |
| `u_wave` | `vec4` | pulseLength, pulseAmplitude (0 for a sweep), presentLevel · breath (0 for a sweep), beat period |
| `u_night` | `vec3` | the backdrop's inner colour |
| `u_stack` | `vec4` | palette stop (0 path, 2 + j sweep), τ, horizon H, beat |
| `u_body` | `vec4` | palette stop (0 traveler, 2 + j sentinel), shift x, shift z, moves 0/1 (1 for the traveler, which has no codes; the coded flag for a sentinel) |
| `u_glow` | `vec2` | travelerCore, travelerLevel · breath |
| `u_cursor` | `vec2` | rise, pointer count: 6, padded to six gates (0 for an uncoded cursor) |
| `u_shifts` | `vec4[3]` | shifts (x, z) of the pointers of gates 0 … 5, two per vector |
| `u_verdict` | `vec2` | 1 escaped or 2 caught; ringLevel |

`breath` is one number per frame, so the CPU twin computes it and the writers send the product. The slot pulse and the
trail pulse depend on the sector and the echo and are computed in the fragment.

## Moving vertex stage `tl_vertex` (programs 3, 6, 7)

One text per program, expanded with `LitProgramSource.expandIncludes(_:named:)` as Pendulum Timeglass does. Attributes
and varyings match `LitProgramUniforms.vertex`. The block is the body of `main`. Before it stand `precision highp
float;`, `TL_PROGRAM`, `#include "vc/code.glsl"`, `TL_SCALE` (`LabyrinthPartCodes.scale`), `TL_PANE_TOP`, `u_mvp`,
`u_eye` and only this program's own uniforms, each inside its `#if`: `u_pane` for 3, `u_body` for 6, `u_cursor` and
`u_shifts` for 7. `u_pane` and `u_body` are declared in both stages with the same type and precision.

```glsl
    vec3 p = a_position;
    vec3 n = a_normal;
    int code = vc_vertexCode(a_uv.x, TL_SCALE);
#if TL_PROGRAM == 3
    float c = u_pane.x;
    if (c > 0.0) {
        p.y = TL_PANE_TOP - (TL_PANE_TOP - p.y) * c;
        n = vec3(n.x, n.y / c, n.z);
    }
#elif TL_PROGRAM == 6
    if (u_body.w > 0.5) { p.xz += u_body.yz; }
#else
    if (u_cursor.y > 0.5) {
        if (code == 0) {
            p.y += u_cursor.x;
        } else {
            vec4 pair = u_shifts[clamp((code - 1) / 2, 0, 2)];
            p.xz += (code - 1) % 2 == 0 ? pair.xy : pair.zw;
        }
    }
#endif
    v_normal = n; v_toViewer = u_eye - p; v_uv = a_uv; v_world = p;
    gl_Position = u_mvp * vec4(p, 1.0);
#if TL_PROGRAM == 3
    if (c <= 0.0) { gl_Position = vec4(2.0, 2.0, 2.0, 1.0); }    // open: every vertex outside the clip volume
#endif
```

- A pointer is shifted, not turned: its shift is R(2π p ÷ L) · c − c with c its compiled centre relative to the dial's
  axis, computed on the CPU through `Mat3.rotation(_:)`. The centre runs on the circle, clockwise from above. The sphere
  is compiled unturned in every slot, so turning its vertices would miss the next tick's mesh by up to 0.1000 (loop 2)
  and pop at the end of the step; the shifted sphere meets it at every vertex. No GLSL rotation is needed (ruling R4).
- A pane stays in the part list for the whole step, because adding or removing a part would build a renderer. At c = 0
  it is moved outside the clip volume; without that rule its top and bottom faces would remain as a sheet at y 0.84.
- At rest every uniform of the stage is neutral: shift 0, rise 0, and c is 1 for a drawn pane. The branches of
  bodies and cursor are written with exact zeros, so a resting frame has the compiled positions. y at c = 1 is 0.84 −
  (0.84 − y), at most one rounding from y.

## Fragment functions (`tl_` prefix)

Header: `precision highp float;` in both stages, then `vc/lighting`, `lamp`, `glass`, `glassfilm`, `ghosttrail`, `wave`,
`radial`, `code`, `fit`, `color`, `level`.

A function compiles in every program that holds its text, used or not, so one that reads a uniform stands inside an
`#if` over the programs that declare it: `tl_metal` in 0, 2 and 4, `tl_echo` in 5. `tl_dim` reads no uniform and stands
in all. Each uniform is declared only in the programs of the table above. `vc_litSpecular` returns a `float`; `main`
passes `vec3(shine)` as `spec` and the plain `shine` to `tl_metal`.

```glsl
// every program 0 ... 8
vec3 tl_dim(vec3 c, float albedo, float core, vec3 base, vec3 spec) {
    return vc_capLuminance(vc_litLamp(c, albedo, base, spec, core), TL_CAP);
}
#if TL_PROGRAM == 0 || TL_PROGRAM == 2 || TL_PROGRAM == 4
vec3 tl_metal(vec3 base, float shine) {                                          // uncapped
    return vc_litLamp(TL_BRASS, u_albedo.z, base, vec3(0.0), u_metal.x) + TL_BRASS * shine;
}
#endif
#if TL_PROGRAM == 5
vec3 tl_echo(vec3 c, float t, vec3 base, vec3 spec) {
    float tau = u_stack.y;
    float past = vc_ghostPast(t, tau);
    float w = vc_ghostWeight(abs(t - tau), u_ghost.x, u_ghost.y, u_ghost.z, u_ghost.w);
    float pulse = vc_travellingGain(1.0, u_wave.y * past, u_wave.x, 0.0, t / max(u_stack.z, 1.0), u_stack.w, u_wave.w);
    vec3 ahead = vc_glassTint(c, TL_FROSTED, u_echo.y);
    vec3 behind = vc_glassTint(c, u_palette[1].rgb, u_echo.x);
    vec3 lit = vc_litLamp(vc_glassTint(ahead, behind, past), TL_LAMP_ALBEDO, base, spec, u_echo.w);
    return vc_capLuminance(vc_glassTint(u_night, lit, w * u_echo.z * pulse), TL_CAP)
        + vc_litLevelled(c, u_wave.z * vc_ghostPresence(t, tau));
}
#endif
```

`main` per program: base and specular from `vc_litBase` and `vc_litSpecular`, the class of the code, then
`vc_srgbEncode(vc_fitLuminance(colour))`; the pane writes `vec4(encoded * alpha, alpha)`. The rules
`LabyrinthShading.partClass` repeats:

- **board**: `u_board.x < 0.5` bed; else code 2 j rail, 2 j + 1 glyph of stop 2 + j; a code ≥ `u_board.y` is the rail of
  stop 2.
- **route**: scale 64. n < 0: tile, weight 0. Code n: goal ring. Code i < n: weight 1 for i ≤ index at a, p for i ≤
  index at b, else 0.
- **door**: uncoded: capped brass. Code 2: lintel, `mix` of capped brass and the levelled door light by o; else posts,
  and the pane of an unsplit door, capped brass.
- **pane**: x across = 0.5 + (x − centre x) ÷ TL_PANE_WIDTH for a door along x and 0.5 + (centre z − z) ÷ it for one
  along z, so slot 0 is at the left from the authored camera's side (+x, +z); slot = clamp(floor(L · x), 0, L − 1);
  factor 1 or slatDark after the cap 0.20; film thickness from the drawn y.
- **dial**: L < 0: closed sector, no use. Code L: hub, frosted lamp or steel. Code s < L: open lamp with core openCore ·
  use · pulse (`vc_travellingGain` with length 1 and rhythm 0 at position s ÷ L), or closed brass: cap(metal ·
  closedShade · use, 0.25 · closedShade) (ruling R1).
- **echoes**: t = `vc_ghostTick(v_world.y, TL_BAND_ORIGIN, TL_TICK_PITCH)`; the vertex stage never moves an echo.
- **bodies**: stop 0: traveler. Else code 0 body, code 1 tag (glyph); an uncoded sentinel is all body and does not move.
- **cursor**: frosted lamp at dimLevel for every code.
- **verdict**: 1 the ring class, 2 the contact class.
- **backdrop**: `RadialBackdropFrame.fragmentSource(prefix:colour:)` with `vc_radialGradient`.

## Swift members

`partPrograms`, `backdropProgram`, `programOrder`, `vertex`, `movingVertex(program:)`, `fragment(program:)`,
`fragmentName(program:)` ("time-lock-labyrinth-<program>.frag"), `table`, `programSource(classIndex:)`, and the
main-actor writers `setLookUniforms`, `setStates(_:states:kind:index:coded:)`, `setPane(_:states:gate:)`, `setBeat`,
`setBackdrop`. `table` merges four calls of `LitProgramSource.table`, one per vertex text (standard with the backdrop,
pane, bodies, cursor). `programSource` does not throw: an unknown class gets the shared `#error` program, its build
fails and the flat fallback draws.

The ten expanded sources' SHA-256 are printed (`PROBE shader-digest <program> <hex>`) and not pinned; pins belong to
R03-G20-09. No existing `GLSL/vc/*.glsl` file is edited.
