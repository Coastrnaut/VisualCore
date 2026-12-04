# Feature Specification: R03-G03-05 — Prism Symphony: GLSL lighting and post-processing visual signature

**Feature Branch**: `r03-g03-05-glsl-lighting-and-post-processing-v` (spec directory only; work on `main`)

**Created**: 2026-12-04

**Status**: Draft

**Ledger gate**: R03-G03-05 (migration ledger, game feature of experience R03-G03) · FR-R03G0305-###,
SC-R03G0305-###, T-R03G0305-###

**Input**: the archived R03-G03-05 `/speckit-specify` prompt (round3.md line 3610) with the canonical overrides of
the invocation. Product intent: "Combine three color waveforms into a target spatial chord." Feature contract:
"Implement original GLSL ES shader pipeline, real renderer hero scenes, safe bloom, adaptive visual quality." Hero
art: rotating spectral wave tubes and rhythmic animated glow; GLSL hue transforms, procedural glass polygons, spline
light tubes and glow. Math basis: discrete hue index h ∈ Z₁₂ with edge transfer h_next = (h + δ) mod 12.

Canonical overrides:

- **Packaging (ADR-0009).** This feature adds sources to the existing `PrismSymphonyScene` and
  `PrismSymphonyExperience` targets of `Packages/ExperiencesRound03` (experience R03-G03 only). It adds no app
  target, bundle identifier, scheme or store listing; the app does not link the experience before its integration gate
  X-R03-G03. The experience is premium; entitlement comes from the shared purchase controller, untouched here.
- **No new renderer.** Everything is drawn through the existing OpenGL ES → ANGLE → Metal path with the shared
  adapters: the shader mesh drawing of VisualCoreRendering, the shared GLSL library (`vc/lighting.glsl`,
  `vc/surface.glsl`, `vc/spectral.glsl`, `vc/color.glsl`), and the shared emissive post-processing pass with its flash
  limit (VisualCoreEffects) inside the shared `EffectScene`.
- **Maximal reuse (owner ruling, 2026-12-03).** The base lighting (`LitShading`, `LitLight`, `vc/lighting.glsl`) and
  the frame-time governor (`FrameTimeGovernor`) lifted in R03-G02-05 are used as they are. Look machinery that Ripple
  Clockwork (R03-G02-05) and Harmonic Helix (R03-G01-05) hold privately and that this game would otherwise copy a
  third time is proposed as shared VisualCore API: a checked glow setting that builds the emissive graph with the
  Reduce Flashing rule, a keyed lit part drawing (per-key shader renderers by class, an owned depth target, the
  context-generation ownership and the retire rule), and a Z₁₂ hue-wheel colour with its GLSL twin. Ripple Clockwork
  and Harmonic Helix are not rewritten (completed work stays completed).
- **Device-only items:** frame time, thermal behaviour and the look on D1–D3 (after ImplementationLock-100).
  **Owner-only items:** none.
- **Prior completions (traceability, the last two):**
  - R03-G03-03 (pass 2026-12-03): the 100-level curriculum (bundled, pinned digest; each entry a level, its start and
    its target prism setting).
  - R03-G03-04 (pass 2026-12-04): `PrismSymphonySceneCompiler` (voice spline light tubes, keyed glass prism
    extrusions with inset bridges, chord rings, inset and bent link tubes, colour roles, a pinned scene digest per
    curriculum still), `PrismSceneLayout`, the `SphereFraming` camera, the shared `PartMeshDrawing` and
    `ProjectedCoverage`, and the iOS `PrismSymphonyGeometryDrawing` (unlit, with depth, five GL stills per runtime,
    identical bytes on iOS 27.2 and 26.5).
