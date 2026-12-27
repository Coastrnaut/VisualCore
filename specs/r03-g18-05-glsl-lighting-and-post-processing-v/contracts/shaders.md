# Contract: R03-G18-05 — Wavefront Weaver GLSL (`Experience/WavefrontWeaverShaders.swift`, agent C)

Internal `enum WavefrontWeaverShaders`. GLSL ES 3.00 bodies without a `#version` line (the shared `ShaderLibrary` writes
it) and without any `vc_` definition. Constants are interpolated from `WeaveShading` through `GLSLLiteral`; look values
and states are uniforms. **Proposed and not compiled**; the simulator parity run is its first proof.

`programSource(classIndex:)` does not throw: an unknown class gives a program holding `#error`, so its build fails and
the lifecycle takes the flat fallback. The table is built once per process with `LitProgramSource.table`.

## Programs

`#define WW_PROGRAM <n>` selects one `main`. `uint` codes are not used; codes are read with `vc/code.glsl`.

| n | `WeaveProgram` | Classes | Own uniforms beside `u_eye` and the 6 light uniforms | Vectors (model) |
|---|---|---|---|---|
| 0 | ground | bed, rock by `u_class` | `u_class` | 8 |
| 1 | marks | ringLit, ringBlaze, ringDark, frameQuiet, frameBurning | `u_lattice`, `u_marks[16]`, `u_markLook` | 25 |
| 2 | source | bodyBall, bodyBlock, oscillator, handTurn, handLocked | `u_wheel`, `u_source`, `u_centre`, `u_sourceLook`, `u_beat` | 12 |
| 3 | shells | shell (translucent) | `u_wheel`, `u_lattice`, `u_field[16]`, `u_shell`, `u_shellLook`, `u_shellWave` | 28 |
| 4 | nodes | nodeBead, nodeFault | `u_lattice`, `u_marks[16]`, `u_nodeLook`, `u_beat` | 26 |
| 5 | backdrop | backdrop | `u_centre`, `u_halfDiagonal`, `u_inner`, `u_outer`, `u_radial` (`RadialBackdropFrame.vertexSource`) | 5 |

Limit 32 per program, asserted on iOS 27.2 with `ShaderProgram.uniforms` (array size times matrix columns, without
`u_mvp`) and printed as `PROBE uniform-vectors`. The compiler may drop an unused uniform, so a count can be lower.

## Uniforms

| Name | Type | Value |
|---|---|---|
| `u_wheel` | `vec4` | `HueWheel.z12.uniforms` |
| `u_lattice` | `vec4` | sizeX, sizeY, sizeZ, source count |
| `u_field` | `vec4[16]` | v of cell i in component i mod 4 of vector i ÷ 4 (`setIfPresent(_:vec4Floats:)`) |
| `u_marks` | `vec4[16]` | mark codes 0 … 4, packed the same way |
| `u_class` | `float` | 0 bed, 1 rock |
| `u_markLook` | `vec4` | ringCore, ringDim, warnTint, woven 0/1 |
| `u_source` | `vec4` | hue step, phase, anchored 0/1, locked 0/1 |
| `u_centre` (program 2) | `vec4` | the source's world centre, piece count (3; 0 for an uncoded part) |
| `u_sourceLook` | `vec4` | oscCore, handCore, bodyTint, chaseAmplitude |
| `u_beat` | `vec4` | beat, beat period, shellRim (program 2: the ball's glass rim), rhythmAmplitude (program 4) |
| `u_shell` | `vec4` | hue step, drawn radius count (0 for an uncoded part), beat, beat period |
| `u_shellLook` | `vec4` | shellAlpha · shellOpacity, alphaFloor, shellHueShare, shellGlow |
| `u_shellWave` | `vec4` | shellRim, pulseAmplitude, pulseLength · wavePace, 0 |
| `u_nodeLook` | `vec4` | nodeCore · nodeGlow, ringDim, warnTint, 0 |

Products are formed in Double on the CPU and rounded once. The count of a coded part is written in that part's own draw,
so one refused part never uncodes another. `u_shell` carries no world centre and the woven flag has no uniform of its
own (spec clarification 2 as amended by A7).

## Terms

```glsl
// The cell index of a world point: the twin's WeaveShading.cell(at:size:).
int ww_cell(vec3 p) {
    vec3 s = u_lattice.xyz;
    vec3 q = vec3(p.x + (s.x - 1.0) * 0.5, (s.y - 1.0) * 0.5 - p.z, p.y - 0.70);
    vec3 c = clamp(floor(q + 0.5), vec3(0.0), s - 1.0);
    return int(c.x + s.x * (c.y + s.y * c.z) + 0.5);
}
```

- `u_field[i >> 2][i & 3]` and the same for `u_marks`.
- Shell: v = field; pulse gain = `vc_travellingGain(1.0, amp, len, 0.0, (code + 0.5) / 6.0, beat, period)`, 1 when the
  count is 0; colour = cap(glass(mix(ramp(v), h, share)) + ramp(v) · glow · w · gain, 0.25); a = min(1, crest opacity ·
  (floor + (1 − floor) · w)); output `vec4(encode(fit(colour)) * a, a)`.
- Oscillator: θ = atan(d.x, −d.z) with d = `v_world` − centre (0 when both are 0); gain =
  `vc_travellingGain(1.0, amp, 1.0, 0.0, θ / 2π − φ / 12 + 0.25, beat, period)`. The + 0.25 puts the crest on the phase
  (research D8). A code at or past the count, or count 0, takes the body.
- Bead: gain = `vc_travellingGain(1.0, 0.0, 1.0, rhythm, 0.0, beat, period)`; mark code 4 selects nodeFault.
- Glass: `vc_glassColour(…, vec3(0.0), 1.0)` (film strength 0, so no sheen).
- Every class: `vc_srgbEncode(vc_fitLuminance(colour))`; opaque classes write alpha 1.

## Frame

Order of `LitPartDrawing.draw`: backdrop, ground, source, shells, marks, nodes. `translucentClasses` is `[3]`. Shells
parts are handed far to near from `WeaveStateUniforms.shellOrder(eye:)`, derived again when the eye or the state
changes. `LitPartDrawing.update(_:)` is called only when that order or a part changed, because each update makes the
next sync compare every mesh; no part is rebuilt by a re-sort. Marks and nodes are opaque, depth tested against the
opaque depth only, so no shell veils them (A1).

## Adoption (branch B of R03-G17-05's `contracts/translucent.md`)

- Both API lines must be committed in `docs/api/visualcore-public-api.txt` (they are, since `023c1a8fc`) before the
  scene install (`translucent-present`). None: wait for R03-G17-05's lift commit, continue with other files. One only:
  stop and settle that contract.
- This gate edits no shared file: API +0, no reference regression, no Color Vaults rerun.
- The game defines no blend, cull or sort of its own (`ww-no-own-pass`, `ww-no-own-sort`) and proves its own composite.
- That contract's semantic 8 asks for parts separable by a far-to-near order. Nested and crossing shells are not; the
  resulting difference is bounded in research D11 (at most 13.28/255) and accepted there and in spec §Assumptions, not
  hidden.
