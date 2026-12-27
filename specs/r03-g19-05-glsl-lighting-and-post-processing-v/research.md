# Research: R03-G19-05 — Pendulum Timeglass look

Read from the source at `9b52a69e3` (2026-12-26); later commits up to `a93dc28fa` changed no file cited here except
documents. "Proposed" marks what was not built on that day.

## §0 Audit of the shared and game pieces

| Piece | Where | State |
|---|---|---|
| `ease(_:_:_:)` | VisualCoreMath/Easing.swift:17 | exact 0 and 1 at the ends; reused by `TickBlend` |
| `TravellingWave.gain`, `reducedBeat` | VisualCoreParameters/TravellingWave.swift:30, :59 | used twice per echo (pulse, breath) |
| `Palette`, `RadialGradient` | Palette.swift:6; RadialGradient.swift:39, :76, :98 | five each |
| `LitShading.base`, `specular`, `capLuminance`, `fitted`, `encode`, `lamp` | LitShading.swift:97, :113, :156, :170, :187; LitShading+Lamp.swift:24 | every class |
| `GlassShading.tint`, `colour` | GlassShading.swift:55, :65 | bobs, fade toward the night |
| `SurfaceShading.ghostFade` | SurfaceShading.swift:93 | throws; the standard table never triggers it (tested) |
| `VertexCode.uncoded`, `coded` | VertexCode.swift:47, :71 | scale 16 |
| `GlowSetting.graph(reduceFlashing:)`, `GlowLitScene`, `EffectScene.glowWrapped` | GlowSetting.swift:119; GlowLitScene.swift:25; EffectSceneGlow.swift:20 | glow and flash limit |
| `LitPartDrawing`, `LitProgramSource.expandIncludes`, `expanded` | LitPartDrawing.swift:96, :54, :61 | `expanded` expands the fragment only |
| `LitProgramSource.table`, `lookup` | LitProgramTable.swift:35, :55 | one vertex stage per call |
| `LitProgramUniforms.vertex`, `setLight`, `setCamera`, `frame` | LitProgramUniforms.swift:22 | standard stage and writers |
| `RadialBackdropFrame` | RadialBackdropFrame.swift:12 | centre, half diagonal, sources, writers |
| `ShaderProgram.setIfPresent(_:floats:)`, `vec2Floats:`, `vec4Floats:` | ShaderProgram.swift:167, :179, :189 | no `setIfPresent` form for a vec3 array (`set(_:vec3Array:)` exists and does not skip a missing uniform) |
| `LitPartRenderScene`, test seams | LitPartRenderScene.swift:81, :129, :137 | the drawing's protocol |
| `StillProbe`, `ParityRun`, `ProjectedCoverage`, `FlashCounter` | StillProbe.swift:23; ParityRun.swift:57; ProjectedCoverage.swift:21; FlashCounter.swift:8 | evidence helpers |
| Scene records and compiler | PendulumTimeglassScene.swift:16, :65, :90, :164, :215; PendulumTimeglassSceneCompiler.swift:24, :26, :28, :128, :135, :143, :157, :174, :676 | input, not edited |
| Flat drawing | PendulumTimeglassGeometryDrawing.swift:53 | the fallback |

There is no experience core, no `qualityTiers` and no package manifest for this game yet.

## D0 — Copy check (rule 13)

- **Decision**: lift `TickBlend`; nothing else. A search of `Packages/ExperiencesRound03` for easing calls and lit
  vertex stages finds no game that eases between ticks and no custom `uniform mat4 u_mvp` stage, so there is nothing
  to adopt.
- **Rationale**: R03-G20 and R03-G21 share the signature text and would copy the blend first. The deforming vertex
  stage is bound to this game's codes and geometry.
- **Rejected**: a lifted "fade toward the night" (it is `GlassShading.tint`); a lifted presence function (one `max`).

## D1 — `TickBlend` semantics (clarify Q1)