- **Shared features reused (never forked):** R03-G02-05 `LitShading`/`vc/lighting.glsl` and `FrameTimeGovernor`;
  R03-F05 `vc_rimEmission` and `vc_thinFilm` with their CPU twin `SurfaceShading`; R02-F10 `PerceptualColor` with
  `vc/spectral.glsl` (OKLCh hue rotation); R02-F07 emissive pass and `flashLimit`; `ShaderMeshRenderer`;
  `StillCapture`; `ProjectedCoverage`; the core's `PrismSymphonyField.judge` (hues and sounded junctions).

## Clarifications

### Session 2026-12-04

Resolved autonomously (owner rule: no routine questions), recommended option first; rejected alternatives recorded.
Checked read-only against the shared API: `Mesh` (positions, normals, uvs, indices; no colour stream),
`ShaderMeshRenderer` (streams `a_position`, `a_normal`, `a_uv`), `PerceptualColor.intoGamut(oklch:)` and
`rotateHue(sRGB:by:)` with `vc/spectral.glsl` (`vc_hueRotate`) in VisualCoreParameters (a target with no
dependencies, so it cannot name `HueStep` of VisualCoreMath), `EffectGraphDescription` in VisualCoreEffectsGraph,
`PartMeshDrawing` in VisualCoreRendering, and Ripple Clockwork's `ClockRippleSheet` (a colour parameter carried in
uv.x, evaluated in the shader).

- Q: How does a voice tube vertex carry its hue to the shader? → A: on the CPU, as uv.x = fractional hue step ÷ 12
  (0 … 1) written into a copy of the voice tube mesh, as Ripple's sheet carries its height; the shader turns it into
  the hue-wheel colour with the shared GLSL twin, and the host twin reads the same uv. A setting change therefore
  changes the voice meshes' uvs and rebuilds only the voice parts whose hues changed. Rejected: uniform arrays of
  section break points (up to 24 prisms per voice, a variable uniform count) and a new per-vertex colour stream (a
  change to the shared `ShaderMeshRenderer` and `Mesh`).
- Q: Does the travelling wave shift the hue or only the brightness? → A: brightness only: the wave and the rhythm
  modulate the voice core gain; the hue a section shows is always the field's hue. Rejected: a hue-rotating wave
  (would show hues the rules do not give, an impossible state of this spec).
- Q: Is the glass of the prisms transparent? → A: no; opaque, drawn with depth like every part, its glass read from a
  Fresnel rim light and thin-film iridescence. Rejected: premultiplied transparency (needs back-to-front sorting of
  overlapping prisms and voices every frame and breaks the single depth-tested pass).
- Q: Must the lit stills be byte-identical across iOS 27.2 and 26.5? → A: no; each runtime's PNGs and SHA-256 are
  stored and every pixel may differ by at most 2/255 per channel between the runtimes' images of the same level (the
  blur's float rounding is not guaranteed equal; Ripple Clockwork's and Harmonic Helix's lit stills used the same
  rule). The look-table digest must be equal everywhere. Rejected: byte equality.
- Q: Where do the three shared lifts live and what do they take? → A: the glow setting (`GlowSetting`) beside the
  effect graph in VisualCoreEffectsGraph, building the `emissive` graph with the Reduce Flashing rule; the hue wheel
  (`HueWheel`) in VisualCoreParameters beside `PerceptualColor`, taking a fractional step and a step count (12 for
  Z₁₂) as numbers so the target keeps no dependency, with its GLSL twin `vc/hue.glsl` (built on `vc/spectral.glsl`);
  the keyed lit part drawing (`LitPartDrawing`) beside `PartMeshDrawing` in VisualCoreRendering. Rejected: a
  `HueStep` parameter (adds a dependency from VisualCoreParameters to VisualCoreMath) and keeping game copies (owner
  ruling).

## Product meaning

