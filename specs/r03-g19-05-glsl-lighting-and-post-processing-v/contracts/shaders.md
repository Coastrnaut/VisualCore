# Contract: R03-G19-05 — Pendulum Timeglass GLSL (`Experience/PendulumTimeglassShaders.swift`, agent D)

Internal `enum PendulumTimeglassShaders` (tests use `@testable import`). GLSL ES 3.00 bodies; no `#version` line (the
shared `ShaderLibrary` writes it), no `vc_` definition (row `pt-no-vc-copy`), every constant interpolated from
`TimeglassShading` through `GLSLLiteral`. **Proposed**, except the `vc_*` functions, which exist (`vc_litLevelled` comes
with R03-G17-05's lift). The Swift members were compiled at analyze for the iOS simulator with short GLSL texts; the
GLSL below has not been compiled by any tool. Row 26 is its first proof.

## Programs

`#define PT_PROGRAM <n>` selects one `main`. Vectors count as FR-guardrail "uniform vectors" (without `u_mvp`).

| n | `TimeglassProgram` | Vertex stage | Classes | Own uniforms beside `u_eye` and the 6 light uniforms | Vectors |
|---|---|---|---|---|---|
| 0 | machinery | `LitProgramUniforms.vertex` | bed, brass, rail by `u_class` | `u_albedo`, `u_cores`, `u_class` | 10 |
| 1 | marks | same | glyph, markLit | `u_palette[4]`, `u_cores`, `u_levels`, `u_onMark`, `u_count` | 15 |
| 2 | dial | same | sectorHeld, sectorFree, glyph | `u_palette[4]`, `u_albedo`, `u_cores`, `u_levels`, `u_echo`, `u_held[2]`, `u_dial`, `u_share` | 19 |
| 3 | echoes | same | echoPast, echoPresent, echoFuture | `u_palette[4]`, `u_cores`, `u_levels`, `u_ghost`, `u_echo`, `u_wave`, `u_night`, `u_stack` | 18 |
| 4 | pendulum | `pt_vertex` | shadow, brass, bob or steel, glyph | `u_palette[4]`, `u_albedo`, `u_cores`, `u_film`, `u_pendulum`, `u_rod` | 16 |
| 5 | cursor | `pt_vertex` | rail | `u_cores`, `u_cursor`, `u_centres` | 10 |
| 6 | verdict | `LitProgramUniforms.vertex` | ringSynced, contact | `u_palette[4]`, `u_cores`, `u_levels`, `u_verdict` | 14 |
| 7 | backdrop | `RadialBackdropFrame.vertexSource` | backdrop | `u_centre`, `u_halfDiagonal`, `u_inner`, `u_outer`, `u_radial` | 5 |

The limit the simulator test asserts is the spec's 32 per program. The model's list counted 16 for echoes and dial with
tighter packing; the numbers here are the declared lists above, the spec's too, and are printed by `PROBE
uniform-vectors`. The compiler may drop an unused one, so the printed count can be lower, never higher.

## Uniforms

| Name | Type | Value |
|---|---|---|
| `u_palette` | `vec4[4]` | linear colour of pendulum k, its luminance Y in w (`setIfPresent(_:vec4Floats:)`; the vec3 array setter `set(_:vec3Array:)` has no `setIfPresent` form) |
| `u_albedo` | `vec4` | bedAlbedo, brassAlbedo, steelAlbedo, bobTint |
| `u_cores` | `vec4` | bedCore, brassCore, steelCore, dimLevel |
| `u_levels` | `vec4` | presentLevel · ghostGlow, markLevel, ringLevel, slotGain |
| `u_ghost` | `vec4` | ghostLife, ghostCurve, ghostFloor, echoOpacity |
| `u_echo` | `vec4` | sandTint, glassTint, echoShare, heldCore |
| `u_wave` | `vec4` | pulseLength, pulseAmplitude, rhythmAmplitude, beat period |
| `u_film` | `vec4` | filmMin, filmMax, filmIndex, filmShare |
| `u_night` | `vec3` | the backdrop's inner colour |
| `u_stack` | `vec4` | pendulum, τ, horizon, beat |
| `u_onMark` | `vec4` | on-mark weight per pendulum |
| `u_count` | `float` | number of coded badges (0 in the draw of an uncoded marks part) |
| `u_held` | `vec4[2]` | the drawn dial's 8 held flags |
| `u_dial` | `vec4` | pendulum, loop L (−1 for an uncoded part), slot a mod L, slot (a + 1) mod L |
| `u_share` | `float` | share of the step, 0 at rest |
| `u_pendulum` | `vec3` | pendulum, locked 0/1, coded 0/1 (Δ stands once, in `u_rod.z`) |
| `u_rod` | `vec4` | pivot x, reach d, Δ, width gain g |
| `u_cursor` | `vec4` | slide, sin(turn), cos(turn), pendulum count (0 for an uncoded part) |
| `u_centres` | `vec2` | first dial centre's x, dial z 2.40 (the pointers' centres are x + k) |
| `u_verdict` | `vec2` | kind (1 synced, 2 contact), coded ring count |
| `u_class` | `float` | 0 bed, 1 brass, 2 rail |

τ minus t is formed on the GPU in `highp float` from integers ≤ 120 and a share; the CPU sends sin and cos, never an
angle, and the products Δ, slide and gain, so both sides of the parity grid use the same doubles rounded once.

## Deforming vertex stage `pt_vertex` (programs 4 and 5)

The text of program 4 defines `PT_PROGRAM` as 4, that of program 5 as 5: two vertex sources. The include is expanded
with `LitProgramSource.expandIncludes(_:named:)`, because `LitProgramSource.expanded` expands only the fragment; if it
throws, the text keeps its include line, the build fails and the flat fallback draws. Attributes and varyings match
`LitProgramUniforms.vertex`.

```glsl
precision highp float;
#define PT_PROGRAM 4                                // 5 in the cursor's source
#include "vc/code.glsl"
layout(location = 0) in vec3 a_position;
layout(location = 1) in vec3 a_normal;
layout(location = 2) in vec2 a_uv;
uniform mat4 u_mvp;
uniform vec3 u_eye;
#if PT_PROGRAM == 4
uniform vec3 u_pendulum;                            // pendulum, locked, coded
uniform vec4 u_rod;                                 // pivot x, reach d, shift, gain
#else
uniform vec4 u_cursor;                              // slide, sin, cos, pendulum count
uniform vec2 u_centres;                             // first dial centre x, dial z
#endif
out vec3 v_normal;
out vec3 v_toViewer;
out vec2 v_uv;
out vec3 v_world;
void main() {
    vec3 p = a_position;
    vec3 n = a_normal;
    int code = vc_vertexCode(a_uv.x, 16);
#if PT_PROGRAM == 4
    if (u_pendulum.z > 0.5 && u_rod.z != 0.0) {
        if (code == 1) {
            float w = (1.84 - p.y) / 1.22;          // literals from TimeglassShading; not clamped (A4)
            float slope = -1.0 / 1.22;
            float offset = p.x - (u_rod.x + u_rod.y * w);
            p.x = u_rod.x + (u_rod.y + u_rod.z) * w + offset * u_rod.w;
            float dxdy = ((u_rod.y + u_rod.z) - u_rod.w * u_rod.y) * slope;
            n = vec3(n.x / u_rod.w, n.y - n.x * dxdy / u_rod.w, n.z);
        } else {
            p.x += u_rod.z;
        }
    }
#else
    if (u_cursor.w > 0.5) {
        if (code == 0) {
            p.z += u_cursor.x;
        } else {
            vec2 c = vec2(u_centres.x + float(code - 1), u_centres.y);
            vec2 d = p.xz - c;
            p.xz = c + vec2(d.x * u_cursor.z - d.y * u_cursor.y, d.y * u_cursor.z + d.x * u_cursor.y);
            n.xz = vec2(n.x * u_cursor.z - n.z * u_cursor.y, n.z * u_cursor.z + n.x * u_cursor.y);
        }
    }
#endif
    v_normal = n; v_toViewer = u_eye - p; v_uv = a_uv; v_world = p;
    gl_Position = u_mvp * vec4(p, 1.0);
}
```

At rest the branch is skipped, so a resting frame has exactly the compiled positions. An uncoded part is not deformed:
it cuts. The echo band rule reads `v_world.z` of program 3, whose vertex stage never deforms.

## Fragment functions (`pt_` prefix)

Header: `precision highp float;` in both stages (a uniform declared in both needs one precision), `vc/lighting`, `lamp`,
`glass`, `glassfilm`, `surface`, `wave`, `radial`, `code`, `fit`, `color`, `level`. Every program declares the uniforms
of its row and no other. Shared helper names and bodies:

```glsl
vec3 pt_emission(vec4 c, float level) { return vc_litLevelled(c.rgb, level); }
vec3 pt_dim(vec3 c, float core, vec3 base, vec3 spec) {
    return vc_capLuminance(vc_litLamp(c, LAMP_ALBEDO, base, spec, core), CAP);
}
vec3 pt_brass(vec3 base, float s) {                                              // uncapped
    return vc_litLamp(BRASS, u_albedo.y, base, vec3(0.0), u_cores.y) + BRASS * s;
}
vec3 pt_echo(vec4 c, float t, vec3 base, vec3 spec) {
    float tau = u_stack.y;
    float sand = clamp(tau - t, 0.0, 1.0);
    float presence = max(0.0, 1.0 - abs(t - tau));
    float fade = vc_ghostFade(abs(t - tau), u_ghost.x, u_ghost.y);
    float w = min(1.0, u_ghost.z + (1.0 - u_ghost.z) * fade * u_ghost.w);
    float pulse = vc_travellingGain(1.0, u_wave.y * sand, u_wave.x, 0.0, t / max(u_stack.z, 1.0), u_stack.w, u_wave.w);
    float breath = vc_travellingGain(1.0, 0.0, u_wave.x, u_wave.z, 0.0, u_stack.w, u_wave.w);
    vec3 tinted = mix(vc_glassTint(c.rgb, FROSTED, u_echo.y), vc_glassTint(c.rgb, SAND, u_echo.x), sand);
    vec3 lit = vc_litLamp(tinted, LAMP_ALBEDO, base, spec, u_cores.w);
    return vc_capLuminance(vc_glassTint(u_night, lit, w * u_echo.z * pulse), CAP)
        + pt_emission(c, u_levels.x * presence * breath);
}
```

`main` per program: base and spec from `vc_litBase` and `vc_litSpecular`, the class of the code, then
`vc_srgbEncode(vc_fitLuminance(colour))`. Rules the twin `TimeglassShading.partClass` repeats:

- marks: `code < u_count` → glyph + `pt_emission(c, markLevel · onMark[code])`; else (uncoded) glyph of pendulum 0's
  colour with no emission.
- dial: `u_dial.y < 0` → sectorFree at gain 1 (uncoded); `code == L` → glyph; else held flag from `u_held` by a constant
  loop of 8 → sectorHeld or sectorFree with gain `1 + (slotGain − 1) · use`, use = (1 − share) when code = a mod L plus
  share when code = (a + 1) mod L (with L = 1 both, so 1).
- pendulum: `u_pendulum.z < 0.5` → brass (uncoded); 0 shadow, 1 brass capped, 2 steel when locked else bob
  (`vc_glassFilmFlat`, thickness `mix(u_film.x, u_film.y, clamp((v_world.y - 0.40) / 0.44, 0.0, 1.0))`, A5, the two
  numbers from `TimeglassShading.filmFloor` and `filmSpan`), 3 glyph.
- verdict: kind 2 → contact; `code < u_verdict.y` → ringSynced; else (uncoded) the glyph class of pendulum 0's colour,
  no emission.
- backdrop: `RadialBackdropFrame.fragmentSource(prefix:colour:)` with `vc_radialGradient`.

## Swift members

`partPrograms`, `backdropProgram`, `programOrder` (backdrop, machinery, dial, echoes, marks, pendulum, cursor,
verdict), `vertex`, `deformingVertex(program:)`, `backdropVertex`, `fragment(program:)`, `fragmentName(program:)`
("pendulum-timeglass-<program>.frag"), `table`, `programSource(classIndex:)`, and the main-actor writers
`setLookUniforms`, `setStates(_:states:kind:index:coded:)`, `setBeat`, `setBackdrop`.

- `table` merges **three** calls of `LitProgramSource.table(programs:vertex:…)`, because one call takes one vertex text:
  the five programs on the standard stage with the backdrop, the pendulum, the cursor. It is built once.
- `programSource(classIndex:)` does not throw. An unknown index gets the shared `#error` program of
  `LitProgramSource.lookup`, so its build fails and the flat fallback draws.
- `setStates` writes only the uniforms of the drawn part's kind; `coded: false` writes that part's fail-closed value.
  There is no separate `setUncoded` and nothing to reset.

## Digests

The eight expanded sources' SHA-256 are printed (`PROBE shader-digest <program> <hex>`) and not pinned here; the pins
belong to R03-G19-09's golden test, as for Polar Waveglass. No `GLSL/vc/*.glsl` file is edited, so no other game's
sealed shader pin changes.
