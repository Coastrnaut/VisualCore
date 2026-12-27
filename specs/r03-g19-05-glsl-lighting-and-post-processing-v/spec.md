# Feature Specification: R03-G19-05 — Pendulum Timeglass: GLSL lighting and post-processing visual signature

**Feature Branch**: `r03-g19-05-glsl-lighting-and-post-processing-v` (spec directory only; work on `main`)

**Created**: 2026-12-26

**Status**: Implemented; the ledger holds the record

**Ledger gate**: R03-G19-05 (migration ledger, game feature of experience R03-G19) · FR-R03G1905-###,
SC-R03G1905-###, T-R03G1905-###

**Input**: the archived R03-G19-05 `/speckit-specify` prompt (round3.md line 20650) with the canonical overrides of
the invocation. Product intent: "Shift timelines to synchronize three moving pendulum shadows." Feature contract:
"Implement original GLSL ES shader pipeline, real renderer hero scenes, safe bloom, adaptive visual quality." Hero art:
"phase-offset ghosted machinery and stacked motion echoes; Deterministic timeline buffers, ghost trails, reversible
deformation shaders." Math foundation: "state[k+1]=F(state[k],actions[k]); snapshot every 120 ticks and hash canonical
state." Solver basis: "bounded time-expanded search with cycle memoization." In this game (R03-G19-01, committed) a
level is a line of 2 … 24 positions with 1 … 4 pendulums, a loop of 2 … 8 hold slots, a horizon of 1 … 120 ticks and a
target window; the puzzle state is a `TimeglassSchedule` (PendulumTimeglassLevel.swift:102); the run steps every bob
not held in slot t mod L by one position per tick (PendulumTimeglassRun.swift:360), and the physical judgement
(`physicalJudge`, :162) is the first contact (shared position or swap), else `synced(t)` at a window tick with every
bob on its mark, else `unsynced`. The scene of R03-G19-04 turns (level, schedule, tick, tier) into nine part kinds
(`TimeglassPartKind`, PendulumTimeglassScene.swift:16) with integer records.

**Source provenance**: the archived specify prompt of R03-G19-05 (`python3 scripts/planning_index.py prompt --feature
R03-G19-05 --stage specify`); the R03-G19 design in `docs/archive/planning/rounds/round3.md` §19 (heading at line 20273;
renderer recipe: "The renderer consumes immutable snapshots and interpolates between previous and current tick"; visual
signature: "a 3- or 4-stop analytical palette, thin edge emissive lighting, controlled depth-layer fog … soft bloom in
GLES3-safe framebuffer passes"; GLES3 pipeline: "carefully sorted translucent geometry or weighted approximation only if
available, emissive overlay, bounded separable blur"); `docs/catalog/experience-catalog.json` (R03-G19 at line 13930,
family "Temporal puzzles", premium); the committed Pendulum Timeglass targets of R03-G19-01 … 04 (all recorded pass);
the recorded lit looks of Color Vaults (R03-G16-05, recorded 2026-12-26, commit `11c185818`), Polar Waveglass
(R03-G09-05), Phase Prism (R03-G08-05) and Gradient Locksmith (R03-G06-05) as the pattern; the shared code of VisualCore
and VisualCoreRendering read at HEAD `c2a675fc2`. Numbers below that are not citations were computed while drafting by
read-only scripts over the committed curriculum resource (§Model predictions); the independent model `g1905` confirmed
or corrected them at clarify (§Clarifications, model corrections M1 … M9; §Model predictions).

Canonical overrides:

- **Packaging (ADR-0009, Auto-Creator.md §21).** This feature adds sources to the existing `PendulumTimeglassScene`
  and `PendulumTimeglassExperience` targets of `Packages/ExperiencesRound03` (experience R03-G19 only). It adds no app
  target, bundle identifier, XcodeGen scheme or per-game store listing, and no presenter, registration or `project.yml`
  link: Pendulum Timeglass becomes a registered candidate at R03-G19-10 and is integrated at X-R03-G19. The experience
  is premium; entitlement comes from the shared purchase controller, and nothing here touches it. The source's price,
  "no IAP" and per-round device text is ignored. No advertising of any kind, no network, no tracking.
- **No new renderer.** Everything is drawn through the existing OpenGL ES → ANGLE → Metal path with the shared
  adapters: the keyed lit part drawing and its lifecycle in VisualCoreRendering, the shared GLSL library under
  `GLSL/vc/`, and the shared emissive pass with its flash limit inside the shared `EffectScene`. Nothing in
  `Vendor/angle` or `External/projectm-ios` is touched.
- **Maximal reuse (CLAUDE.md rule 13, owner ruling 2026-12-03).** Every lit piece the earlier looks lifted is used as it
  is (§Reuse), including the ghost-trail fade that R03-F05 lifted and the lamp term that R03-G16-05 lifted. One piece a
  second temporal game would copy, the reversible tick blend, is lifted into VisualCore as `TickBlend` (clarify Q1);
  nothing game-specific moves.
- **Shaders only portray truth.** Gameplay truth is the CPU-deterministic core (R03-G19-01 … 03), serialised apart
  from render snapshots (R03-G19-04). The look reads the snapshot's records, the curriculum entry's palette and variety
  and the presenter's frame index; it never steps a bob, decides a contact or a synchronisation, and never writes back.
  The tick interpolation moves drawn vertices between two recorded ticks only; it never invents a state between them.
- **Device-only items:** frame time, thermal behaviour, memory and the look on D1–D3, after ImplementationLock-100.
  **Owner-only items:** none.