The look is what makes Prism Symphony recognisable: three luminous light tubes, one per voice, run through floating
glass prisms on a dark stage. Each tube section shines in its current hue on a twelve-step colour wheel; inside a
prism the colour turns by the prism's transfer, so the player sees the hue arithmetic happen. A slow spectral wave
travels along each tube and a gentle rhythmic glow breathes with it. Where the three voices meet at a junction, the
chord ring lights in the mixed colour of the chord when it sounds and stays a dim ghost when it does not. The glass
prisms shimmer with thin-film colour and a bright rim. This feature lights the meshes of R03-G03-04, adds the hue
colouring, the travelling wave, the rhythmic glow and the chord-ring state, and keeps the picture safe (no flashing)
and affordable on every quality tier. The picture only portrays the truth: nothing in the shading changes what the
rules judge.

## User Scenarios & Testing *(mandatory)*

### User Story 1 - Lit glass and luminous voices (Priority: P1)

The player sees three voice tubes glowing in their hues with a brighter rim, glass prisms as pale iridescent polygons
with a clear rim light, link tubes as dim matte grey, and chord rings as described in User Story 3, against a black
background.

**Why this priority**: this is the hero art and the game's identity.

**Independent Test**: draw the five curriculum stills (ps-001, ps-021, ps-041, ps-061, ps-081) at their target
setting through the GL path at tier 0 and measure each part class's masked pixels (`ProjectedCoverage`); compare GPU
shading with its CPU twin on a parity grid.

**Acceptance Scenarios**:

1. **Given** a compiled scene at tier 0, **When** it is drawn lit, **Then** the mean luminance order is voice tube >
   sounded ring > prism > link > background, and a part facing away from the key light is still visible (ambient),
   never pure black.
2. **Given** a grid of normals, view directions, hues and wave phases, **When** the GPU shading and its CPU twin are
   evaluated for each part class, **Then** they agree within 2/255 per 8-bit channel.
3. **Given** a prism part, **When** it is drawn, **Then** its rim (normal nearly perpendicular to the view) is brighter
   than its face-on centre and its colour shifts with the view angle (thin-film iridescence), on tiers 0 … 2.

### User Story 2 - Hue on the tubes (Priority: P1)

Each section of a voice tube shines in the hue the rules give it at that position; the colour turns inside each prism
by the prism's transfer, so changing a prism's setting visibly recolours every section after it.

**Why this priority**: "combine three colour waveforms" is the puzzle; the colours must tell the truth.

**Independent Test**: on the host, colour the voice tubes of every curriculum level at start and target settings and
compare each section's colour with the hue wheel colour of `PrismSymphonyField.hues`; in the stills, measure the mean
hue of each section's pixels.

**Acceptance Scenarios**:

1. **Given** a level and setting, **When** the tubes are coloured, **Then** every vertex of section k of voice v
   (outside the prism cross-over zones) carries exactly the hue-wheel colour of h(v, k).
2. **Given** a prism with transfer δ on voice v, **When** its cross-over is coloured, **Then** the colour runs from
   h(v, k − 1) to h(v, k) monotonically along the tube, the short way round the wheel (by δ mod 12 steps, or by
   −(12 − δ mod 12) when shorter; a transfer of 0 keeps the colour; a transfer of 6 turns forward).
3. **Given** a lit tier-0 still, **When** each section's masked pixels are measured, **Then** their mean hue (HSV of
   the mean sRGB colour) lies within 15° of that section's hue-wheel colour's hue.

### User Story 3 - The chord rings tell the chord (Priority: P1)

A sounded junction's ring glows in the chord's mixed colour; an unsounded junction's ring is a dim grey ghost below
the glow threshold. Solving the level therefore lights every ring.

**Why this priority**: the chord ring is the goal; the player must see which junctions already sound.

**Independent Test**: on the host, derive each ring's state from `PrismSymphonyField.judge` for start and target
settings of every curriculum level; in the stills (target settings, every ring sounded) measure ring luminance; in a
start-setting still measure an unsounded ring.

**Acceptance Scenarios**:

1. **Given** a judgement, **When** the ring states are derived, **Then** ring j is sounded exactly when junction j's
   sounding-root list is non-empty, and the derivation reads the judgement only.