- **Decision**: a failable initialiser from (start, end, frame, length) that stores the lower tick and the mirrored
  frame. `restingTick` names the end frames.
- **Evidence**: the contract compiled in a scratch copy; 11,400 frame pairs, 0 mirrored mismatches, 176 for the
  direction-of-travel form, the same count as the model; 8 API lines.
- **Rejected**: throwing (a cut is the ordinary answer for a jump, not an error); clamping bad frames (hides a
  presenter bug); a `Double` phase input (invites a clock).

## D2 — Codes, bands and states

- **Decision**: runs from the scene's merge order and builder counts (data-model §Part codes); the echo tick from the
  undeformed z.
- **Evidence**: the model finds 0 mismatches over 407,978 vertices on row 0 and 0 of 605 band checks.
- Dial flags are read from the dial part's records text, whose format is flags, then "l" when locked; a text of
  another length is a coding failure of that part, not a guess.
- An uncoded part writes count 0 in its own draw and is not deformed. For the dial the count is not enough, because code
  0 would read as sector 0: L = −1 selects the free-brass class for every vertex.

## D3 — Classes

- **Decision**: spec §Classes with M1 … M9, unchanged numbers. Three points the spec left open are fixed as A1
  (continuous sand weight), A2 (pulse amplitude · sand) and A5 (bob film thickness by height).
- **A1 rationale**: with a hard test, echo a has t = τ at rest and t < τ one frame later; its capped colour would jump
  by the full difference between two tints. The weight is linear in τ and equals the hard test at every resting tick.
- **A5 rationale**: thickness by world height needs no new attribute; the bob spans y 0.40 … 0.84 (centre 0.62, radius
  0.22); the cube is steel and has no film. The model swept 240, 360 and 480 nm and no cap broke. Checked at checklist
  over the sphere with the height mapping: 240, 360 and 480 nm at y 0.40, 0.62 and 0.84; luminance on the visible half
  0.1259 … 0.25 (tiers 0, 1), at least 0.0908 (tier 2) and 0.0185 (tier 3).
- **Probe results (2026-12-26)**: 407,978, 316,058, 245,634 and 190,818 coded vertices on rows 0 … 3 over 200 scenes, 0
  mismatches; the echo band is one tick on every row (113,028 and 72,948 echo vertices); the camera changed at 0 of 40
  ticks; the deformed centres stay within 0.3256 px; glow band 0.0223 … 0.0527 at 1,024 px and 0.0073 … 0.0299 at 512.

## D4 — Vertex deformation (clarify Q2, Q4)

- **Decision**: offsets in the vertex shader from CPU products. Shadow, bob and tag: x + Δ. Rail: z + slide. Pointer:
  rotation about (x_k, 2.40) by the turn: (dx cos φ − dz sin φ, dz cos φ + dx sin φ), which maps the compiled
  (sin θ, −cos θ) · 0.55 to θ + φ.
- **Rod (A4)**: axis A(y) = pivot + d·w. The compiled capsule has radius r across its axis, so its horizontal half width
  is r·√(s² + d²) ÷ s. Plain shear keeps that width; at reach d + Δ the true radius becomes r·√(s² + d²) ÷ √(s² +
  (d + Δ)²), up to 0.0446 for 2 → 1, and snaps to 0.03 at the switch. Scaling the offset from the axis by g = √(s² +
  (d + Δ)²) ÷ √(s² + d²) keeps every vertex's distance from the axis: 0.03 on the side rings, 0.015 … 0.026 on the cap
  rings, 0 at the poles. w(y) = (1.84 − y) ÷ 1.22 is **not clamped** on the rod: the capsule's rings and caps reach past
  y 1.84 and 0.62, and a clamp there moves ring vertices to 0.0179 … 0.0342 from the axis at a step's end. Checked at
  checklist on a model copy over every ring vertex, d −6 … 6, the 12 reach pairs of the curriculum and all frames of N =
  18: unchanged within 3e-16 without the clamp. At analyze the Swift twin, on the real compiler's rods over 2,022 frames
  of the 100 targets, changed no vertex's distance by more than 1.4e-15.