- **Prior completions (traceability, the last two):**
  - R03-G19-03 (pass 2026-12-26, commit `acc2894e1`): the stored 100-level curriculum `PendulumTimeglassCurriculum.json`
    (pt-001 … pt-100, five bands of 20, file SHA-256 `9eb661fd…`, catalog digest `1a6bfd92…`); each entry carries its
    level, its one target schedule, the witness toggles, a `palette` (`TimeglassCurriculumEntry.palette`,
    PendulumTimeglassCurriculum.swift:531: brass 22, nocturne 21, aurora 20, twilight 19, sandglass 18) and three
    `variety` values (:533; `PendulumTimeglassCompiler.varietySpec`, PendulumTimeglassCompiler.swift:1071–1080, scope
    "r03-g19": ghostGlow 0.8 … 1.2, echoOpacity 0.85 … 1.15, swingPace 0.9 … 1.1; stored extremes 0.8001 … 1.1923,
    0.8544 … 1.1446, 0.9045 … 1.0993). No entry is `certifiedImpossible`.
  - R03-G19-04 (pass 2026-12-26, commit `b0d93b04d`): `PendulumTimeglassSceneCompiler` (PendulumTimeglassSceneCompiler
    .swift:22; `compile` :157, `focusTick` :143, `camera` :174) and `TimeglassSceneCache` (:676, `snapshot` :713) build
    a `TimeglassSceneSnapshot` (PendulumTimeglassScene.swift:215) whose parts are, in order, ground, frame, marks
    (one glyph badge per pendulum, merged in pendulum order, :253), window (one or two rails), dial k (a sector ring
    of L sectors, tall where held, then the glyph badge; :288), echoes k (one bead of `Mesh.beads` per tick 0 … H at
    (X(x_k(t)), 0.30, z_t), a sphere of radius 0.12 where the bob moved, a box of edge 0.20 where it was held; :306),
    pendulum k (shadow disc, rod capsule from the pivot at y 1.84, bob at y 0.62, glyph tag; :327), cursor (the rail
    at z_s, then one pointer sphere per dial; :349) and the verdict (synced rings per pendulum or one contact frame;
    absent when unsynced). Its records (`TimeglassEchoRecord` :65 with every position and held flag of the run,
    `TimeglassPendulumRecord` :90 with `locked` and `onMark`, `verdict` :234, `readout`, `judgement`) are read from the
    rules. The iOS `PendulumTimeglassGeometryDrawing` (PendulumTimeglassGeometryDrawing.swift:53) draws nine flat
    colour roles (:111) through the shared `PartMeshDrawing`; ten GL stills (pt-001, pt-021, pt-041, pt-061, pt-081 at
    their target schedules and focus ticks 10, 5, 10, 5, 5, per runtime) are stored under
    `docs/apps/pendulum-timeglass/stills/<runtime>/` with `SHA256SUMS`, and the five scene digests are pinned
    (PendulumTimeglassSceneTests.swift:368).
  - Parallel shape, not a dependency: R03-G17-05 (Photon Orchard's look) is drafted at the same time; it shares no
    file with this feature, and §Rejection as a duplicate keeps the two looks apart.

## Reuse (shared pieces, never forked)

Read at HEAD `c2a675fc2`; all are used as they are:

| Piece | Where | Use here |
|---|---|---|
| `LitLight`, `LitShading.base`, `specular`, `capLuminance`, `fitted`, `encode`; `vc/lighting.glsl`, `vc/fit.glsl` | VisualCoreShaderSource/LitShading.swift:32, :97, :113, :156, :170, :187 | key, ambient, specular, caps, fit, sRGB |
| `LitShading.lamp`; `vc/lamp.glsl` `vc_litLamp` | LitShading+Lamp.swift:24 (R03-G16-05 lift) | every emitting and dim lamp class, and the brass (specular 0) |
| `LitShading.levelled`; `vc/level.glsl` `vc_litLevelled` | R03-G17-05's lift (contracts/level.md), which lands before this look is installed | the luminance-normalised emission c ÷ Y(c) · level (FR-012) |
| `GlassShading.tint`, `colour`; `vc/glass.glsl`, `vc/glassfilm.glsl` | GlassShading.swift:55, :65 | free bobs (glass with film), and the echoes' fade toward the night (`tint` with the backdrop as white) |
| `SurfaceShading.ghostFade`; `vc/surface.glsl` `vc_ghostFade` | SurfaceShading.swift:93 (R03-F05; used by Starlit Cartouche) | the ghost weight of every echo by its tick distance from the present |
| `Palette` (2 … 8 sRGB stops, `linearStops`) | VisualCoreParameters/Palette.swift:6 | the four pendulum colours of each curriculum palette |
| `TravellingWave.gain`; `vc/wave.glsl` | TravellingWave.swift:30 | the sand pulse along each echo stack and the present echo's breathing |
| `RadialGradient`, `color(at:)`; `vc/radial.glsl`; `RadialBackdropFrame` | RadialGradient.swift:39, :76; RadialBackdropFrame.swift:12 | the palette backdrop and the night every echo fades into |
| `ease(_:_:_:)` (`.sine`, `.inOut`; f(0) = 0 and f(1) = 1 exactly) | VisualCoreMath/Easing.swift:17 | the transition curve of the reversible tick blend |
| `VertexCode.coded`, `uncoded`; `vc/code.glsl` | VisualCoreScenes/VertexCode.swift:71, :47 | per-vertex codes of marks, dial, pendulum, cursor and verdict parts |
| `GlowSetting`, `graph(reduceFlashing:)`; `EffectScene.glowWrapped`; `GlowLitScene` | GlowSetting.swift:28, :119; EffectSceneGlow.swift:20; GlowLitScene.swift:16 | the safe bloom and the flash limit |
| `LookEncoding`, `LookConstant`, `encodingFields` of light, gradient and glow; `FieldRangeCheck` | LookEncoding.swift:14; LookConstant.swift:10; LitLightEncoding.swift:16; RadialGradientEncoding.swift:13; GlowSettingEncoding.swift:18; FieldRangeCheck.swift:9 | look digest and refusals |
| `FrameTimeGovernor` | VisualCoreDiagnostics/FrameTimeGovernor.swift:30 | adaptive quality tier |
| `LitPartDrawing`, `LitProgramSource`, `LitProgramUniforms`, `LitDrawingLifecycle`, `LitPartRenderScene`, `CodedPartCache`, `LitProgramTable`, `UniformArrayPadding` | VisualCoreRendering: LitPartDrawing.swift:96, :34; LitProgramUniforms.swift:22; LitDrawingLifecycle.swift:28; LitPartRenderScene.swift:81; CodedPartCache.swift:20; LitProgramTable.swift:35, :55; VisualCoreShaderSource/UniformArrayPadding.swift:8 | the lit drawing, its lifecycle, fallback and coded-copy cache |
| `StillProbe`, `ParityRun`, `ProjectedCoverage` (`ratios`, `meanColour`, `glowBand`), `FlashCounter.mostInWindow` | StillProbe.swift:23; ParityRun.swift:57; ProjectedCoverage.swift:21, :136; MeshSelection.swift:42; CoverageLayers.swift:104; FlashCounter.swift:8, :64 | stills, parity, masks, flashes |

`LitPartDrawing.draw` draws every part opaque (`blend: .opaque`, LitPartDrawing.swift:262), and a translucent ghost
would also need a per-echo depth sort; this feature approximates the translucency by fading each echo toward the night
instead (clarify Q2). The translucent classes that R03-G18-05's clarify decided to lift into `LitPartDrawing` are empty
by default and are not used here. The shared `TrailLayer` (VisualCoreRendering/TrailLayer.swift) is not used: it decays
a frame-feedback image by elapsed time (`frame(delta:output:draw:)`), so a still or a replay would depend on the frame
history and the clock; the ghost trail here is the run's own echo stack.

## Clarifications

### Session 2026-12-26 (specify; decisions recorded autonomously)

Resolved autonomously (owner rule: no routine questions), recommended option first; rejected alternatives recorded.
Camera, gesture timing, spoken descriptions, persistence and the level catalog belong to R03-G19-06 … 08 and R03-G19-03
and are not applicable here.

- Q1: What is the "present" the look is drawn at? → A: a real number τ between two recorded ticks. At rest τ is the
  snapshot's tick s. During a transition between adjacent ticks a and b = a + 1 (either direction) the drawing uses the
  snapshot of the lower tick a and τ = a + ease(i ÷ N, .sine, .inOut) at transition frame i of N; a backward
  transition (b to a) shows frame j as frame i = N − j of the forward one, so the two directions draw the same frames
  in reverse order, bit for bit (the "reversible deformation": τ depends on (a, i, N) only, never on the direction).
  N = round(transitionFrames ÷ swingPace), an integer from the frame index, never from wall-clock time. A jump of more
  than one tick, Reduce Motion, or N = 0 cuts to the new snapshot (τ jumps). Rejected: a blend written from the
  direction of travel (start + (end − start) · e(f)), whose backward frames differ from the forward ones in the last
  bits (176 of 11,400 frame pairs in the drafting check, counterexample 3); a blend driven by elapsed time; chaining
  transitions through a multi-tick jump (the scrub speed and its gesture are R03-G19-06's).
- Q2: What moves during a transition, and how? → A: only drawn vertices, in the vertex shader, from uniforms the CPU
  derives from the snapshot of tick a (its echo records hold the positions at a and b): in pendulum k, the shadow, bob
  and tag shift rigidly along x by Δ_k(τ) = (X(x_k(b)) − X(x_k(a))) · (τ − a), and the rod is sheared by Δ_k(τ) ·
  w(y), w(y) = (1.84 − y) ÷ 1.22 (0 at the pivot, 1 at the bob, continued linearly over the two caps), with every
  vertex's x offset from the rod's axis scaled by the gain g = √(1.22² + (d + Δ_k)²) ÷ √(1.22² + d²), d = X(x_k(a)) −
  X(pivot) (amendment A4), so it stays fixed at the pivot, attached to the bob and as thick as compiled (side radius
  0.03) at both ends of the step and between (a plain shear ends up to 0.0146 off and snaps at the switch); the cursor
  rail slides by −0.5 · (τ − a) in z and each dial pointer turns about its dial centre by 2π (τ − a) ÷ L (forward
  through a loop wrap, never backward round the dial); every other part stays as compiled. A held bob has Δ = 0. At τ =
  a the frame is the snapshot of a undeformed; at τ = b the bob, shadow and tag centres equal the snapshot of b's within
  1e-12 and the drawing switches to that snapshot. Rejected: rotating the pendulum about its pivot (the compiled rod
  length differs per position, so the bob would not land on the next tick's position) and moving geometry on the CPU (a
  rebuild per frame; the R03-G19-04 cache keeps meshes per position).
- Q3: How does a fragment know which piece it belongs to? → A: by a coded copy through the shared `VertexCode` (scale
  16, uv.x) with runs in the R03-G19-04 merge order and the shared builders' exact vertex counts: marks badge k → code
  k (6 · outline points each); dial k sector s → code s (6 (2 · arcSteps + 2) each) and its glyph → code L (≤ 8);
  pendulum k shadow 0 (2 (s + 1) + 2), rod 1 (4c² + 2c + 2), bob 2 (4g² + 1, or 6 (2b + 2)² − 4 when locked), tag 3;
  cursor rail 0 and pointer k → code k + 1 (4g² + 1); verdict synced ring k → code k (5 (s + 1)); the contact frame,
  ground, frame and window uncoded. An echo's tick is not coded: it is t = floor((0.20 − z) ÷ 0.5 + 0.5) of its
  undeformed vertex z, exact because every echo vertex lies within 0.12 of z_t and ticks are 0.5 apart. Totals that do
  not match a part's vertex count are the edge case "part codes cannot be built". Rejected: coding echoes by
  `VertexCode` (121 ticks need scale 128, outside the scales 8, 16 and 64 whose GPU parity `vc/code.glsl` proves) and
  one part per echo (up to 484 more draw calls against the family's 48).
- Q4: Which parts glow, and in which colours? → A: three classes only, each from a record: the present echo of each
  pendulum (presence p(t) = max(0, 1 − |t − τ|), so exactly one echo per stack at rest and a cross-fade between two
  during a transition), each mark badge whose pendulum stands on it at the present (on-mark weight from the echo
  record's positions at a and b, cross-faded by τ − a), and the synced rings of a `synced` verdict. Their emission is
  the pendulum's palette colour divided by its luminance (the four colours of a palette differ in luminance 3.2-fold,
  §Model predictions), so every glowing class lands in 0.55 … 0.96 face-on at rest whatever the colour (half-present
  values: M9). Everything else is capped at linear luminance 0.25, below the glow's soft start 0.275: the brass
  machinery (beam, rods, free dial sectors), the steel of locked bobs, the glass of free bobs, the sand of held sectors,
  the past and future echoes, the window rails, the cursor and the contact frame, which is warning red and never emits.
  The shadows are the darkest class (capped 0.02, below the bed's 0.07), so a shadow (radius 0.24) on its lit mark
  (circumradius 0.30) reads as a dark disc ringed by light on the circle badge and as a dark disc between lit corners on
  the triangle, square and diamond. Rejected: glowing bobs (four lamps over the line would out-shine the shadows the
  player
  must align), a glowing contact (a failure would bloom like the goal) and colour-only states (each state also differs
  in shape, place or brightness; R03-G19-04 clarify 2).
- Q5: How are the ghosts drawn? → A: as opaque echoes whose lit colour fades toward the palette's night: weight w(t) =
  min(1, ghostFloor + (1 − ghostFloor) · `SurfaceShading.ghostFade(age: |t − τ|, life: ghostLife, curve: ghostCurve)` ·
  echoOpacity) (M3), and colour `GlassShading.tint(white: night, colour: lit, share: w)` capped at 0.25; echoes before
  the present are tinted toward sand, echoes after it toward clear glass (the sand of the timeglass has run into the
  past), by the continuous sand weight sand(t) = clamp(τ − t, 0, 1) (amendment A1): at rest 1 for t < τ and 0 for t ≥
  τ, so the resting present takes the glass tint, and between ticks the tint passes over without a jump. A travelling
  pulse (`TravellingWave`) of amplitude pulseAmplitude · sand(t) (amendment A2) runs along the past side of each stack
  from tick 0 toward the present; the future side does not pulse. ghostFloor keeps every echo visible: the whole run is
  the puzzle's state. Rejected: alpha-blended ghosts (clarify Q2), a fade to black (an echo far in the past would
  vanish) and a hard side test t < τ (echo a would change tint on the first frame of a step).
- Q6: At which settings are the lit stills drawn? → A: the five levels of R03-G19-04's stills (pt-001, pt-021, pt-041,
  pt-061, pt-081) at their target schedules and focus ticks (10, 5, 10, 5, 5; every one `synced`), at rest, tier 0, beat
  0, 256 × 256, stored per runtime under `docs/apps/pendulum-timeglass/stills-lit/<runtime>/` with `SHA256SUMS`: `ios27`
  at this gate, `ios26` at X-R03-G19, where each runtime's PNGs must lie within 2/255 per channel of the other's
  (amendment A3). The transition, contact and palette classes the stored stills
  do not hold are drawn but not stored: pt-058's start mid-transition from tick 0 to 1 (at a fixed N = 18, τ = 0.5 by
  forward frame 9 and by backward frame 9, byte-equal; the swapping bobs meet at the contact frame's x; M7), pt-049's
  target at tick 8 (contact after synchronisation, no red), pt-093's target (twilight) and pt-008's target (brass), so
  all five palettes are drawn. In all five stored stills the focus tick is the horizon, so they hold no future echo; the
  glass side is measured on pt-058 (ticks 2 … 6 ahead) and pt-093 (tick 9 of 10, four future echoes). Rejected: start
  settings for the stored stills (no rings would show) and byte equality
  across runtimes (the blur's rounding is not guaranteed equal). The stills come from the GL renderer on the iOS 27.2
  simulator here and on iOS 26.5 at X-R03-G19 (A3); the host has no GL drawing (the Experience target is iOS-only) and
  proves the twin, codes, states, blend and digest.

### Session 2026-12-26 (clarify)

Resolved by the lead under the owner's standing delegation with the recommended option of each specify open point (1 …
5); rejected alternatives recorded.

- Q1 (clarify Q1): Is the reversible tick blend lifted now? → A: yes, as `TickBlend` in VisualCoreParameters (τ from the
  lower tick, the frame and the length; the mirrored backward frame; over the shared `ease`), CPU only, with `///` docs,
  tests, its API baseline lines and the reference regression; the GPU receives τ as a uniform. Rejected: keeping it in
  the game and lifting at R03-G20-05 (R03-G20 and R03-G21 carry the same "reversible deformation shaders" signature, so
  a second game would copy it first; rule 13).
- Q2 (clarify Q2): Translucent ghosts or a fade toward the night? → A: the opaque fade of clarification 5: it is
  deterministic, parity-testable and independent of the drawing order. R03-G18-05's clarify decided to lift translucent
  classes into the shared `LitPartDrawing` (empty by default); this look does not use them and does not wait for that
  lift. Rejected: alpha-blended echoes on those classes (they are drawn in the caller's order, so up to 484 echoes,
  merged in one part per pendulum, would need a depth sort, and an echo's brightness would depend on what lies behind
  it).
- Q3 (clarify Q3): How is an echo's tick known in the shader? → A: by the band rule on the undeformed z (clarification
  3), exact and without a coded copy. Rejected: `VertexCode` at scale 128 (a new GPU parity proof for that scale and a
  copy of up to 121 echoes per stack for no gain).
- Q4 (clarify Q4): What moves during a transition? → A: the pendulums (rigid shift of shadow, bob and tag, shear of the
  rod), the cursor's slide and the pointers' turn only, with presence, slot in use and on-mark weights cross-faded; a
  jump of more than one tick cuts. Rejected: animating multi-tick jumps by chained transitions (scrub pacing is
  R03-G19-06's).
- Q5 (clarify Q5): Which parts glow? → A: present echoes, lit marks and synced rings only, their emission normalised by
  the colour's luminance (clarification 4); bobs, sectors, rails and the contact frame never emit. Rejected: glowing
  free bobs as hero lamps (they would out-shine the shadows the puzzle is about).

Model corrections (independent model `g1905`; its values are in §Model predictions). Each is applied where the draft
stated the old value:

- M1: presentLevel is 0.56, not 0.72: the draft level reached 1.1572 at the brightest variety and breath; now a present
  echo at rest lies in 0.5691 … 0.9556.
- M2: the synced ring's lamp term is capped at 0.25 before its emission is added; uncapped, a ring reached 1.2806 and no
  ringLevel fitted. ringLevel stays 0.70 (0.7022 … 0.95).
- M3: the ghost weight is min(1, ghostFloor + (1 − ghostFloor) · fade · echoOpacity); the draft scaled the floor too, so
  the oldest echoes fell to 0.2975. The minimum is now ghostFloor, 0.35.
- M4: bed, brass and steel get constant lamp cores 0.33, 0.04 and 0.03. The key light comes from below the horizon, so
  without cores their top faces (0.0019, 0.0182, 0.0225) lay below the brightest backdrop centre (0.0251); now they are
  0.0380, 0.0415 and 0.0465. Rule: the smallest two-decimal core whose top face reaches 1.5 times that centre, and for
  brass and steel also 1.05 times the bed's top face (steel at 0.02 would only match the bed). Free sectors share the
  brass core.
- M5: the shadows are exempt from the above-backdrop rule: they are the darkest class on purpose (top face 0.0010) and
  always lie on the brighter bed, so they are read against it, not against the backdrop.
- M6: held sectors use their own sand core heldCore 0.09 instead of dimLevel 0.5, at which sand sat at the cap at every
  normal and the slot in use could not show; now a held top face rises from 0.0756 to 0.1002 in the slot in use.
- M7: the pt-058 mid-transition check runs at a fixed N = 18 (frame 9, τ = 0.5), passed as the drawing input; the
  entry's own pace gives N = 17, and an odd N has no frame at τ = 0.5. 18 is the length at the neutral pace 1.
- M8: two palette luminances are corrected by rounding: sandglass stop 1 is 0.475 (not 0.476), aurora stop 2 is 0.663
  (not 0.664).
- M9: the glow band 0.55 … 0.96 holds at rest only. At half presence (τ = a + 0.5) each of the two echoes emits 0.2128 …
  0.3528 and lies in 0.3542 … 0.6028 in all, and a mark at on-mark weight 0.5 lies in 0.4617 … 0.59; the two emissions
  sum to the resting emission, so the glow passes from one echo to the next. Synced rings do not fade.

## Product meaning

The look is what makes Pendulum Timeglass recognisable: a small brass machine of time stands in a deep night. Up to
four pendulums hang from a brass beam, each bob a glass or steel weight tinted in its own colour, and under each bob a
true-black shadow lies on the line. Behind the line the whole run lies as ghosts: one bead per tick, receding into
the past, bright near the present, never brighter with distance and at a floor from the sixth tick, never vanishing;
beads already lived are
tinted warm like falling sand, beads still to come cool like empty glass, and a slow pulse of sand runs along each
stack toward the present. The bead at the present glows in its pendulum's colour. In front the timeglass dials show
their loop: held slots are filled with sand, free slots stay brass, and the slot in use is a little brighter. When a
bob's shadow stands on its mark, the mark lights up around the shadow; when all shadows meet their marks inside the
window, rings of light gather on the echoes there. Stepping the time does not jump: the bobs glide to their next
position, the cursor slides and the pointers turn, and stepping back plays the very same frames in reverse. The first
touch of two bobs is framed in warning red without glowing. This feature lights the meshes of R03-G19-04, adds the
ghosts, the sand and glass tints, the present glow, the lit marks and rings, the reversible tick transition, the
backdrop and the glow, and keeps the picture safe (no flashing) and affordable on every quality tier. The picture only
portrays the truth: nothing in the shading changes what the rules judge.

## User Scenarios & Testing *(mandatory)*

### User Story 1 - Brass machinery, glass bobs and true shadows in a deep night (Priority: P1)

The player sees the beam and rods as brass, free bobs as glass in their pendulum's colour, locked bobs as steel cubes,
dark shadows on the line, the dials in brass and sand, and behind it all a palette backdrop brightest behind the
machine that fades to black at the corners.

**Why this priority**: this is the hero art and the game's identity.

**Independent Test**: draw the five curriculum stills through the GL path at tier 0 and measure each class's masked
pixels (`ProjectedCoverage`); compare GPU shading with its CPU twin on a parity grid.

**Acceptance Scenarios**:

1. **Given** a compiled scene at tier 0, a target schedule at its focus tick and pulse and rhythm amplitudes 0, **When**
   it is drawn lit, **Then** present echoes, lit marks and synced rings are each brighter in mean luminance than every
   capped class, brass and bobs brighter than the bed, the bed brighter than the shadows, and every part except the
   shadows brighter than the backdrop, over masks of at least 4 pixels; a part facing away from the key light is still
   visible (ambient and its core), never pure black; the shadows are the one class allowed below the backdrop (M5).
2. **Given** a grid of normals, view directions, palette colours, tick distances, presences, codes, states and beats,
   **When** the GPU shading and its CPU twin are evaluated for each class and for the backdrop, **Then** they agree
   within 2/255 per 8-bit channel.
3. **Given** a locked and a free pendulum, **When** they are drawn, **Then** the locked bob is steel and the free bob
   glass in its colour; the glyph tag on both shows the pendulum's colour as a dim lamp (capped 0.25).

### User Story 2 - The whole run as ghosts, sand behind and glass ahead (Priority: P1)

Each echo stack shows every tick of the run; the echo at the present glows, the others fade with their distance from
it but never vanish; past echoes are sand-tinted, future echoes glass-tinted; a sand pulse runs toward the present.

**Why this priority**: "phase-offset ghosted machinery and stacked motion echoes" is the signature, and the echoes
are the puzzle's state: the player reads where every bob will be.

**Independent Test**: on the host, decode every echo vertex's tick, derive each echo's weight, side (past, present,
future) and presence for the start and target schedules of every curriculum level, and check them against the
records and τ; in the stills measure the present echoes against the past ones, and in the drawn checks pt-058 and pt-093
against the future ones (no stored still holds a future echo).

**Acceptance Scenarios**:

1. **Given** an echoes part, **When** its vertices are decoded, **Then** each vertex's tick by the band rule equals
   the tick of the echo it was built for (over the curriculum and `r03-g19-wide`'s 121 ticks).
2. **Given** τ and an echo at tick t, **When** its weight is derived, **Then** it is min(1, ghostFloor + (1 −
   ghostFloor) · ghostFade(|t − τ|) · echoOpacity), non-increasing in |t − τ| and never below ghostFloor (0.35); its
   sand weight is clamp(τ − t, 0, 1), so at rest 1 on the past side (t < τ) and 0 at the present and on the future side
   (A1); the presence is max(0, 1 − |t − τ|).
3. **Given** a present echo at rest (presence 1), **When** it is shaded face-on in the CPU twin at any palette colour,
   variety and beat, **Then** its linear luminance lies in 0.55 … 0.96; every echo at presence 0 stays at or below 0.25;
   at half presence (τ = a + 0.5) each of the two echoes lies in 0.354 … 0.603 (M9).

### User Story 3 - Dials, marks and the verdict read at a glance (Priority: P1)

Each dial shows its held slots as sand and the slot in use brighter; a mark lights around its pendulum's shadow when
the bob stands on it at the present; a synchronised run gathers glowing rings on the marks' echoes; the first contact
is framed in red without glowing.

**Why this priority**: "shift timelines to synchronize three moving pendulum shadows" is the puzzle; the player must
read the holds, the alignment and the outcome.

**Independent Test**: on the host, derive the slot, on-mark and verdict states from the records for the start and
target schedules of every curriculum level at the focus tick and at every tick 0 … H, and compare with
`PendulumTimeglassRun.readout`, the level's marks and `physicalJudge`.

**Acceptance Scenarios**:

1. **Given** a dial record, **When** sector states are derived, **Then** sector s is sand exactly when the record's
   flag s is 1, and the bright slot is τ's slot (a mod L at rest, cross-faded to b mod L during a transition).
2. **Given** τ at rest at tick s, **When** the mark states are derived, **Then** mark k is lit exactly when the echo
   record of pendulum k has its mark at tick s (equal to the pendulum record's `m` flag).
3. **Given** the verdict record, **When** it is `synced:<t>`, **Then** every ring glows in its pendulum's colour;
   **when** it is `contact:…`, **then** the frame is warning red capped at 0.25; **when** absent, nothing is drawn;
   the verdict state is read from the record only, never from positions at the shown tick.

### User Story 4 - Reversible motion between ticks, a breathing glow, safely (Priority: P1)

Stepping the time moves the bobs, the cursor and the pointers smoothly to the next tick; stepping back plays the same
frames in reverse; the present breathes and a sand pulse runs; bright parts get a soft halo, yet the glow never washes
out the machine and never flashes. Reduce Motion cuts transitions and stops the pulse; Reduce Flashing halves the
glow.

**Why this priority**: "ghost trails, reversible deformation shaders" and the glow are the signature;
photosensitive safety is not optional.

**Independent Test**: on the host, compute τ and the deformation uniforms for every adjacent tick pair of every
curriculum target run, forward and backward; on the simulators draw the pt-058 mid-transition pair and compare;
animate one beat period and the fastest transition sequence and count flashes per region.

**Acceptance Scenarios**:

1. **Given** a transition between ticks a and a + 1 of N frames, **When** forward frame i and backward frame N − i are
   derived, **Then** τ, every Δ_k, the cursor slide and the pointer turn are bit-equal, and the two drawn frames are
   byte-equal on one runtime.
2. **Given** the end of a transition, **When** τ reaches a + 1, **Then** the deformed bob, shadow and tag centres
   equal the next snapshot's within 1e-12 and the drawing switches to it; a held bob never moves.
3. **Given** Reduce Motion, **When** the tick changes or frames pass, **Then** the drawing cuts to the new snapshot,
   the beat is held at 0 and two frames at different frame indices are byte-equal; **given** Reduce Flashing,
   **then** the glow intensity is halved and the shared flash-limit pass runs; over one beat period and the fastest
   transition sequence no 8 × 8 region flashes more than 3 times in any 60-frame window.

### User Story 5 - Adaptive quality, same picture everywhere, real hero stills (Priority: P2)

On every quality tier the game keeps its identity at a lower cost; the shared governor steps the tier with the frame
time. The same inputs give the same look everywhere, drawing never changes the game state, and the project keeps real
screenshots of the lit scene drawn by the GL renderer, not mock-ups.

**Why this priority**: the same app runs on every supported device; the visual regression (R03-G19-09) and the rules
depend on it.

**Independent Test**: a look digest pinned on the host and the iOS 27.2 simulator (iOS 26.5 at X-R03-G19, A3); one still
per tier; the play fingerprint before and after drawing; five lit PNGs with their SHA-256.

**Acceptance Scenarios**:

1. **Given** the look table, **When** tiers 0 … 3 are drawn, **Then** tier 0 has full shading, film, pulse and glow;
   tier 3 has no glow, no pulse and no film (colours, ghosts, presence, sand, lit marks, rings, transitions and the
   backdrop stay; transitions cost uniforms only).
2. **Given** the shared governor, **When** frames run over budget or recover, **Then** the drawn tier follows its
   level (shared rule, unchanged), the look table's tier count equals the scene's four detail rows
   (`TimeglassSceneDetail.table`, PendulumTimeglassScene.swift:164), and its digest equals the pinned value on the host
   and iOS 27.2 (iOS 26.5 at X-R03-G19, A3).
3. **Given** the five still levels at their target schedules and focus ticks, beat 0, tier 0, **When** the still test
   runs with the write switch, **Then** five lit PNGs are stored with `SHA256SUMS` under
   `docs/apps/pendulum-timeglass/stills-lit/ios27/` (`ios26/` at X-R03-G19, A3), and `PendulumTimeglassPlay.fingerprint`
   (PendulumTimeglassPlay.swift:188) is unchanged by drawing.

### Edge Cases

- One pendulum (20 levels): one dial, one stack; no contact is possible, so no red appears.
- A pendulum held in every slot (pt-001's target `0|0`): the bob never moves; every transition has Δ = 0, the stack
  is one column, a sphere at tick 0 (no step leads into it) and boxes at ticks 1 … 10, and only presence, sand and the
  cursor change.
- A swap contact (pt-058's start, positions 4, 5 at tick 0 and 5, 4 at tick 1): at τ = 0.5 the two bobs meet at X(4.5),
  the x of the contact frame, which stands behind them among the echoes (z −0.05; the bobs hang at z 1.0). The entry's
  own pace gives N = 17, which has no frame at τ = 0.5, so the check fixes N = 18 (M7, counterexample 1).
- A contact after the synchronising tick (pt-049's target: `synced:7`, both bobs on 4 at tick 8): at tick 8 two bobs
  overlap, no red appears, and the rings still glow (counterexample 2).
- An unsynced run (81 curriculum starts): no verdict part; the frame glows only from present echoes and lit marks.
- A loop wrap (slot L − 1 to 0): the pointer turns forward by 2π ÷ L.
- A transition at the ends: none before tick 0 or after the horizon; a tick request outside 0 … H is refused by the
  scene compiler (`r3-g19.scene`, R03-G19-04) before the look is reached.
- The longest run (`r03-g19-wide`, horizon 120): 121 echoes per stack decode by the band rule; ghostFloor keeps the
  oldest echo visible.
- A locked pendulum (65 in 57 curriculum levels): a steel cube bob; it still swings in its free slots and its
  transitions deform like any other.
- A `certifiedImpossible` level (fixtures only): the judgement text is `impossible`; the look follows the verdict
  record, which stays physical.
- A normal of zero length must not produce NaN colour; the shared base terms guard it.
- A view-size change or context loss rebuilds programs, the GPU buffers of the coded copies and glow targets (the
  coded copies themselves are CPU data and are kept); nothing partial is drawn.
- The effect graph exceeds its memory quota: the shared effect renderer refuses the graph, passes the scene through
  without glow and records the error. (Tested with a heavier graph at 2,048 px. This look's own graph reaches the quota
  only from 4,736 × 4,736 px, where the lit targets no longer fit the GPU budget either and the flat fallback draws;
  measured on iOS 27.2, 2026-12-26.) At the largest supported view (2,048 × 2,732 px)
  every tier's graph fits the default quota (as in R03-G16-05).
- A shader compile failure on a runtime: the drawing falls back to the flat `PendulumTimeglassGeometryDrawing` of
  R03-G19-04 and records the reason; nothing crashes.
- The part codes cannot be built for a part: that part is drawn lit with `VertexCode.uncoded` (code 0 everywhere)
  and its count uniform set to 0 (the dial has no count: its loop is written as −1; the pendulum its coded flag as 0;
  an uncoded part is not deformed), so every vertex takes the part's non-emitting case (marks dim, sectors free brass,
  pendulum brass, cursor rail, rings the dim glyph lamp of pendulum 0's colour); code 0 never borrows badge 0's or ring
  0's glow; the reason is recorded; every other part still draws lit.
- A level outside the curriculum: palette nocturne and variety 1, 1, 1.
- A curriculum entry whose variety value lies outside its range (none stored; the variety sweep test): the drawing
  uses the neutral variety and the throwing `TimeglassVariety` initialiser names the refusal (`r3-g19.look`,
  "variety.<name>"); the look is never drawn with an unchecked value.

## Requirements *(mandatory)*

### Functional Requirements

- **FR-R03G1905-001**: The parts MUST be lit with one directional key light, a hemisphere ambient term and a specular
  highlight, in linear light, in GLSL ES 3.00 programs of the experience compiled through the shared shader path; the
  base terms MUST be the shared `LitShading`/`vc/lighting.glsl`, every lamp the shared `LitShading.lamp`/`vc_litLamp`,
  the bob glass the shared `GlassShading`/`vc/glass.glsl` and `vc/glassfilm.glsl`, and the ghost weight the shared
  `SurfaceShading.ghostFade`/`vc_ghostFade` (no game copy).
- **FR-R03G1905-002**: Each curriculum palette (brass, sandglass, twilight, nocturne, aurora) MUST be one shared
  `Palette` of four sRGB stops, stop k the colour of pendulum k (circle, triangle, square, diamond), and one shared
  `RadialGradient` backdrop with every channel at most 0.05, centred on the projection of the scene's bounds centre;
  the level's palette comes from its curriculum entry (nocturne outside the curriculum). Colour is never the only
  signal of identity or state.
- **FR-R03G1905-003**: The machinery MUST be shaded in fixed classes: bed lacquer (capped 0.07), brass for the beam,
  rods and free dial sectors (capped 0.25), steel for locked bobs (capped 0.25), each of these three with a small
  constant core that keeps its top faces above the backdrop (M4), glass tinted toward the pendulum's colour with the
  shared thin film for free bobs (capped 0.25), the film's thickness set by the height over the bob: filmMin +
  (filmMax − filmMin) · clamp((y − 0.40) ÷ 0.44, 0, 1), so 240 nm at y 0.40, 360 nm at 0.62 and 480 nm at 0.84 (A5; a
  host test checks the three), the glyph tags and dial glyphs as dim lamps of the pendulum's colour
  (capped 0.25), the window rails and the cursor as soft white lamps (capped 0.25), and the shadows as the darkest class
  (capped 0.02, no core, exempt from the above-backdrop rule; M5).
- **FR-R03G1905-004**: Every echo MUST take the ghost weight of clarification 5 from its tick distance to τ, its tint
  mixed from clear glass to sand by the sand weight clamp(τ − t, 0, 1) (A1), faded toward the palette's backdrop colour
  and capped at 0.25, modulated by the sand pulse at amplitude pulseAmplitude · sand weight, so only the past side
  pulses (A2); the echo at presence p > 0 MUST add an emission of its pendulum's colour ÷ its
  luminance × presentLevel × ghostGlow × p × the breathing gain, so a present echo at rest reaches the glow and lies in
  0.55 … 0.96 face-on; the presences of the two echoes of a transition sum to 1, so their emissions sum to the resting
  emission (M9).
- **FR-R03G1905-005**: Dial sectors MUST be sand (a lamp at its own heldCore, capped 0.25; M6) where the dial record
  holds the pendulum and brass where it does not, the slot in use raised by slotGain inside the cap; a mark badge MUST
  be a dim lamp (capped 0.25) and MUST glow, by the same luminance-normalised emission at markLevel, by its on-mark
  weight; synced rings MUST glow at ringLevel in their pendulum's colour over a lamp term capped at 0.25 (M2); the
  contact frame MUST be warning red, capped at 0.25, never emitting.
- **FR-R03G1905-006**: Transitions MUST follow clarifications 1 and 2: τ from (a, i, N) only, backward frames
  mirrored, N = round(transitionFrames ÷ swingPace) at least 16 or 0 (cut), only between adjacent ticks; the vertex
  shader MUST deform only pendulum and cursor vertices, by uniforms, from the snapshot of the lower tick; the deformed
  rod MUST keep its radius on every frame of a step: every rod vertex keeps its undeformed distance from the axis, 0.03
  on the side rings (the width gain of clarification 2, A4; a host test measures every vertex); the CPU meshes and
  records are never changed; Reduce Motion and N = 0 cut.
- **FR-R03G1905-007**: Every state (τ, presence, ghost side, Δ_k, cursor slide and turn, held sectors, slot in use,
  on-mark weights, verdict kind, the palette's colours) MUST be derived from the snapshot's records, the curriculum
  entry and the presenter's frame index only, and MUST reach the shader as uniforms; the vertices MUST carry the codes
  of clarification 3 through the shared `VertexCode` (scale 16), and echo ticks MUST come from the band rule.
- **FR-R03G1905-008**: The shading and the vertex deformation MUST have a CPU twin evaluated from the same look
  settings; GPU and twin MUST agree within 2/255 per 8-bit channel on a parity grid for every class and the backdrop,
  and deformed vertex positions MUST project within 0.5 px of the twin's, on iOS 27.2 at this gate and on iOS 26.5 at
  X-R03-G19 (A3).
- **FR-R03G1905-009**: The frame MUST pass through the shared emissive pass configured from the tier's shared
  `GlowSetting` with its Reduce Flashing rule (intensity halved, shared flash-limit pass); no other post-processing is
  added. The beat MUST be the frame index modulo a beat period of round(beatPeriod ÷ swingPace) frames, never wall-clock
  time. The entry's variety values scale the look within their ranges: ghostGlow the present emission, echoOpacity the
  fading part of the ghost weight above ghostFloor (the weight capped at 1; M3), swingPace the transition and beat
  lengths; the scaled values MUST stay inside the look's limits.
- **FR-R03G1905-010**: A look table MUST define tiers 0 … 3 (film, pulse, rhythm and glow per tier; light, palettes,
  ghosts, states, transitions and backdrops the same on every tier); tier 3 has no glow, pulse or film. The tier MUST
  come from the shared `FrameTimeGovernor` (unchanged); the tier count MUST equal the scene's detail rows and is the
  value the experience's `qualityTiers` declares at R03-G19-06 or later. The table MUST have a SHA-256 digest of its
  canonical encoding written with the shared `LookEncoding`, pinned in tests and equal on the host and iOS 27.2 (and
  on iOS 26.5 at X-R03-G19, A3).
- **FR-R03G1905-011**: Drawing MUST NOT change the play state (fingerprint unchanged) and MUST NOT feed back into the
  rules. Programs, coded copies and glow targets MUST belong to the GL context that made them, be rebuilt after a
  context loss or resize and released on a memory warning, with no leaked GPU objects, through the shared lit drawing
  and lifecycle; a shader build failure MUST fall back to the flat drawing of R03-G19-04 and record the reason.
  Invalid look settings (non-finite values; a field outside its range; filmMin not below filmMax; pulse plus rhythm
  amplitude above 0.4; a beat period outside 60 … 720; a transition length from 1 to 15 frames; a backdrop channel
  above 0.05; a glow soft start not above 0.25; a tier outside 0 … 3; a variety value outside its curriculum range;
  part codes that cannot be built) MUST be refused with reason code `r3-g19.look`, the first failure named. Five lit
  stills MUST be drawn off screen through the GL path and stored as PNG evidence with `SHA256SUMS`, per runtime (iOS
  27.2 here, iOS 26.5 at X-R03-G19, A3), each the final render (backdrop, parts, tier-0 glow); the
  photosensitive check MUST use the shared flash counter; the still and parity tests MUST use the shared
  `StillProbe`, `ParityRun` and `ProjectedCoverage`.
- **FR-R03G1905-012**: Any piece that a second game would copy MUST go to VisualCore with a CPU twin where it has GLSL,
  `///` docs, tests, an API baseline update and the reference regression (the reversible tick blend `TickBlend`, clarify
  Q1); the copy check at plan confirms it against the round-three look files and the temporal games that share this
  signature text (R03-G20 Time-Lock Labyrinth, R03-G21 Phase Garden). The luminance-normalised emission MUST call
  `LitShading.levelled` and `vc_litLevelled`; R03-G17-05's lift of them lands before this look is installed. An inline
  form is allowed only by an amendment recorded in tasks.md, in one Swift and one GLSL function, and is replaced by the
  shared pair later (Swift values bit-identical, GLSL within 2/255, look digest unchanged).

Amendments of the checklist step (2026-12-26, ruled by the lead at plan, written in place above and below): A1 the sand
weight between ticks, A2 the pulse on the past side only, A3 iOS 26.5 at X-R03-G19 only, A4 the rod's width gain, A5 the
film's thickness by height; the uniform counts follow the declared lists (plan O4).

### Input schema

`TimeglassLook` per tier: `tier` (0 … 3); the shared `LitLight`; `bedAlbedo`, `brassAlbedo`, `steelAlbedo` (0 … 1);
`bedCore`, `brassCore`, `steelCore` (0 … 1, the constant lamp cores of M4); `bobTint` (0 … 1, glass share toward the
pendulum colour); `sandTint`, `glassTint` (0 … 1, the past and future echo tints); `echoShare` (0 … 1); `ghostLife` (1 …
24 ticks); `ghostCurve` (0.5 … 4, the shared fade's range); `ghostFloor` (0.1 … 0.8); `presentLevel`, `markLevel`,
`ringLevel` (0 … 1.5, before the luminance normalisation); `dimLevel` (0 … 1); `heldCore` (0 … 1, the held sector's sand
core); `slotGain` (1 … 2); `filmMin`, `filmMax` (nm, 100 … 1,000, min < max); `filmIndex` (1.2 … 2.0); `filmShare` (0 …
1); `pulseLength` (0.05 … 1 of a stack); `pulseAmplitude` (0 … 0.3); `rhythmAmplitude` (0 … 0.1); `beatPeriod` (60 … 720
frames); `transitionFrames` (0 or 16 … 60 before the pace); five palettes (the shared `Palette`, four stops each) and
five backdrops (the shared `RadialGradient`, each channel ≤ 0.05, the same outer colour, radius and falloff); the shared
glow setting (nil or threshold 0 … 16, knee 0 … 1, intensity 0 … 1.5, radius 1 … 16, quality 0 or 1). Drawing inputs,
not look fields: the snapshot (of the lower tick during a transition), the palette name and the three variety values of
the curriculum entry, the frame index, the transition (frame i, length N, direction) or none, Reduce Motion and Reduce
Flashing. Constants of the twin (one owner, read by the GLSL): brass (0.78, 0.56, 0.24), steel (0.78, 0.80, 0.85),
frosted (0.90, 0.92, 0.95), sand (0.86, 0.66, 0.38), slate (0.10, 0.11, 0.13), red (1.0, 0.20, 0.15), lamp albedo 0.30,
cap 0.25, bed cap 0.07, shadow cap 0.02, glass rim power 2.5 and intensity 0.35, glow threshold 0.55, film edge power 0,
pivot height 1.84, rod span 1.22, tick pitch 0.5, echo band origin 0.20. The film's height range 0.40 … 0.84 (A5) is
the scene compiler's `bobY` ∓ `bobRadius` (0.62, 0.22), read from there as `TimeglassShading.filmFloor` and
`filmSpan` and not encoded, so the digest is unchanged.

Proposed values (checked by the model at clarify; any later tuning is recorded in research and re-run through it): the
shared light of the earlier looks (key (0.35, −0.45, 0.82) normalised, intensity 0.9, sky (0.10, 0.11, 0.14), ground
(0.03, 0.03, 0.04), specular 48 / 0.35); bedAlbedo 0.25, brassAlbedo 0.45, steelAlbedo 0.40, bedCore 0.33, brassCore
0.04, steelCore 0.03, bobTint 0.6, sandTint 0.55, glassTint 0.35, echoShare 0.8, ghostLife 6, ghostCurve 1.5, ghostFloor
0.35, presentLevel 0.56, markLevel 0.68, ringLevel 0.70, dimLevel 0.5, heldCore 0.09, slotGain 1.4, film 240 … 480 nm at
index 1.45, pulseLength 0.5, beat period 240 frames (4 s at 60 frames per second), transitionFrames 18 (16 … 20 frames
after the pace); palettes (sRGB stops, pendulum 0 … 3): brass (0.93, 0.71, 0.32), (0.36, 0.71, 0.62), (0.91, 0.89,
0.82), (0.80, 0.42, 0.30); sandglass (0.94, 0.78, 0.52), (0.55, 0.74, 0.90), (0.86, 0.55, 0.62), (0.62, 0.82, 0.55);
twilight (0.98, 0.66, 0.44), (0.60, 0.62, 0.95), (0.95, 0.86, 0.60), (0.78, 0.55, 0.88); nocturne (0.70, 0.80, 0.98),
(0.98, 0.82, 0.50), (0.55, 0.90, 0.82), (0.92, 0.62, 0.78); aurora (0.45, 0.95, 0.70), (0.62, 0.70, 1.00), (1.00, 0.80,
0.55), (0.90, 0.55, 0.85); backdrop inners brass (0.034, 0.024, 0.010), sandglass (0.030, 0.024, 0.016), twilight
(0.022, 0.014, 0.034), nocturne (0.008, 0.012, 0.030), aurora (0.006, 0.024, 0.022), outer (0.002, 0.002, 0.004), radius
1, falloff 1.5.

| Tier | Film share | Pulse amplitude | Rhythm | Glow (threshold, knee, intensity, radius, quality) |
|---|---|---|---|---|
| 0 | 0.40 | 0.20 | 0.05 | 0.55, 0.5, 1.0, 8, half |
| 1 | 0.40 | 0.20 | 0.05 | 0.55, 0.5, 0.9, 6, half |
| 2 | 0.25 | 0.12 | 0.05 | 0.55, 0.5, 0.8, 4, quarter |
| 3 | 0 (none) | 0 (none) | 0.05 | none |

With the variety applied: the fading part of the ghost weight scaled by 0.85 … 1.15 (the weight stays in 0.35 … 1);
present emission 0.8 … 1.2 times its level; transition 16 … 20 frames and beat period 218 … 267 frames; the glow
intensity is not scaled (no variety names it), so it stays at most 1.0 ≤ 1.5. The pulse modulates only the capped colour
of past echoes (A2);
the present echo breathes by the rhythm alone, so its emission's trough is presentLevel · 0.8 · 0.95 = 0.4256 and its
crest presentLevel · 1.2 · 1.05 = 0.7056; with the capped echo under it a present echo at rest lies in 0.5691 … 0.9556
(the levels that fit 0.55 … 0.96 are 0.5349 … 0.5635, §Model predictions).

**Classes.** With base = `LitShading.base`, spec = `LitShading.specular` as a grey, c_k the linear colour
of pendulum k, Y(c) its Rec. 709 luminance, lamp(c, a, k) = `LitShading.lamp`, cap(x, m) = `LitShading.capLuminance`,
night = the palette backdrop's inner colour:

- bed: cap(lamp(slate, bedAlbedo, bedCore), 0.07); shadow: cap(slate · 0.5 · bedAlbedo · base, 0.02);
- brass: cap(lamp₀(brass, brassAlbedo, brassCore) + brass · spec, 0.25), lamp₀ the shared lamp with specular 0 (the
  highlight takes the metal's colour); steel: cap(lamp(steel, steelAlbedo, steelCore), 0.25);
- bob: cap(`GlassShading.colour`(tint(frosted, c_k, bobTint), film at filmShare, thickness by height (A5), edge power
  0), 0.25);
- glyph (tags, dial glyphs, unlit marks): cap(lamp(c_k, 0.30, dimLevel), 0.25);
- markLit: glyph + (c_k ÷ Y(c_k)) · markLevel · on-mark weight, uncapped;
- rail and cursor: cap(lamp(frosted, 0.30, dimLevel), 0.25);
- sectorHeld: cap(lamp(sand, 0.30, heldCore · slot gain), 0.25); sectorFree: the uncapped brass · slot gain, capped 0.25
  (slot gain is slotGain in the slot in use, else 1);
- echo: cap(tint(night, L, w · echoShare · pulse), 0.25) + (c_k ÷ Y(c_k)) · presentLevel · ghostGlow · p · breath, w the
  ghost weight of clarification 5 (echoOpacity inside it, M3), L = lamp(m, 0.30, dimLevel) with m = tint(c_k, frosted,
  glassTint) + (tint(c_k, sand, sandTint) − tint(c_k, frosted, glassTint)) · sand(t), sand(t) = clamp(τ − t, 0, 1) (A1),
  and pulse the shared wave's gain at amplitude pulseAmplitude · sand(t) (A2);
- ringSynced: cap(lamp(c_k, 0.30, 0), 0.25) + (c_k ÷ Y(c_k)) · ringLevel, the sum uncapped; contact:
  cap(lamp(tint(steel, red, 0.8), 0.30, dimLevel), 0.25);
- backdrop: the palette's `RadialGradient.color(at: q)`;

every class is then `LitShading.fitted` and `LitShading.encode`. Glowing emission is normalised by the colour's
luminance (the R03-G16-05 clarify Q7 precedent), so every palette colour blazes equally.

**Canonical encoding.** Line "pt-look 1"; the constants line (`LookEncoding.constantsLine` of brass, steel,
frosted, sand, slate, red, lamp albedo, cap, bed cap, shadow cap, rim power, rim intensity, glow threshold, film edge
power, pivot height, rod span, tick pitch, band origin); then per tier: tier, `LitLight.encodingFields`, bedAlbedo,
brassAlbedo, steelAlbedo, bedCore, brassCore, steelCore, bobTint, sandTint, glassTint, echoShare, ghostLife, ghostCurve,
ghostFloor, presentLevel, markLevel, ringLevel, dimLevel, heldCore, slotGain, filmMin, filmMax, filmIndex, filmShare,
pulseLength, pulseAmplitude, rhythmAmplitude, beatPeriod, transitionFrames, the five palettes' stops and the five
backdrops' `encodingFields` in palette order (brass, sandglass, twilight, nocturne, aurora, the order of `varietySpec`),
`GlowSetting.encodingFields`.

### Nonfunctional guardrails

- Determinism: the look, twin, codes, states, blend, backdrop and governor use no time, randomness, seed or noise; the
  frame index (beat and transition frame) is the only animation input; equal inputs give equal pixels on one runtime
  and within 2/255 across runtimes; forward and mirrored backward transition frames are byte-equal on one runtime.
- Cost: the twin and state derivation are O(parts + records) per snapshot; coded copies O(part vertices) per changed
  part, kept by the shared `CodedPartCache`; a toggle recodes at most the toggled pendulum's dial and pendulum parts
  and the verdict (its echoes mesh is rebuilt too and carries no codes), a new tick the cursor and the pendulum parts
  whose position changed (the R03-G19-04 cache rule);
  a transition frame changes uniforms only.
- Portability: GLSL ES 3.00 through the shared expansion (`#version 300 es` written by the shared `ShaderLibrary`), no
  extension beyond those R03-F02 proved on both runtimes, plain uniforms (no uniform buffer); at most 32 uniform vectors
  per program (the limit the tests assert; the declared lists of contracts/shaders.md need at most 19: dial 19, echoes
  18, pendulum 16, marks 15, verdict 14, machinery and cursor 10, backdrop 5), inside the ES 3.00 minimum of 224
  fragment and 256
  vertex uniform vectors. Counting rule: the sum over the program's active uniforms (`ShaderProgram.uniforms`) of array
  size times matrix columns (1 for a scalar or vector), without the vertex-only `u_mvp`; the simulator tests assert it
  per program (iOS 27.2 here, iOS 26.5 at X-R03-G19) and print `PROBE uniform-vectors <program> <count>`. Loop and
  branch bounds in the
  shaders are constants (at most 8 sectors, 4 dials).
- Memory: beside the R03-G19-04 meshes, at a 1,290 × 2,796 px view a frame holds the effect scene target (about 14 MB),
  an owned colour and depth target (about 29 MB), at tier 0 two half-size blur targets (about 14 MB) (the R03-G16-05
  arithmetic) and the coded copies of the marks, dials, pendulums, cursor and verdict (echoes are not copied; at most
  5,463 vertices at the rules bound on detail row 0, 174,816 bytes at 32 bytes per vertex); all released on a memory
  warning.
- Test time: the new host suites spend at most 30 s of test time; CI group e (`.github/workflows/ci.yml:332`, filter
  `PendulumTimeglass` alone; last mirror 143.3 s, `R03-G19-04.ci-mirror-e`) is re-measured at implement: above 432 s
  the record notes a warning, past 459 s the heaviest suite's game moves to the next free group rather than a test
  being shortened. No soak or long replay run; flash and pulse checks are one beat period (240 frames) at 128 × 128 and
  one 60-frame worst-case transition sequence.

### Key Entities

- **TimeglassLook / TimeglassLookTable**: the look of one tier (above); the four tiers and their digest.
- **TimeglassPalette / TimeglassVariety**: the five palettes (pendulum colours and backdrop) by curriculum name; the
  entry's three checked variety values (neutral 1, 1, 1 outside the curriculum).
- **TimeglassPresent**: τ at rest or during a transition (the lower tick and the eased share of the step), computed by
  the shared `TickBlend`, which mirrors a backward frame and keeps no direction (clarify Q1).
- **TimeglassPartCodes**: the coding rules of the marks, dial, pendulum, cursor and verdict parts and the echo band
  rule.
- **TimeglassStateUniforms**: presence, ghost sides, Δ_k, slide, turn, held sectors, slot in use, on-mark weights and
  verdict kind of one snapshot and τ, from its records.
- **TimeglassShading (CPU twin)**: the colour of each class, the backdrop colour and the deformed vertex positions.
- **PendulumTimeglassLitDrawing** (iOS): draws a snapshot lit, with codes, states, beat, transition and backdrop,
  through the glow, and falls back to `PendulumTimeglassGeometryDrawing`.

## Success Criteria *(mandatory)*

### Measurable Outcomes

- **SC-R03G1905-001**: GPU shading equals its CPU twin within 2/255 per channel over a 64 × 64 parity grid for each of
  the 15 surface classes (bed, shadow, brass, steel, bob, glyph, markLit, rail and cursor, sectorHeld, sectorFree,
  echo past, echo present, echo future, ringSynced, contact) and the backdrop in each of the 5 palettes (20 grids), and
  deformed pendulum and cursor vertices project within 0.5 px of the twin's over a grid of τ, on iOS 27.2 (iOS 26.5 at
  X-R03-G19, A3).
- **SC-R03G1905-002**: In 5 of 5 tier-0 still scenes at rest, drawn again at 512 × 512 px (the stored stills stay 256 ×
  256) with pulse and rhythm amplitudes 0 and measured before the glow pass over masks of at least 4 px, present echoes,
  lit marks and rings are each above every capped class, brass and bobs above the bed, the bed above the shadows, and
  every measured part except the shadows above the backdrop (M5); classes whose masks are smaller are printed as
  skipped, and a class of this order that is skipped in every scene that holds it fails the test. The same order holds
  for the future echoes, which only the drawn checks pt-058 (N = 18, frame 9) and pt-093 hold.
- **SC-R03G1905-003**: Over the 200 curriculum scenes (100 levels × start and target at their focus ticks) and every
  tick 0 … H of the five still levels, 100 % of coded vertices decode to their badge, sector, glyph, piece, pointer or
  ring, 100 % of echo vertices decode to their tick by the band rule (also all 121 ticks of `r03-g19-wide`), and 100 %
  of held-sector, slot, on-mark and verdict states equal the records.
- **SC-R03G1905-004**: For every adjacent tick pair of the 100 curriculum target runs at every N in 16 … 20, forward
  frame i and backward frame N − i give bit-equal τ, Δ_k, slide and turn (100 %; the direction-of-travel form's
  mismatches are printed for comparison); at every transition end the deformed centres equal the next snapshot's within
  1e-12; at both ends of every step every vertex of the deformed rod has its undeformed distance from the axis (0.03 on
  the side rings) within 1e-12 (A4); the pt-058 mid-transition pair at the fixed N = 18 (frame 9, τ = 0.5) is byte-equal
  on iOS 27.2 (iOS 26.5 at X-R03-G19, A3).
- **SC-R03G1905-005**: In 5 of 5 tier-0 still scenes drawn at 1,024 × 1,024 px (amended 2026-12-26, tasks A33: 512 px
  before; those gains are printed and not judged) the glow raises the mean linear luminance of
  the 4-px band outside the present echoes', lit marks' and rings' silhouettes by at least 0.02 (at 512 × 512 px the
  model estimated 0.0218 … 0.0373 and iOS 27.2 measured 0.0073 … 0.0299, least at pt-081); backdrop pixels farther than
  16 px from every
  part stay below 5 % luminance; at tier 3 the band's mean changes by less than 0.005; in the CPU twin every glowing
  class at rest (presence and on-mark weight 1) lies in 0.55 … 0.96 face-on over all 20 palette colours, the stored
  variety extremes and a beat period, and every capped class stays at or below its cap.
- **SC-R03G1905-006**: Over one beat period (240 frames at 128 × 128 px) and over 60 frames of transitions alternating
  between two ticks at the shortest length (16 frames), both on pt-033's target, the alternation between ticks 2 and 3
  (the curriculum's largest region change between two ticks), no 8 × 8 region shows more than 3 flashes in any 60-frame
  window (WCAG 2.x general flash threshold) by the shared flash counter, and the alternation's largest region change is
  printed and at least 0.1, so the counter had something to count; with Reduce Flashing the glow intensity is half
  and the flash-limit pass runs; with Reduce Motion two frames at different frame indices are byte-equal and a tick
  change cuts.
- **SC-R03G1905-007**: The look-table digest is equal on the host and iOS 27.2 (the third platform, iOS 26.5, at
  X-R03-G19, A3); the tier count
  is 4 and equals `TimeglassSceneDetail.table.count`; at least 12 invalid looks are refused with `r3-g19.look`, each
  naming its field; a forced shader failure draws the flat fallback; 0 leaked GPU objects after release; 0 changes to
  the play fingerprint; the five R03-G19-04 scene digests are unchanged.
- **SC-R03G1905-008**: 5 lit stills are stored with `SHA256SUMS` on iOS 27.2; the iOS 26.5 five and the bound of 2/255
  per channel between the runtimes belong to X-R03-G19 (A3); the pt-058, pt-049 tick-8, pt-093 and pt-008 checks show
  the classes they hold, among them the future echoes that no stored still holds; the lift (clarify Q1)
  passes its tests, the API baseline grows by exactly its contract's lines, the seven-step reference regression passes
  in two chunks; the CI group e mirror stays within 459 s; the lit frame's GPU cost is measured on devices only, never
  claimed from a simulator.
- **SC-R03G1905-009**: In a host test the bob's film thickness is 240, 360 and 480 nm within 1e-9 at y 0.40, 0.62 and
  0.84 and stays inside 240 … 480 nm outside that height range (A5).

## Model predictions

Computed on 2026-12-26 by read-only scripts while drafting and by the independent model `g1905` at clarify, over the
committed resource (`PendulumTimeglassCurriculum.json`, file SHA-256
`9eb661fdb37f475354071041845024f08129cfcb46c791276fe1d0f02bfa0b75`) and the committed source; values are facts unless
marked proposal:

- Curriculum: 1, 2, 3 and 4 pendulums in 20, 40, 24 and 16 levels; horizons 3 … 12 (3, 14, 23, 13, 8, 10, 15, 10,
  3, 1 levels for H = 3 … 12); largest amplitude 1, 2, 3 in 5, 58, 37 levels; 65 locked pendulums; at most 44 echoes
  in one scene (4 × 11), 1,812 echoes over the 100 levels at one schedule; rules bound 484 echoes (4 × 121).
- Still levels (palette; width, pendulums, horizon, loop, window, locked): pt-001 nocturne (4, 1, 10, 2, 10 … 10,
  none); pt-021 aurora (11, 2, 5, 4, 5 … 5, pendulum 1); pt-041 sandglass (10, 2, 10, 3, 10 … 10, none); pt-061
  nocturne (11, 3, 5, 4, 4 … 5, pendulums 0 and 1); pt-081 aurora (19, 4, 5, 4, 5 … 5, pendulum 3). The stored stills
  hold three palettes; pt-093 (twilight) and pt-008 (brass) are the drawn checks for the other two.
- Counterexample levels: pt-058 nocturne (width 7, 2 pendulums, horizon 6, loop 3, start `-|0,1|-`); pt-049 aurora
  (width 7, 2 pendulums, horizon 8, loop 4, target `0,1|0,1|0,1|0`).
- Reversible blend (Swift `ease(.sine, .inOut)` transcribed): the canonical form τ = a + ease(i ÷ N) with mirrored
  backward frames is bit-equal by construction (i ÷ N is the same division); the direction-of-travel form (backward
  frame N − i as (a + 1) − ease((N − i) ÷ N)) differs from the forward value in 176 of 11,400 frame pairs (N 16 … 20,
  lower ticks 0 … 119, frames 0 … N), the first at N = 16, a = 0, i = 3 (0.08426519384872738 against
  0.08426519384872733); the mirrored form differs in 0 of 11,400. Over the 674 transitions of the 100 target runs
  (64,030 frame pairs) the mirrored form differs in 0 and the direction-of-travel form in 5,794. A held bob never has Δ
  ≠ 0 and a free one never Δ = 0. Stored paces give N 16, 17, 18, 19, 20 in 4, 33, 28, 24, 11 levels and beat periods
  218 … 265 frames (218 … 267 over the variety range).
- Echo band rule: every echo vertex lies within 0.12 of z_t (sphere radius 0.12, box half edge 0.10), ticks are 0.5
  apart, so (0.20 − z) ÷ 0.5 lies within 0.24 of t and rounds to it (605 checks over ticks 0 … 120, 0 mismatches in
  double and in single precision); the code range of every coded part is 0 … 8 (dial glyph code L ≤ 8), below the scale
  16.
- Proposed palette stops' linear luminance (proposal): brass 0.517, 0.378, 0.767, 0.239; sandglass 0.610, 0.475, 0.364,
  0.548; twilight 0.496, 0.377, 0.720, 0.364; nocturne 0.596, 0.675, 0.665, 0.462; aurora 0.705, 0.465, 0.663, 0.406
  (overall 0.239 … 0.767, a 3.2-fold spread, hence the normalised emission of clarification 4).
- **Self-checks of the model** (`.autonomy/private/lead-scripts/g1905`, standard library only): it reproduces Color
  Vaults' pinned look digest (`5c9ae0cc…`), the curriculum file and catalog digests, and three R03-G19-04 digests (200
  scene records `616bd199…`, pt-001 records `c14dd812…`, 200 scene counts `ab655c67…`); 6 of 6 pass.
- **Glowing classes at rest**, face-on, over the 20 palette colours, the full variety ranges and a beat period: present
  echo 0.5691 … 0.9556 (presentLevel 0.56, window 0.5349 … 0.5635), lit mark 0.8017 … 0.93 (markLevel 0.68, window
  0.4283 … 0.71), synced ring 0.7022 … 0.95 (ringLevel 0.70, window 0.5478 … 0.71). In the five stills at their own
  variety with pulse and rhythm 0 the present echoes lie in 0.6676 … 0.8350. At half presence (τ = a + 0.5): emission
  0.2128 … 0.3528 per echo, 0.3542 … 0.6028 with its capped part; a mark at on-mark weight 0.5 lies in 0.4617 … 0.59.
- **Capped classes** at 256 bounding normals over eight views, tiers 0 … 3: none exceeds its cap (0 of 48 class and tier
  pairs); the shadow peaks at 0.0137. Top faces at the authored view: bed 0.0380, brass and free sector 0.0415, steel
  0.0465, held sector 0.0756, contact 0.2359, bob at least 0.1069 on tier 0 (0.0732 on tier 3), against the brightest
  backdrop centre 0.0251 (brass palette); the shadow's is 0.0010 (M5). On tier 3, without film, a bob's silhouette falls
  to 0.0185, below that centre; SC-002 measures tier-0 means. Front faces: bed 0.0598, brass 0.2461, steel 0.25, held
  sector 0.2354. Slot in use, top face: held 0.0756 to 0.1002, free 0.0415 to 0.0581.
- **Ghost weights** at echoOpacity 0.85, 1 and 1.15: 0.9025, 1 and 1 at age 0; 0.5453, 0.5798 and 0.6143 at age 3; 0.35
  from age 6 on.
- **Run lengths** (vertices per piece on detail rows 0, 1, 2, 3): dial sector 84, 60, 48, 36; badges (marks, dial
  glyphs, tags) circle 72, triangle 18, square 24, diamond 24 on every row; pendulum shadow 52, 40, 28, 20, rod 44, 44,
  22, 22, free bob 145, 101, 65, 37, locked bob 380, 212, 212, 92; cursor rail 44, 44, 22, 22, pointer 37, 37, 17, 17;
  synced ring 125, 95, 65, 45. Uncoded: contact frame 25; echo sphere 37, 37, 17, 17, echo box 24.
- **Coded copies**: 407,978, 316,058, 245,634 and 190,818 coded vertices over the 200 curriculum scenes on rows 0 … 3, 0
  run mismatches, top code 5; at the rules bound (4 pendulums of which 3 locked, 4 dials of 8 slots, 4 rings) 5,463,
  3,979, 3,201 and 2,317 vertices, 174,816 bytes on row 0; `r03-g19-wide` has 13,431 echo vertices on row 0.
- **States at the focus ticks over the 100 levels**: starts 236 present echoes, 59 lit marks, 0 rings, 19 contact
  frames, 81 unsynced verdicts, 420 of 881 sectors held, 109 of 236 slots in use held; targets 236 present echoes, 236
  lit marks, 236 rings, 0 contact frames, 100 synced verdicts, 474 of 881 sectors held, 122 of 236 slots in use held.
- **Uniform vectors per program**, the model's tighter packing: echoes 16, dial 16, marks 15, pendulum 14, verdict 14,
  machinery 11, cursor 10, backdrop 5. The plan's declared lists differ (§Nonfunctional guardrails, at most 19) and are
  the ones the tests count.
- **Checklist checks (2026-12-26, a scratch extension of the model; its digests are unchanged)**: A4, over the 12 reach
  pairs of the 100 levels and over d −6 … 6: side-ring vertices 0.03 from the axis within 3e-16 on every frame with the
  gain and the unclamped w, 0.0202 … 0.0446 with the plain shear, 0.0179 … 0.0342 with the gain and a clamped w; the
  normals stay perpendicular to the axis within 1e-16. A5: 240, 360 and 480 nm at y 0.40, 0.62 and 0.84; over the bob's
  visible half the luminance is 0.1259 … 0.25 on tiers 0 and 1, from 0.0908 on tier 2 and 0.0185 on tier 3. A1 and A2: a
  resting present echo, now always on the glass side and without pulse, lies in 0.6078 … 0.9556. The bed and the beam
  enclose every other part at every tick of the 100 levels, so the bounds and the camera do not depend on the tick.
- **Digests**: look table with the corrected values and the four core fields
  `79133aacc352d2eff4b1fcb7652b48272b0e4e6ab7c09d7fa02e6c39059c756d` (superseding the draft table's `56d090fd…`);
  prediction digest of the model's run `fd0873c85830850d8349dc8824283e15c823f2550d7db9053fbcab4e4b7cb695`; of its
  clarify extension (`clarify.py`: cores, classes, half presence, uniform counts, look digest)
  `409aae29d07356818259083b247bc78849ed681551908e20c2506068f771c694`, which supersedes the run's own class, uniform and
  look values where the two differ. The pinned look digest is set at implement from two agreeing host runs.

## Lessons applied up front

- **Probes print every promised field.** `PROBE pt-look-digest <hex>`; per still `PROBE lit-still <id> <runtime>
  sha256=<hex>` and `PROBE lit-order <id> <class> <mean> <pixels>` (or `skipped`); `PROBE glow-band <id> <gain>`;
  `PROBE flash steps <count> change <max>`; `PROBE coded row=<r> scenes=<n> vertices=<n> mismatches=<n>`; `PROBE
  echo-band row=<r> …` with the same fields; `PROBE deform <id> <px> <count>`; `PROBE contact <id> <ratio> <count>`;
  `PROBE recode <request> <codings> <builds>`; `PROBE shader-digest <program> <hex>` for the 8 expanded sources. The
  look suite prints `PROBE pt-codes …`, `PROBE pt-reversible …` and `PROBE pt-rod …`. The glow range by class and the
  class counts are asserted and not printed. The probe suite never fails, the tests assert.
- **Reasons that cannot fire are listed, each with its owning test:** `TimeglassLookError.codes` on any curriculum
  scene (totals match by the model; the codes sweep test); `VertexCode` "scale", "code" and "total" (scale 16 > code
  8; same test); `SurfaceShading.ghostFade` `.age`, `.life`, `.curve` for the standard table (age ≥ 0, life ≥ 1, curve
  1.5; the table test); `Palette` `.invalidPalette` for the five palettes (ids and stops valid; the table test);
  `TimeglassLookError` "amplitudeSum" (0.3 + 0.1 stays below its cap; `invalidLooksAreRefused`);
  `GlowSetting` "softStart" and "intensity" for the standard table (0.275 > 0.25; 1.0 ≤ 1.5; the table test);
  `RadialGradient` refusals for the five backdrops (channels ≤ 0.05; the table test); `LitLight` refusal for the
  standard light (the table test); `TimeglassVariety` refusal for every stored entry (ranges of R03-G19-03; the
  variety sweep test); a transition length below 16 after the pace (18 ÷ 1.1 rounds to 16; the pace test); the effect
  quota at 2,048 × 2,732 px (the drawing's quota test). Each is asserted, not assumed.
- **Quality tiers declared with the look.** The table's four tiers equal `TimeglassSceneDetail.table`'s four rows
  now (a host test), and the experience adapter's `qualityTiers` (created by a later gate) must equal them; that gate
  adds the `Core.qualityTiers == TimeglassLookTable.standard.looks.count` test (the X-A07 lesson).
- **Run-check argvs are argument lists only:** no `bash -c`, `python3 -c` or pipes; environment switches
  (`TEST_RUNNER_VC_WRITE_STILLS`) live in the shell environment; every argv path is relative.
- **Stills from the GL renderer** on the iOS 27.2 simulator (chosen by runtime, `sim-27.2`), built once; iOS 26.5
  (`sim-26.5`) at X-R03-G19 (A3); the host proves the twin, codes, states, blend and digest.
- **Order between emitting classes** is measured with pulse and rhythm amplitudes 0, over masks of at least 4 px, and
  every class compared stays below linear luminance 1 (the shared fit turns more into white).
- **Scene pins stay.** Nothing here edits the R03-G19-04 scene sources (`PendulumTimeglassScene.swift`,
  `PendulumTimeglassSceneCompiler.swift`), so its five pinned scene digests hold (`host-look-all` reruns them). Pendulum
  Timeglass has no `docs/apps/pendulum-timeglass/package-manifest.json` yet (only `stills/`); if a later gate adds one
  before this install, a packaged edit refreshes it in the same commit.
- **API baseline with the source.** The lift, its 8 baseline lines in `docs/api/visualcore-public-api.txt` (N
  declarations before, N + 8 after; N is read at T-R03G1905-001) and its tests are committed together.
- **Short tests.** No soak, endurance or long replay; one beat period at 128 × 128 for flashes; durations printed,
  never asserted on CI.

## Replay, invalid actions, UI and limits

- **Replay**: a replay (R03-G19-02 `PendulumTimeglassReplay`, PendulumTimeglassReplay.swift:81) gives the schedule per
  step; each frame is compiled by the R03-G19-04 cache and drawn with the same look, the beat of its frame index and
  the transition of its frame, so a replay looks the same on every run and a replay played backward shows the
  mirrored frames; nothing depends on wall-clock time. Evidence: the five still witnesses replayed to their target
  stills' digests and the blend checked over every adjacent tick pair of all 100 target runs; the other 95 levels'
  pictures bounded by arithmetic (the look is a pure function of records, look, τ and beat).
- **Invalid action**: refused by the rule kernel (`PendulumTimeglassPlay`, `ActionRejected`,
  PendulumTimeglassPlay.swift:51); the frame shows the unchanged state and no uniform changes. A tick outside the run
  is refused by the scene compiler (`r3-g19.scene`). An invalid look is refused with `r3-g19.look` before any GL call.
- **UI**: no controls in this feature; the quality tier comes from the governor (or a fixed tier in tests); the
  transition request (which tick, which direction), Reduce Motion and Reduce Flashing come from the presenter
  (R03-G19-06/07) and are taken here as inputs.
- **Limits**: glow intensity ≤ 1.5; beat period 60 … 720 frames; transition 0 or 16 … 60 frames; pulse plus rhythm
  amplitude ≤ 0.4; at most 4 pendulums, 4 dials of 8 sectors, 484 echoes, 4 rings, 9 codes per part; glow targets
  within the shared effect quota; four tiers; one code per vertex of the coded copies.
- **Accessibility**: Reduce Flashing halves the glow and adds the flash limit; Reduce Motion cuts transitions and
  holds the beat; pendulum identity is glyph and place first, colour second; held slots are tall and sand; the
  present is the cursor's place and the only glowing echo; past echoes stand on the viewer's side of the cursor rail
  and future ones behind it, so the side is read from place first, tint second; on-mark is a lit badge under the shadow
  (its corners, or its rim for the circle, show around the disc); synchronisation
  is rings, contact a square frame. The warning red is never the only signal: it appears only on the contact's square
  frame, never on a pendulum. Touch, focus and spoken descriptions belong to R03-G19-06 and R03-G19-07; all system
  accessibility audits wait for device testing.
- **Originality and licensing**: shaders and look are written in code over the shared library; no asset, texture,
  font or third-party shader; no generated or purchased art.
- **Paid content, privacy, no ads**: no network, purchase, tracking or advertising code.

## Counterexamples (real cases the look must catch)

1. pt-058 at its start (`-|0,1|-`) swaps two bobs between ticks 0 and 1 (positions 4, 5 then 5, 4; the only swap among
   the curriculum's contacts, R03-G19-04); the contact frame stands halfway, at X(4.5). A look that cross-fades the bobs
   or snaps them would show no meeting at all; the transition moves both bobs so that at τ = 0.5 they meet exactly at
   the red frame's x, and the forward and backward frames there are byte-equal. The entry's swingPace 1.0512 gives N =
   17,
   whose frames 8 and 9 lie at τ = 0.4539 and 0.5461, so the check fixes N = 18 and draws frame 9 (M7).
2. pt-049 at its target is `synced:7`, and at tick 8 both bobs stand on position 4. A look that derived a warning
   from positions at the shown tick would paint a solved run red when the player scrubs to tick 8; red comes only from
   the verdict record, which stays `synced:7`, so the rings keep glowing and no frame appears.
3. A transition written from the direction of travel (start + (end − start) · e(f)) gives backward frames that differ
   from the forward ones in 176 of 11,400 frame pairs (§Model predictions), and one driven by elapsed time differs run
   to run; either breaks "reversible" and makes a replayed still differ. τ is a function of (lower tick, frame, length)
   only, backward frames are mirrored, and Reduce Motion frames are byte-equal.

## Impossible states

A tier outside 0 … 3; a glow intensity above 1.5; a beat period outside 60 … 720; a transition of 1 … 15 frames; τ
outside [a, a + 1] during a transition or between two non-adjacent ticks; a forward and a mirrored backward frame that
differ; a moving held bob; a glowing echo other than at presence p > 0; two glowing echoes in one stack at rest; a lit
mark whose pendulum is off it at the present; glowing rings without a `synced` verdict record; a red part other than
the contact frame; a glowing contact; an echo below ghostFloor's weight; a sand sector whose dial flag is 0; a code
outside 0 … 8 or past its part's runs; a lit frame that changes the play fingerprint or a scene digest; a look digest
that differs between platforms; a GPU object kept after release.

## Rejection as a duplicate

This feature is rejected if it duplicates R03-F05 surface functions (rim, thin film, ghost fade), the R02-F07 emissive
pass or flash limit, the R03-G02-05 lighting or governor, the R03-G03-05 glow setting or lit part drawing, the
R03-G04-05 look encoding or travelling wave, the R03-G05-05 radial gradient, flash counter or light encoding, the
R03-G06-05 part code, glass and thin film, the R03-G06-06 lit drawing lifecycle or still probes, the R03-G10-05 program
table or flat-film glass, the R03-G16-05 lamp term, the shared easing curves or `Palette`, or the R03-G19-04 scene
compiler, cache or flat drawing; or if it puts a piece a second game would copy into the Pendulum Timeglass targets
instead of VisualCore; or if its look restates another game's look under a new name: Color Vaults' pools, hue tiles
and tube sweep, Photon Orchard's look (R03-G17-05) or any earlier round-three look. The ghosts with sand and glass
sides, the lit marks around shadows, the brass machinery and the reversible tick transition are this game's own. A
new shared piece goes to VisualCore with a CPU twin where it has GLSL, `///` docs, tests, an API baseline update and
the reference regression.

## Exit gates

- Specify, clarify, plan, checklist, tasks, analyze, implement and converge run with their skills; converge repeats
  until nothing is appended.
- Run-checks (the 44 of plan §Run-checks, exact argvs there), among them: `probe` (run lengths, bands, camera, bob and
  mark widths, undeformed rod radius, still counts; class footprints are printed by `lit-order` in `stills-27-x`),
  `host-look` and `host-look-a2` (two agreeing host runs before the digest is pinned; they hold the rod-radius check of
  A4 and the film check of A5), `host-look-pin`, `host-look-all` (look and scene suites together, the five scene digests
  unchanged), `sim-build-27-x`, `sim-27-look-x` (parity, digest, uniform vectors), `sim-27-safety-x` (flashes, fallback,
  leaks), `stills-27-x` (stills, transition pair), `stills-copied-27` and `stills-sums-27`, `ci-mirror-e` (within 459 s,
  a warning above 432 s), `documented-decls`, `type-check-scan`, `docs`, `baseline`, `script-tests-a`, `script-tests-b`,
  `script-tests-c`, `catalog` last; for the lift `host-params` (its tests), `api`, `documented-api`, `reference-1` and
  `reference-2-x`. The iOS 26.5 parity, digest, stills and cross-runtime comparison (2/255) are X-R03-G19's (A3).
- Evidence types: exact command exit (every check through `migration_ledger.py run-check`), source hash (the commit
  each check ran on, the pinned look digest), independent replay proof (the model's prediction digest and its values
  re-measured by the probe), simulator xcresult and the GL stills (PNG with SHA-256, iOS 27.2; iOS 26.5 at X-R03-G19,
  A3). Signed device samples belong to the device campaign after ImplementationLock-100; no figure here is a device
  measurement.
- The gate is sealed and recorded; README.md and `docs/automatedtesting.md` updated with the record.

## Files

- `Packages/ExperiencesRound03/PendulumTimeglass/Scene/PendulumTimeglassLook.swift`: look, palettes, variety, table,
  digest, refusals.
- `Packages/ExperiencesRound03/PendulumTimeglass/Scene/TimeglassShading.swift`: the CPU twin of the classes, the
  backdrop and the vertex deformation.
- `Packages/ExperiencesRound03/PendulumTimeglass/Scene/TimeglassPartCodes.swift`: codes, the echo band rule, τ and the
  state uniforms.
- `Packages/ExperiencesRound03/PendulumTimeglass/SceneTests/PendulumTimeglassLookTests.swift` and
  `PendulumTimeglassLookProbeTests.swift`: host tests and the non-failing probe.
- `Packages/ExperiencesRound03/PendulumTimeglass/Experience/PendulumTimeglassShaders.swift`: the GLSL sources.
- `Packages/ExperiencesRound03/PendulumTimeglass/Experience/PendulumTimeglassLitDrawing.swift`: lit drawing,
  transition, backdrop, glow and fallback.
- `Packages/ExperiencesRound03/PendulumTimeglass/ExperienceTests/PendulumTimeglassLookParityTests.swift` (parity),
  `PendulumTimeglassLitStillTests.swift` (stills, transition pair, drawn checks) and
  `PendulumTimeglassLitSafetyTests.swift` (safety, fallback and leaks, run without the still write switch).
- `docs/apps/pendulum-timeglass/stills-lit/ios27/`: five lit PNGs and `SHA256SUMS` (`.../ios26/` at X-R03-G19, A3).
- The lift (clarify Q1): `Packages/VisualCore/Sources/VisualCoreParameters/TickBlend.swift` and
  `Packages/VisualCore/Tests/VisualCoreParametersTests/TickBlendTests.swift`; edits to
  `docs/api/visualcore-public-api.txt` and `Packages/VisualCore/README.md`. No GLSL file: the GPU receives τ as a
  uniform.
- Edits: `Packages/ExperiencesRound03/Package.swift` (PendulumTimeglassScene gains VisualCoreShaderSource,
  VisualCoreEffectsGraph, VisualCoreParameters and VisualCoreDiagnostics; its tests also VisualCoreTestSupport; the
  Experience target and its tests the same four and VisualCoreEffects, iOS only, as Color Vaults' targets); README.md
  and `docs/automatedtesting.md`.

## Assumptions

- The flat colour roles of R03-G19-04 stay for the fallback; the lit drawing replaces them with the classes above.
- The shared emissive pass and flash limit are sufficient; the backdrop is drawn in the scene pass before the parts,
  not as post-processing; there is no fog pass (the ghost fade toward the night plays the "depth-layer fog" of the
  round-three recipe).
- Frame budget of the governor: 1/60 s (60 frames per second; the unit is seconds); device thresholds are set in the
  device campaign.
- The frame index, the transition request, Reduce Motion and Reduce Flashing come from the presenter (R03-G19-06/07);
  until then the tests drive them directly. A cut (Reduce Motion or a jump of more than one tick) has no transition to
  slow a fast back-and-forth, so the 3-flash limit then rests on the request rate: carried forward to R03-G19-06, whose
  scrub must leave at least 10 frames between two cuts (6 changes, 3 flashes, in 60 frames).
- The design's "snapshot every 120 ticks" is the rules' history bound; the look draws the run the scene records
  (horizon ≤ 120) and adds no snapshot of its own. The visual replay golden with seed `887b3cb85fa4` is R03-G19-09's.
- Stills are simulator evidence only; device appearance and performance wait for the device campaign.