2. **Given** a sounded ring, **When** it is shaded, **Then** its colour is the OKLab mean of its three voices' hue-wheel
   colours at the junction, with an emissive core that reaches the glow; **given** an unsounded ring, **Then** it is a
   neutral grey with luminance at most 0.25 and no emission.
3. **Given** a setting change that sounds a junction, **When** the next frame is drawn, **Then** only uniforms change
   for that ring (no ring mesh is rebuilt).

### User Story 4 - Travelling wave, rhythmic glow, safely (Priority: P1)

A spectral wave travels slowly along each voice tube and the tubes' glow breathes with a steady rhythm; bright parts
get a soft halo, yet the glow never washes out the frame and never flashes. Reduce Motion stops the movement; Reduce
Flashing halves the glow.

**Why this priority**: the moving wave and the glow are the signature; photosensitive safety is not optional.

**Independent Test**: draw the stills with and without the glow and compare the band just outside the tube
silhouettes; animate the beat over a short range and measure frame-to-frame luminance changes per region.

**Acceptance Scenarios**:

1. **Given** tier 0, **When** the glow runs, **Then** the 4-px band outside the voice-tube silhouettes gains at least
   0.02 mean linear luminance over the same frame without glow, and background pixels farther than 16 px from every
   part stay below 5 % luminance.
2. **Given** the beat animation, **When** 120 consecutive frames (one full beat period) are drawn, **Then** no 8 × 8
   pixel region flashes more than 3 times (a flash: opposing luminance changes of at least 0.1 each, darker state below
   0.8).
3. **Given** Reduce Motion, **When** frames are drawn, **Then** the beat is held at phase 0 and two frames are
   identical; **given** Reduce Flashing, **Then** the glow intensity is halved and the shared flash limit pass runs.

### User Story 5 - Adaptive quality, same picture everywhere, real hero stills (Priority: P2)

On every quality tier the game keeps its identity at a lower cost; the shared governor steps the tier with the frame
time. The same inputs give the same look settings everywhere, drawing never changes the game state, and the project
keeps real screenshots of the lit scene drawn by the GL renderer, not mock-ups.

**Why this priority**: the same app runs on every supported device; the visual regression (R03-G03-09) and the rules
depend on it.

**Independent Test**: a look digest pinned on the host and both simulators; one still per tier; the play fingerprint
before and after drawing; five lit PNGs per runtime with their SHA-256.

**Acceptance Scenarios**:

1. **Given** the look table, **When** tiers 0 … 3 are drawn, **Then** tier 0 has full shading, iridescence, the wave
   and glow; tier 3 has no glow, no iridescence and no travelling wave (the hue colouring and ring states stay); the
   colour roles and hue-wheel colours are the same on every tier.
2. **Given** the shared governor at tier t, **When** frames run over budget or recover, **Then** the presenter's tier
   follows the governor's level (shared rule, unchanged), and the look table's digest equals the pinned value on the
   host and both simulators.
3. **Given** the five curriculum levels at their target setting, beat 0, tier 0, **When** the still test runs with the
   write switch, **Then** five lit PNGs per runtime are stored with their SHA-256 under
   `docs/apps/prism-symphony/stills-lit/`, and the play state's fingerprint is unchanged by drawing.

### Edge Cases

- A voice whose path crosses no prism has one section and no cross-over; its tube is one hue.
- Two adjacent prisms on one voice closer than two cross-over lengths: each cross-over is shortened to half the gap
  so sections never overlap; a section of zero length shows only the cross-overs.
- A transfer of 6 (half the wheel): the cross-over turns forward by 6 steps (a fixed tie rule), never both ways.
- A junction whose three hues include two equal hues is never sounded (core rule); its ring is grey.
- A level with no links: the link class is absent and nothing else changes.
- A normal of zero length must not produce NaN colour; the shared base terms guard it.
- A view-size change or context loss rebuilds programs, colour buffers and glow targets; nothing partial is drawn.
- The glow targets exceed the effect memory quota at a very large view: the shared effect renderer refuses the graph,
  passes the scene through without glow and records the error; at the largest supported view (2,048 × 2,732 px) every
  tier's graph fits the default quota.