- **Normals**: inverse transpose of the affine map (x′ = A′(y) + (x − A(y))·g): n = (n.x ÷ g, n.y − n.x · A″ ÷ g, n.z)
  with A″ = ((d + Δ) − g·d) · w′ and w′ = −1 ÷ 1.22 everywhere (perpendicular to the new axis within 1e-16). The
  shading normalises.
- **Limits**: the end caps are ellipsoids during a step and sway at most 0.025; they hide in the beam and the bob.
- **Bounds**: the camera frames the scene's bounds. Checked at checklist on the model copy: at every tick of the 100
  levels the bed and the beam enclose every other part, so the bounds and the camera are constant. The host test
  `cameraIsTheSameAtEveryTick` proves it on the real compiler. If it fails, the drawing keeps the lower tick's camera
  during a step and the finding goes to the lead.
- **Rejected**: morph targets between two meshes (two vertex buffers per part, new attributes).

## D5 — Emission and the neighbouring lifts

- **Decision**: one Swift function `emission` and one GLSL function `pt_emission`, which call `LitShading.levelled` and
  `vc_litLevelled`. R03-G17-05's lift lands first (its plan O6); only the scene install (T-R03G1905-031) waits for it.
- **Fallback**: only by an amendment recorded in tasks.md, both hold c ÷ max(Y, 1e-5) · level. The smallest palette
  luminance is 0.239, so the Swift values are bit-identical. The GLSL values are not: the inline form divides by the
  CPU's Y, the lift by the GPU's, so they agree within 2/255. A later switch repeats rows 26 and 28 … 30.
- The palette's w component carries the CPU's Y for that fallback; the lifted form takes the colour only.
- The translucent class set of R03-G18-05 is empty by default and stays so for this drawing. A test asserts that every
  part is drawn with the shared opaque path only if the lift exposes a query; otherwise the parity grids cover it.

## D6 — Programs, uniforms, draw order

- **Decision**: eight programs, plain uniforms, one table merged from three `LitProgramSource.table`
  calls (one vertex text each: standard, pendulum, cursor). Backdrop first
  with depth writes off, then the parts; every part is opaque, so order only affects overdraw.
- The declared lists reach 19 vectors; the shared limit asserted is 32 (O4).
- Window rails, bed and beam share the machinery program because they differ by three constants.

## D7 — Safety

- The flash check draws at 128 × 128: 240 frames of one beat, and 60 frames alternating between two ticks at N = 16.
  A step pair takes 32 frames, so a region sees fewer than two luminance cycles per 60 frames; the limit is 3.
- **Scene**: pt-033's target, ticks 2 and 3. A rough CPU picture of all 1,348 steps of the 100 levels (start and target)
  finds a region change of 0.1, the counter's step, in only 171; this one is the largest (0.281 before the glow). A
  scene without such a change would pass without testing anything.
- **Cuts**: with Reduce Motion the picture changes in one frame, so the limit depends on how often the presenter asks:
  at most one cut per 10 frames. Carried forward to R03-G19-06.
- Reduce Motion: beat 0, `setTransition` cuts. Reduce Flashing: the shared graph halves the intensity and adds its
  limiter. The presenter owns both settings later.

## D8 — Encoding and refusal order

- Encoding: spec §Canonical encoding through `LookEncoding`. Field counts per line in the model: 2, 31, 146, 146, 146,
  142.
- Refusal order, first failure named: tier; light; the numbers in field order through `FieldRangeCheck.firstRefusal`
  (a non-finite value anywhere in the list is named before a value out of range); "filmOrder"; "amplitudeSum";
  beatPeriod; transitionFrames; "palettes" (count 5), then "palette.<name>" (four stops); "backdrops" (count 5), then
  "backdrop.<name>.…" (channel cap through `firstChannel(above:prefix:)`); glow, its soft start last.