- A shader compile failure on a runtime: the drawing falls back to the unlit `PrismSymphonyGeometryDrawing` of
  R03-G03-04 and records the reason; nothing crashes.
- The hue colouring cannot be built for a voice (a part missing or a vertex outside the layout's span): that tube is
  drawn lit at its constant source hue h(v, 0) (analysis F1), the reason is recorded, and every other part still
  draws lit.

## Requirements *(mandatory)*

### Functional Requirements

- **FR-R03G0305-001**: The parts MUST be lit with one directional key light, a hemisphere ambient term and a specular
  highlight, in linear light, in GLSL ES programs of the experience compiled through the shared shader path; the base
  terms MUST be the shared `LitShading`/`vc/lighting.glsl` (no game copy).
- **FR-R03G0305-002**: Voice tubes MUST add the shared rim emission and an emissive core so their peak luminance
  exceeds the glow threshold; sounded rings MUST add an emissive core that reaches the glow; prisms MUST add the shared
  thin-film iridescence and rim light (opaque glass, clarification 3) and stay at luminance at most 0.25 apart from
  a rim highlight that stays below the glow's soft start; links and unsounded rings MUST NOT emit and are capped at
  luminance 0.25.
- **FR-R03G0305-003**: Every voice tube vertex MUST carry the hue-wheel colour of its section's hue h(v, k) from the
  core's field, with a monotone short-way cross-over inside each prism (User Story 2), carried as uv.x = fractional
  step ÷ 12 (clarification 1); the hue-wheel colour MUST come from the shared `HueWheel` with its GLSL twin
  (proposal), not a game table.
- **FR-R03G0305-004**: Chord ring state (sounded or not) and its colour MUST be derived from
  `PrismSymphonyField.judge` only, and MUST be passed as uniforms (no mesh rebuild on a state change).
- **FR-R03G0305-005**: A travelling spectral wave MUST modulate each voice tube's emission along the tube with a
  bounded amplitude, and a rhythmic glow MUST modulate the tubes' core gain, both from an integer beat (frame index
  modulo the beat period) and never from wall-clock time; neither changes a hue (clarification 2); Reduce Motion
  holds the beat at 0.
- **FR-R03G0305-006**: The shading MUST have a CPU twin evaluated from the same look settings; GPU and twin MUST agree
  within 2/255 per 8-bit channel on a parity grid for every part class on both simulator runtimes.
- **FR-R03G0305-007**: The frame MUST pass through the shared emissive pass configured from the tier's glow; no other
  post-processing is added. The glow setting, its checks (intensity ≤ 1.5, soft start above 0.25) and its graph with
  the Reduce Flashing rule (intensity halved, shared flash limit pass) MUST be a shared VisualCore type (proposal).
- **FR-R03G0305-008**: A look table MUST define tiers 0 … 3 (shading switches, wave, rhythm and glow parameters);
  colour roles and hue-wheel colours are the same on every tier; tier 3 has no glow, no iridescence and no wave.
- **FR-R03G0305-009**: The quality tier MUST come from the shared `FrameTimeGovernor` (unchanged), and the look table
  MUST have a SHA-256 digest of a canonical encoding, pinned in tests and equal on the host and both simulators.
- **FR-R03G0305-010**: Drawing MUST NOT change the play state (fingerprint unchanged) and MUST NOT feed back into the
  rules; colouring and ring states read the level, setting and judgement only.
- **FR-R03G0305-011**: GPU programs, colour buffers and glow targets MUST belong to the GL context that made them;
  they MUST be rebuilt after context loss or resize and released on a memory warning, with no leaked GPU objects; the
  keyed lit part drawing MUST be shared VisualCore code (proposal). A shader build failure MUST fall back to the unlit
  drawing of R03-G03-04 and record the reason.
- **FR-R03G0305-012**: Invalid look settings (non-finite values, out-of-range glow, wave or rhythm parameters, a tier
  outside 0 … 3, a beat period outside its range) MUST be refused with reason code `r3-g03.look`; five lit stills per
  runtime MUST be drawn off screen through the GL path and stored as PNG evidence with their SHA-256.

### Input schema (proposal)

`PrismLook` per tier: `tier` (0 … 3), the shared `LitLight` (key direction, intensity, sky and ground ambient,
specular power and intensity), `rimPower` (0.5 … 16) and `rimIntensity` (0 … 4) (shared ranges), `voiceCore` and
`ringCore` (emissive gains 0 … 4), `prismRim` (0 … 1, the glass rim light, analysis F2), `iridescence` (on/off), `filmThicknessNm` (100 … 1,000), `filmIndex` (1.2 … 2.0),
`waveLength` (0.5 … 8 world units), `waveAmplitude` (0 … 0.5 of the core gain), `rhythmAmplitude` (0 … 0.3 of the
core gain), `beatPeriod` (60 … 600 frames), `crossOver` (0.1 … 0.6 world units), and the shared glow setting (nil for
none, else threshold 0 … 16, knee 0 … 1, intensity 0 … 1.5, radius 1 … 16, quality 0 or 1; exposure 0 and tone map 0
fixed). Proposed tier values:

| Tier | Iridescence | Wave (length, amplitude) | Rhythm | Glow (threshold, knee, intensity, radius, quality) |
|---|---|---|---|---|
| 0 | on | 2.4, 0.35 | 0.15 | 0.55, 0.5, 1.0, 8, half |
| 1 | on | 2.4, 0.35 | 0.15 | 0.55, 0.5, 0.9, 6, half |
| 2 | on | 2.4, 0.30 | 0.10 | 0.55, 0.5, 0.8, 4, quarter |
| 3 | off | none (0) | 0.10 | none |

Beat period 120 frames on every tier (2 s at 60 frames per second); cross-over 0.3 world units.

**Hue wheel (proposal).** Hue step h ∈ Z₁₂ maps to the OKLCh colour L 0.72, C 0.13, hue angle 29° + 30° · h, brought
into the sRGB gamut by the shared chroma bisection (`PerceptualColor`, `vc/spectral.glsl`), in linear RGB. A
cross-over at fraction f ∈ [0, 1] uses the fractional step h₀ + f · d (d the short-way step count) on the same wheel.

**Wave and rhythm (proposal).** With x the tube vertex's position along the lanes (the layout's x axis), b the beat
(0 … beatPeriod − 1) and P the beat period: emission gain = voiceCore · (1 + waveAmplitude · sin(2π (x ÷ waveLength −
b ÷ P)) + rhythmAmplitude · sin(2π b ÷ P)). The gain changes by at most voiceCore · 2π (waveAmplitude +
rhythmAmplitude) ÷ P per frame.

### Key Entities

- **PrismLook / PrismLookTable**: the look settings of one tier (above); the four tiers and their digest.
- **Shared glow setting** (VisualCore, proposal): threshold, knee, intensity, radius, quality; its checks and its
  emissive graph with the Reduce Flashing rule, usable by every experience.
- **Shared hue wheel** (VisualCore, proposal): the linear colour of a `HueStep` or fractional step, with a GLSL twin.
- **Shared keyed lit part drawing** (VisualCore, proposal): per-key `ShaderMeshRenderer`s by class with an owned depth
  target, context-generation ownership and the retire rule, the lit counterpart of `PartMeshDrawing`.
- **PrismHueColoring**: the per-vertex hue colours of the voice tubes for a level and setting.
- **PrismRingState**: sounded or not and the chord colour of each ring, from the judgement.
- **PrismShading (CPU twin)**: the colour of a Prism part class from the shared base terms plus its emission rules.
- **PrismSymphonyLitDrawing** (iOS): draws a scene snapshot lit, with hue colours, ring states and beat, through the
  glow.