## D9 — Simulator route and time

- Recorded: `R03-G19-04.sim-27` 147.8 s with the scene suites; Color Vaults' look 148.8 s and stills 50 s. Split into
  one build and three runs, each planned at or below 240 s.
- The export with cloned ANGLE frameworks builds and tests ExperiencesRound03 on iOS 27.2 (R03-G17-05 plan, O1,
  settled 2026-12-26; not repeated here).
- `PendulumTimeglassStillTests` (R03-G19-04) reads the same write switch and the same file names: never in the
  still-writing run.

## D10 — Stills and evidence helpers

- A level is measured with three draws, as Color Vaults: drawing alone, the same with pulse and rhythm 0, and the final
  effect scene. Masks from coded sub-meshes (`Mesh.subMesh(triangles:)`) and `ProjectedCoverage`.
- **Size**: the stored stills are 256 × 256; class order and glow band are measured on unstored 512 × 512 draws. A rough
  CPU picture at checklist (ray casting; no anti-aliasing, no thin film pattern) with the emissive pass's formulas gives
  these tier-0 band gains, not a GL result:

  | Level | 256 px | 512 px | Ring pixels 256 / 512 |
  |---|---|---|---|
  | pt-001 | 0.0162 | 0.0373 | 1 / 16 |
  | pt-021 | 0.0168 | 0.0303 | 4 / 20 |
  | pt-041 | 0.0148 | 0.0325 | 3 / 14 |
  | pt-061 | 0.0156 | 0.0316 | 13 / 38 |
  | pt-081 | 0.0063 | 0.0218 | 6 / 22 |

  Polar Waveglass met the same limit (pw-081 0.00856 at 256 px) and measured at 512 px. If pt-081 falls below 0.02 on
  GL, the size of the measuring draw is raised first; the threshold is not lowered and no look number is tuned for it.
  **That happened on 2026-12-26**: iOS 27.2 measured 0.0299, 0.0143, 0.0146, 0.0133 and 0.0073 at 512 px, so four levels
  missed, not only pt-081; the rough picture had been 1.2 to 3 times too bright. The band is therefore judged at 1,024
  px on all five levels. A phone draws the play view above 1,000 px wide, so this size is nearer to play than 512.
- **Future echoes**: the five stored stills rest on their horizon, so none shows one. pt-058 (N 18, frame 9; about 170
  px of future echoes at 256) and pt-093 at tick 9 (four, about 40 px at 512) carry the glass side; both are measured.
- Echo masks by tick band: a triangle belongs to tick t when its three vertices do.
- pt-058 (N 18, frame 9, both directions), pt-049 tick 8, pt-093 and pt-008 are drawn and measured, not stored.
- Replay: each still's stored witness goes through `PendulumTimeglassReplay.actions(for:` (PendulumTimeglassReplay.swift
  :57) on a fresh play and gives the stored target's picture digest.

## D11 — CI group

- Group e's committed filter is `PendulumTimeglass` (ci.yml:332), 143.3 s at R03-G19-04; +30 s of host tests predicts
  about 175 s. R03-G20-04 adds Time-Lock Labyrinth to group e when it lands. Measured-mirror rule in plan §CI timing.

## D12 — Model rerun

- `run_all.py` rerun on 2026-12-26 from a copy: prediction digest `fd0873c8…cb695`, `predictions.json` byte-identical.
- `clarify.py`: `409aae29…c694`, look digest `79133aac…c756d`; both equal the spec's.
- The frozen model does not cover A2's narrowed pulse, A4's gain or A5's height mapping. A scratch extension at
  checklist (2026-12-26) covers them without changing a digest; its numbers are in spec §Model predictions, D3 and D4.

## D13 — Quality tiers

- Four looks, four detail rows, one test now; the core's declaration is a carried-forward task (plan §Quality tiers).