## Success Criteria *(mandatory)*

### Measurable Outcomes

- **SC-R03G0305-001**: GPU shading equals its CPU twin within 2/255 per channel over a 64 × 64 parity grid for each part
  class on 2 of 2 simulator runtimes.
- **SC-R03G0305-002**: In 5 of 5 tier-0 stills the mean luminance decreases in the order voice tube, sounded ring,
  prism, link, background, and every voice section's mean hue (HSV hue of the mean sRGB-encoded colour of the
  voice's masked pixels whose world x lies inside the section and at least one cross-over length from its ends) is
  within 15° of its hue-wheel colour's hue; sections with fewer than 20 such pixels are skipped and counted.
- **SC-R03G0305-003**: Hue colours equal the field's hues at 100 % of section vertices outside cross-overs, and every
  cross-over is monotone and short-way, over the 200 scenes of the curriculum (100 levels × start and target).
- **SC-R03G0305-004**: Ring states equal the judgement's sounded junctions in 100 % of the 200 curriculum scenes; every
  ring is sounded at every target setting; unsounded rings stay at luminance ≤ 0.25.
- **SC-R03G0305-005**: In 5 of 5 tier-0 stills the glow raises the mean linear luminance of the 4-px band outside the
  tube silhouettes by at least 0.02 over the same still without glow; background pixels farther than 16 px from every
  part stay below 5 % luminance; at tier 3 the band is unchanged.
- **SC-R03G0305-006**: Over 120 animated frames, no 8 × 8 region shows more than 3 flashes (WCAG 2.x general flash
  threshold); with Reduce Flashing the glow intensity is half and the shared flash limit pass runs; with Reduce Motion
  two frames at different frame indices are byte-equal.
- **SC-R03G0305-007**: The look-table digest is equal on 3 of 3 platforms (host, iOS 27.2, iOS 26.5); at least 6
  invalid look settings are refused with `r3-g03.look`; a forced shader failure draws the unlit fallback; 0 leaked GPU
  objects after release; 0 changes to the play fingerprint; the shared pieces pass their own VisualCore tests.
- **SC-R03G0305-008**: 5 lit stills per runtime are stored with their SHA-256 and differ between the runtimes by at
  most 2/255 per channel; the lit frame's GPU cost is measured on devices only, never claimed from the simulator.

## Replay, invalid actions, UI and limits

- **Replay**: a replay gives the setting per step; each frame is recompiled and drawn with the same look and the beat
  of its frame index, so a replay looks the same; nothing depends on wall-clock time.
- **Invalid action**: refused by the rule kernel (R03-G03-01); the frame shows the unchanged state.
- **UI**: no controls; the quality tier comes from the governor (or a fixed tier in tests).
- **Limits**: glow intensity ≤ 1.5; beat period 60 … 600 frames; wave plus rhythm amplitude ≤ 0.8 of the core gain;
  glow targets within the shared effect quota; four tiers; voice tube colours one RGBA per vertex (at tier 0 at most
  the scene's vertex budget of R03-G03-04).
- **Memory**: beside the R03-G03-04 meshes, at a 1,290 × 2,796 px view a frame holds the effect scene target (about
  14 MB), an owned colour and depth target (about 29 MB), the voice colour buffers (under 0.2 MB) and, at tier 0, two
  half-size blur targets (about 14 MB). All are released on a memory warning.
- **Determinism**: the look, shading, colouring, ring states and governor use no time, randomness or noise; the beat
  is the only animation input.
- **Accessibility**: Reduce Flashing halves the glow and adds the flash limit; Reduce Motion holds the beat; hue-wheel
  colours keep their hues on every tier; ring state is shown by brightness as well as colour, and shapes stay
  distinguishable without colour (tube, extruded polygon, torus, thin link). Hue glyphs for colour-vision support
  belong to the clue and accessibility features (R03-G03-07, R03-G03-08).
- **Portability**: GLSL ES 3.0 through the shared expansion; no extension beyond those R03-F02 proved on both runtimes.
- **Originality and licensing**: shaders and look are written in code from the shared library; no asset, texture,
  font or third-party shader.
- **Paid content, privacy, no ads**: no network, purchase, tracking or advertising code.

## Counterexamples (real cases the look must catch)

1. A cross-over that interpolates the hue index linearly from 11 to 1 runs the long way through ten colours instead of
   two; the short-way rule and the monotonicity check catch it.
2. An unsounded ring with an emissive core blooms like a solved one and lies to the player; ring emission is gated by
   the judgement and unsounded rings are capped below the knee's soft start.
3. A wave driven by wall-clock time makes a replay and a still differ run to run; the beat comes from the frame index
   and Reduce Motion stills must be byte-equal.

## Impossible states

A tier outside 0 … 3; a glow intensity above 1.5; a voice section coloured with a hue the field does not give it; a
sounded ring for a junction whose root list is empty; a lit frame that changes the play fingerprint; a look digest
that differs between platforms; a GPU object kept after release.

## Rejection as a duplicate

This feature is rejected if it duplicates R03-F05 surface functions, the R02-F07 emissive pass or the flash limit, the
R03-G02-05 shared lighting or governor, or the R02-F10 OKLCh hue rotation; or if it copies Ripple Clockwork's glow
settings or lit part machinery into the Prism targets instead of lifting them into VisualCore. A new shared piece goes
to VisualCore with a CPU twin where it has GLSL, `///` docs, tests, an API baseline update and the reference
regression.

## Exit gates

Host tests of the look table, twin, hue colouring and ring states; VisualCore tests of the shared pieces and the
public API baseline; parity, stills, safety, fallback and leak tests on iOS 27.2 and 26.5; CI command locally; the
reference regression in two chunks (VisualCore changes); docs check; script tests; converge clean; seal and record.

## Proposed files (not yet built)

- VisualCore (shared, clarification 5): `GlowSetting` with its emissive graph in VisualCoreEffectsGraph; `HueWheel`
  in VisualCoreParameters with its GLSL twin `GLSL/vc/hue.glsl` in VisualCoreRendering; `LitPartDrawing` in
  VisualCoreRendering; tests and README entries for each.
- `Packages/ExperiencesRound03/PrismSymphony/Scene/PrismSymphonyLook.swift` — look settings, table, digest, refusals.
- `Packages/ExperiencesRound03/PrismSymphony/Scene/PrismShading.swift` — the CPU twin of the Prism part classes.
- `Packages/ExperiencesRound03/PrismSymphony/Scene/PrismHueColoring.swift` — voice tube hue colours and ring states.
- `Packages/ExperiencesRound03/PrismSymphony/SceneTests/PrismSymphonyLookTests.swift` — host tests.
- `Packages/ExperiencesRound03/PrismSymphony/Experience/PrismSymphonyShaders.swift` — the GLSL sources.
- `Packages/ExperiencesRound03/PrismSymphony/Experience/PrismSymphonyLitDrawing.swift` — lit drawing and glow.
- `Packages/ExperiencesRound03/PrismSymphony/ExperienceTests/PrismSymphonyLookParityTests.swift` and
  `PrismSymphonyLitStillTests.swift` — simulator parity, stills, safety, fallback and leaks.

## Assumptions

- Colour roles of R03-G03-04 stay for prisms, links and the unlit fallback; the voice role colours are replaced by the
  hue wheel in the lit drawing only.
- The shared emissive pass and flash limit are sufficient; no new post-processing pass is needed.
- Frame budget for the governor: 16.7 ms (60 frames per second); device thresholds are confirmed in the device
  campaign.
- The beat's frame index comes from the presenter (R03-G03-06/07); this feature takes it as an input.
- Stills are simulator evidence only; device appearance and performance wait for the device campaign.
