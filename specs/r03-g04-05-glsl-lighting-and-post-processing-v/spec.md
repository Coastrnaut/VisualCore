# Feature Specification: R03-G04-05 — Harmonic Archipelago: GLSL lighting and post-processing visual signature

**Feature Branch**: `r03-g04-05-glsl-lighting-and-post-processing-v` (spec directory only; work on `main`)

**Created**: 2026-12-04

**Status**: Draft

**Ledger gate**: R03-G04-05 (migration ledger, game feature of experience R03-G04) · FR-R03G0405-###,
SC-R03G0405-###, T-R03G0405-###

**Input**: the archived R03-G04-05 `/speckit-specify` prompt (round3.md line 4675) with the canonical overrides of
the invocation. Product intent: "Tune waves across floating islands to build temporary bridges." Feature contract:
"Implement original GLSL ES shader pipeline, real renderer hero scenes, safe bloom, adaptive visual quality." Hero
art: glowing wave membranes form ephemeral walkways; analytic oscillators, Fourier curve meshes, interference
heightfields and emissive colour. Math basis: u(t) = Σ A_i sin(ω_i t + φ_i) with quantized ω_i ratios and phases.

Canonical overrides:

- **Packaging (ADR-0009).** This feature adds sources to the existing `HarmonicArchipelagoScene` and
  `HarmonicArchipelagoExperience` targets of `Packages/ExperiencesRound03` (experience R03-G04 only). It adds no app
  target, bundle identifier, scheme or store listing; the app does not link the experience before its integration gate
  X-R03-G04. The experience is premium; entitlement comes from the shared purchase controller, untouched here.
- **No new renderer.** Everything is drawn through the existing OpenGL ES → ANGLE → Metal path with the shared
  adapters: the shader mesh drawing and keyed lit part drawing of VisualCoreRendering, the shared GLSL library
  (`vc/lighting.glsl`, `vc/surface.glsl`, `vc/color.glsl`), and the shared emissive post-processing pass with its flash
  limit inside the shared `EffectScene`.
- **Maximal reuse (owner ruling, 2026-12-03).** The base lighting (`LitShading`, `LitLight`, `vc/lighting.glsl`), the
  frame-time governor (`FrameTimeGovernor`), the checked glow setting (`GlowSetting`) and the keyed lit part drawing
  (`LitPartDrawing`) are used as they are. Two pieces that Prism Symphony and Ripple Clockwork each hold privately and
  that this game would copy a third time are proposed as shared VisualCore API: the canonical text encoding of a
  look table (round-trip numbers, one line per tier, its SHA-256 digest), and the beat-driven travelling-wave gain
  with its GLSL twin. Prism Symphony and Ripple Clockwork are not rewritten (completed work stays completed).
- **Device-only items:** frame time, thermal behaviour and the look on D1–D3 (after ImplementationLock-100).
  **Owner-only items:** none.
- **Prior completions (traceability, the last two):**
  - R03-G04-03 (pass 2026-12-04): the 100-level curriculum (bundled, pinned digest; each entry a level, its target
    setting and its tunes).
  - R03-G04-04 (pass 2026-12-04): `HarmonicArchipelagoSceneCompiler` (island rocks with oscillator crowns, membrane
    strips through every walkway sample, stone and storm parts, colour roles, five pinned scene digests), the shared
    `Mesh.strip`, the `SphereFraming` camera, and the iOS `HarmonicArchipelagoGeometryDrawing` (unlit, with depth,
    five GL stills per runtime, identical bytes on iOS 27.2 and 26.5).
- **Shared features reused (never forked):** R03-G02-05 `LitShading`/`vc/lighting.glsl` and `FrameTimeGovernor`;
  R03-G03-05 `GlowSetting` and `LitPartDrawing`; R03-F05 `vc_rimEmission` with its CPU twin `SurfaceShading`;
  R02-F07 emissive pass and `flashLimit`; `ShaderMeshRenderer`; `StillCapture`; `ProjectedCoverage`; the core's
  `HarmonicArchipelagoField` (`samples`, `bridgeHolds`, `clearanceHolds`, `judge`).

## Clarifications

### Session 2026-12-04

Resolved autonomously (owner rule: no routine questions), recommended option first; rejected alternatives recorded.
Checked read-only against the shared and game API: `LitLight(keyLight:keyIntensity:ambientSky:ambientGround:
specularPower:specularIntensity:)` and `LitShading.base/specular/luminance/capLuminance/encode` in
VisualCoreShaderSource; `GlowSetting(threshold:knee:intensity:radius:quality:…)` with `softStart` and
`graph(reduceFlashing:)` in VisualCoreEffectsGraph; `LitPartDrawing<Key>(label:programs:)` with `update(_:)`,
`sync(_:)` and `LitPart(key:mesh:programClass:)` in VisualCoreRendering; `FrameTimeGovernor` in
VisualCoreDiagnostics; `HueWheel` with its GLSL source in VisualCoreParameters; `StableHash.sha256Hex` in
VisualCoreMath; `HarmonicArchipelagoField.samples(_:bridge:settings:tick:) -> [GridPoint]` (exact integers; sample k
is the rounded chord point plus the rounded kernel lift on grid z), `bridgeHolds(_:bridge:settings:)` and
`clearanceHolds(_:first:second:settings:)` (both over ticks 0 … 6); the R03-G04-04 compiler's world mapping
(x, y, z) → (x, z, −y) ÷ 16,384 and its membrane `Mesh.strip` (rings of sides + 1 vertices at i · (sides + 1),
uv.x = around-ring fraction, uv.y = arc-length fraction, two cap rings at the end).

- Q: How does a membrane vertex carry its interference value to the shader? → A: on the CPU, in a copy of the
  compiled membrane mesh whose uv.x (the around-ring fraction, which the shading does not use) is replaced by
  (value + 1) ÷ 2 of its ring; uv.y keeps the arc-length fraction for the shimmer; the cap vertices take their end
  ring's value (0 at both anchors). The lift of ring k is exact: grid z of sample k minus the rounded chord z (the
  same rounded quotient the field uses), in grid units, ÷ 16,384 for world units. Rejected: a new per-vertex stream
  (a change to the shared `Mesh` and `ShaderMeshRenderer`) and a uniform array of lifts (up to 33 per membrane, a
  variable uniform count).
- Q: Over what range is the level's lift scale taken? → A: the largest |lift| over every bridge and all seven ticks
  at the drawn setting, floored at 4,096 grid units (0.25 world units), so a membrane's brightness does not pump as
  the ticks sway and a quiet bridge stays visibly quieter than a loud one. Rejected: per tick (brightness pumps with
  the sway) and per membrane (hides the relative amplitude the player tunes).
- Q: Does the 0.25 luminance cap of unheld membranes and stones include the specular highlight? → A: yes; the whole
  linear colour is capped with the shared `LitShading.capLuminance(_:cap: 0.25)` after the specular term, so a ghost
  never reaches the glow (soft start 0.55 · (1 − 0.5) = 0.275 at tier 0). Rejected: capping before the specular (a
  ghost's highlight could bloom).
- Q: Must the lit stills be byte-identical across iOS 27.2 and 26.5? → A: no; each runtime's PNGs and SHA-256 are
  stored and every pixel may differ by at most 2/255 per channel between the runtimes' images of the same level (the
  blur's float rounding is not guaranteed equal; Prism Symphony's and Ripple Clockwork's lit stills used the same
  rule). The look-table digest must be equal everywhere. Stills are drawn at beat 0, so at tick 0. Rejected: byte
  equality.
- Q: Where do the two shared lifts live and what do they take? → A: the look encoding (`LookEncoding`: `number(_:)`
  as `%.17g` in the C locale, `line(_:)` joining fields with one space and an LF, `digest(_:)` =
  `StableHash.sha256Hex` of the joined lines) in VisualCoreMath beside `StableHash`; the travelling-wave gain
  (`TravellingWave.gain(core:wave:length:rhythm:position:beat:period:)`, the formula of Prism Symphony's `voiceGain`
  with b = beat mod P) in VisualCoreParameters beside `HueWheel`, and its GLSL twin `vc/wave.glsl`
  (`vc_travellingGain`) in VisualCoreRendering's `GLSL/vc/` beside `vc/hue.glsl`, with a simulator parity test.
  Prism Symphony and Ripple Clockwork keep their private copies (completed work stays completed); their pinned look
  digests must stay unchanged. Rejected: a game copy (owner ruling 2026-12-03) and rewriting the two
  finished games.

## Product meaning

The look is what makes Harmonic Archipelago recognisable: dark floating islands with gold oscillator crowns hang in a
night sky, and between them glowing membranes ripple like light on water. A membrane shows its standing wave: its
crests shine brighter and its troughs fall into deep blue, so the player reads the interference of the two islands'
oscillators directly on the walkway. A walkway that holds for the whole membrane hold glows steadily; one that still
touches a storm, misses a stone or comes too close to another stays a faint, unlit ghost, so the player sees which
bridges are already safe. The membranes sway slowly through their seven ticks, the storms are dark violet volumes with
a cold rim, and the stones are pale. This feature lights the meshes of R03-G04-04, adds the interference shading, the
held-or-ghost state of each walkway, the drift animation and the glow, and keeps the picture safe (no flashing) and
affordable on every quality tier. The picture only portrays the truth: nothing in the shading changes what the rules
judge.

## User Scenarios & Testing *(mandatory)*

### User Story 1 - Lit islands and luminous membranes (Priority: P1)

The player sees held membranes glowing cyan with a bright rim, islands as lit dark rock under gold crowns, stones as
pale lit spheres and storms as dark violet volumes with a cold rim light, against a black sky.

**Why this priority**: this is the hero art and the game's identity.

**Independent Test**: draw the five curriculum stills (ha-001, ha-021, ha-041, ha-061, ha-081) at their target
setting through the GL path at tier 0 and measure each part class's masked pixels (`ProjectedCoverage`); compare GPU
shading with its CPU twin on a parity grid.

**Acceptance Scenarios**:

1. **Given** a compiled scene at tier 0 and the target setting, **When** it is drawn lit, **Then** the mean luminance
   order is held membrane > island > stone > storm > background, and a part facing away from the key light is still
   visible (ambient), never pure black.
2. **Given** a grid of normals, view directions, interference values and beats, **When** the GPU shading and its CPU
   twin are evaluated for each part class, **Then** they agree within 2/255 per 8-bit channel.
3. **Given** a storm part, **When** it is drawn, **Then** its rim (normal nearly perpendicular to the view) is
   brighter than its face-on centre and stays below the glow's soft start.

### User Story 2 - The membrane shows its interference (Priority: P1)

Each membrane is brighter where its walkway lifts most above the straight line between its islands and darker where
it sinks below, so the standing wave of the two oscillators is visible along it; turning an oscillator re-shapes and
re-shades the membranes of its bridges.

**Why this priority**: "tune waves" is the puzzle; the shading must show the wave the rules compute.

**Independent Test**: on the host, compute every membrane's interference values for every curriculum level at start
and target settings and compare them with the lifts of the field's walkway samples; in the stills, compare the mean
luminance of the crest and trough thirds of each membrane.

**Acceptance Scenarios**:

1. **Given** a level, setting and tick, **When** a membrane's interference values are computed, **Then** the value at
   ring i is the signed lift of walkway sample i above the chord between the two anchors, divided by the level's
   lift scale and clamped to −1 … 1, read from the field's samples only.
2. **Given** two rings of one membrane with lifts a > b, **When** they are shaded with the same normal and view,
   **Then** the ring with lift a is at least as bright as the ring with lift b (monotone in the lift).
3. **Given** a lit tier-0 still, **When** each of a held membrane's masked pixels takes the lift of the ring whose
   projected centre is nearest and the pixels are split into thirds by that lift, **Then** the mean luminance of the
   highest-lift third exceeds that of the lowest-lift third.

### User Story 3 - Held walkways glow, unsafe ones are ghosts (Priority: P1)

A bridge that holds at every membrane tick (it passes its stones in order, touches no storm and keeps its clearance)
glows; any other bridge is a dim, unlit ghost below the glow threshold. Solving the level therefore lights every
walkway.

**Why this priority**: a bridge that holds is the goal; the player must see which walkways are already safe.

**Independent Test**: on the host, derive each membrane's state from the field for start and target settings of every
curriculum level; in the target-setting stills (every bridge held) measure membrane luminance; in a start-setting
still with an unheld bridge measure that ghost.

**Acceptance Scenarios**:

1. **Given** a level and setting, **When** the membrane states are derived, **Then** membrane b is held exactly when
   `bridgeHolds(b)` is true and `clearanceHolds` is true for every pair containing b, and the derivation reads the
   field only.
2. **Given** a held membrane, **When** it is shaded, **Then** it carries an emissive core that reaches the glow;
   **given** an unheld membrane, **Then** it is a desaturated ghost with luminance at most 0.25 and no emission.
3. **Given** a setting change that makes a bridge hold, **When** the next frame is drawn, **Then** the membrane's state
   reaches the shader as a uniform (the state alone rebuilds no mesh).

### User Story 4 - Swaying membranes and a breathing glow, safely (Priority: P1)

The membranes sway through their seven ticks and a slow travelling shimmer runs along held walkways; bright parts get
a soft halo, yet the glow never washes out the frame and never flashes. Reduce Motion stops the sway and the shimmer;
Reduce Flashing halves the glow.

**Why this priority**: the moving membranes and the glow are the signature; photosensitive safety is not optional.

**Independent Test**: draw the stills with and without the glow and compare the band just outside the membrane
silhouettes; animate the beat over one period and measure frame-to-frame luminance changes per region.

**Acceptance Scenarios**:

1. **Given** tier 0, **When** the glow runs, **Then** the 4-px band outside the held membranes' silhouettes gains at
   least 0.02 mean linear luminance over the same frame without glow, and background pixels farther than 16 px from
   every part stay below 5 % luminance.
2. **Given** the beat animation, **When** one full beat period of frames is drawn, **Then** no 8 × 8 pixel region
   flashes more than 3 times in any 60-frame (one-second) window (a flash: opposing luminance changes of at least 0.1 each, darker state below 0.8).
3. **Given** Reduce Motion, **When** frames are drawn, **Then** the beat is held at 0, the membranes stay at tick 0 and
   two frames are identical; **given** Reduce Flashing, **Then** the glow intensity is halved and the shared flash
   limit pass runs.

### User Story 5 - Adaptive quality, same picture everywhere, real hero stills (Priority: P2)

On every quality tier the game keeps its identity at a lower cost; the shared governor steps the tier with the frame
time. The same inputs give the same look settings everywhere, drawing never changes the game state, and the project
keeps real screenshots of the lit scene drawn by the GL renderer, not mock-ups.

**Why this priority**: the same app runs on every supported device; the visual regression (R03-G04-09) and the rules
depend on it.

**Independent Test**: a look digest pinned on the host and both simulators; one still per tier; the play fingerprint
before and after drawing; five lit PNGs per runtime with their SHA-256.

**Acceptance Scenarios**:

1. **Given** the look table, **When** tiers 0 … 3 are drawn, **Then** tier 0 has full shading, the interference
   shading, the shimmer and glow; tier 3 has no glow and no shimmer (the interference shading, the sway and the
   held-or-ghost states stay); the colour roles are the same on every tier.
2. **Given** the shared governor at tier t, **When** frames run over budget or recover, **Then** the presenter's tier
   follows the governor's level (shared rule, unchanged), and the look table's digest equals the pinned value on the
   host and both simulators.
3. **Given** the five curriculum levels at their target setting, beat 0, tier 0, **When** the still test runs with the
   write switch, **Then** five lit PNGs per runtime are stored with their SHA-256 under
   `docs/apps/harmonic-archipelago/stills-lit/`, and the play state's fingerprint is unchanged by drawing.

### Edge Cases

- A membrane whose walkway is a straight line (both islands at rest): every interference value is 0 and the membrane
  is evenly shaded.
- A level whose lifts are all zero at a setting: the lift scale has a positive floor, so no division by zero occurs.
- A bridge whose stones are passed but that touches a storm at one tick only: it is not held and is drawn as a ghost
  at every tick.
- A level with clearance 0: clearance never makes a bridge unheld.
- A level without stones or storms: those classes are absent and nothing else changes.
- A normal of zero length must not produce NaN colour; the shared base terms guard it.
- A view-size change or context loss rebuilds programs, interference buffers and glow targets; nothing partial is
  drawn.
- The glow targets exceed the effect memory quota at a very large view: the shared effect renderer refuses the graph,
  passes the scene through without glow and records the error; at the largest supported view (2,048 × 2,732 px) every
  tier's graph fits the default quota.
- A shader compile failure on a runtime: the drawing falls back to the unlit `HarmonicArchipelagoGeometryDrawing` of
  R03-G04-04 and records the reason; nothing crashes.
- The interference values cannot be built for a membrane (its ring count differs from the samples): that membrane is
  drawn lit with interference 0, the reason is recorded, and every other part still draws lit.

## Requirements *(mandatory)*

### Functional Requirements

- **FR-R03G0405-001**: The parts MUST be lit with one directional key light, a hemisphere ambient term and a specular
  highlight, in linear light, in GLSL ES programs of the experience compiled through the shared shader path; the base
  terms MUST be the shared `LitShading`/`vc/lighting.glsl` (no game copy).
- **FR-R03G0405-002**: Held membranes MUST add the shared rim emission and an emissive core so their peak luminance
  exceeds the glow threshold; islands MUST be lit rock with a gold crown and no emission above the glow's soft start;
  storms MUST add a cold rim light that stays below the glow's soft start; stones and unheld membranes MUST NOT emit
  and their whole linear colour, specular included, is capped at luminance 0.25 (clarification 3).
- **FR-R03G0405-003**: Every membrane vertex MUST carry its ring's interference value (the signed lift of the
  walkway sample above the anchors' chord, divided by the level's lift scale, clamped to −1 … 1) computed from
  `HarmonicArchipelagoField.samples` at the drawn setting and tick; the shading MUST be monotone in that value.
- **FR-R03G0405-004**: Membrane state (held or ghost) MUST be derived from `HarmonicArchipelagoField.bridgeHolds` and
  `clearanceHolds` only, and MUST reach the shader as a uniform (no mesh rebuild on a state change alone).
- **FR-R03G0405-005**: The drift animation MUST draw the scene at membrane tick ⌊7 · b ÷ P⌋ for beat b of period P,
  and a travelling shimmer MUST modulate the held membranes' emission along the walkway with a bounded amplitude, both
  from an integer beat (frame index modulo the beat period) and never from wall-clock time; Reduce Motion holds the
  beat at 0. The travelling-wave gain MUST be a shared VisualCore function with a GLSL twin (proposal).
- **FR-R03G0405-006**: The shading MUST have a CPU twin evaluated from the same look settings; GPU and twin MUST agree
  within 2/255 per 8-bit channel on a parity grid for every part class on both simulator runtimes.
- **FR-R03G0405-007**: The frame MUST pass through the shared emissive pass configured from the tier's shared
  `GlowSetting`, with its Reduce Flashing rule (intensity halved, shared flash limit pass); no other post-processing is
  added.
- **FR-R03G0405-008**: A look table MUST define tiers 0 … 3 (shading switches, shimmer, rhythm and glow parameters);
  colour roles and interference shading are the same on every tier; tier 3 has no glow and no shimmer.
- **FR-R03G0405-009**: The quality tier MUST come from the shared `FrameTimeGovernor` (unchanged), and the look table
  MUST have a SHA-256 digest of a canonical encoding written with the shared look encoding (proposal), pinned in tests
  and equal on the host and both simulators.
- **FR-R03G0405-010**: Drawing MUST NOT change the play state (fingerprint unchanged) and MUST NOT feed back into the
  rules; interference values and membrane states read the level, setting and tick only.
- **FR-R03G0405-011**: GPU programs, interference buffers and glow targets MUST belong to the GL context that made
  them; they MUST be rebuilt after context loss or resize and released on a memory warning, with no leaked GPU
  objects, through the shared `LitPartDrawing`. A shader build failure MUST fall back to the unlit drawing of
  R03-G04-04 and record the reason.
- **FR-R03G0405-012**: Invalid look settings (non-finite values, out-of-range glow, shimmer or rhythm parameters, a
  tier outside 0 … 3, a beat period outside its range) MUST be refused with reason code `r3-g04.look`; five lit stills
  per runtime MUST be drawn off screen through the GL path and stored as PNG evidence with their SHA-256.

### Input schema (proposal)

`ArchipelagoLook` per tier: `tier` (0 … 3), the shared `LitLight` (key direction, intensity, sky and ground ambient,
specular power and intensity), `rimPower` (0.5 … 16) and `rimIntensity` (0 … 4) (shared ranges), `membraneCore`
(emissive gain 0 … 4), `interference` (0 … 1, the share of the membrane's brightness that follows the lift),
`stormRim` (0 … 1, the storm rim light), `shimmerLength` (0.05 … 1, of the walkway's arc length),
`shimmerAmplitude` (0 … 0.5 of the core gain), `rhythmAmplitude` (0 … 0.3 of the core gain), `beatPeriod` (70 … 700
frames, a multiple of 7 so each tick lasts a whole number of frames), and the shared glow setting (nil for none, else
threshold 0 … 16, knee 0 … 1, intensity 0 … 1.5, radius 1 … 16, quality 0 or 1). Tier values (as tuned at implement,
implement-log I6; rim intensity 0.25 and membrane core 1.6 on every tier):

| Tier | Interference | Shimmer (length, amplitude) | Rhythm | Glow (threshold, knee, intensity, radius, quality) |
|---|---|---|---|---|
| 0 | 1.0 | 0.25, 0.15 | 0.12 | 0.55, 0.5, 1.0, 8, half |
| 1 | 1.0 | 0.25, 0.15 | 0.12 | 0.55, 0.5, 0.9, 6, half |
| 2 | 1.0 | 0.25, 0.12 | 0.08 | 0.55, 0.5, 0.8, 4, quarter |
| 3 | 1.0 | none (0) | 0.08 | none |

Beat period 420 frames on every tier (7 s at 60 frames per second, one second per membrane tick).

**Interference (proposal).** For ring i of a membrane with anchors A and B and walkway sample p_i (world units), the
chord point is c_i = A + (i ÷ M) · (B − A), rounded as the field rounds it, and the lift is (p_i − c_i)·ŷ; the
level's lift scale is the largest |lift| over its bridges and the seven ticks at the drawn setting, floored at 0.25
world units (clarifications 1, 2). The interference value is lift ÷ scale, clamped to −1 … 1, carried in uv.x as
(value + 1) ÷ 2.

**Shimmer and rhythm (proposal).** With s the ring's arc-length fraction (uv.y), b the beat and P the period:
emission gain = membraneCore · (1 + shimmerAmplitude · sin(2π (s ÷ shimmerLength − b ÷ P)) + rhythmAmplitude ·
sin(2π b ÷ P)). The gain changes by at most membraneCore · 2π (shimmerAmplitude ÷ shimmerLength + rhythmAmplitude) ÷
P per frame.

### Key Entities

- **ArchipelagoLook / ArchipelagoLookTable**: the look settings of one tier (above); the four tiers and their digest.
- **Shared look encoding** (VisualCore, proposal): canonical round-trip number text, one LF-terminated line per record,
  and its SHA-256 digest, usable by every look table.
- **Shared travelling-wave gain** (VisualCore, proposal): core · (1 + wave · sin(2π (x ÷ length − b ÷ P)) + rhythm ·
  sin(2π b ÷ P)) with its GLSL twin.
- **ArchipelagoInterference**: the per-ring interference values of every membrane for a level, setting and tick.
- **ArchipelagoMembraneStates**: held or ghost per membrane, from the field.
- **ArchipelagoShading (CPU twin)**: the colour of a part class from the shared base terms plus its emission rules.
- **HarmonicArchipelagoLitDrawing** (iOS): draws a scene snapshot lit, with interference values, membrane states and
  beat, through the glow.

## Success Criteria *(mandatory)*

### Measurable Outcomes

- **SC-R03G0405-001**: GPU shading equals its CPU twin within 2/255 per channel over a 64 × 64 parity grid for each
  part class on 2 of 2 simulator runtimes.
- **SC-R03G0405-002**: In 5 of 5 tier-0 stills the mean luminance of the lit frame before the glow pass decreases in
  the order held membrane, island, stone, storm, background (the glow's spill is SC-005's band), and every held
  membrane with at least 60 masked pixels whose visible lifts span at least a tenth of the scale has a brighter
  highest-lift third than lowest-lift third in the final still (other membranes are skipped and counted;
  implement-log I6, I7).
- **SC-R03G0405-003**: Interference values equal the field's lifts (to 1e-12) at 100 % of membrane rings over the 200
  scenes of the curriculum (100 levels × start and target) at tick 0, and at all 7 ticks of the 20 band-5 levels.
- **SC-R03G0405-004**: Membrane states equal the field's bridge and clearance verdicts in 100 % of the 200 curriculum
  scenes; every membrane is held at every target setting; unheld membranes stay at luminance ≤ 0.25.
- **SC-R03G0405-005**: In 5 of 5 tier-0 stills the glow raises the mean linear luminance of the 4-px band outside the
  held membranes' silhouettes by at least 0.02 over the same still without glow; background pixels farther than 16 px
  from every part stay below 5 % luminance; at tier 3 the band is unchanged.
- **SC-R03G0405-006**: Over one beat period (420 frames at 128 × 128 px), no 8 × 8 region shows more than 3 flashes
  in any 60-frame window (WCAG 2.x general flash threshold, 3 per second); with Reduce Flashing the glow intensity is half and the shared flash limit pass runs; with
  Reduce Motion two frames at different frame indices are byte-equal.
- **SC-R03G0405-007**: The look-table digest is equal on 3 of 3 platforms (host, iOS 27.2, iOS 26.5); at least 6
  invalid look settings are refused with `r3-g04.look`; a forced shader failure draws the unlit fallback; 0 leaked GPU
  objects after release; 0 changes to the play fingerprint; the shared pieces pass their own VisualCore tests and
  keep Prism Symphony's and Ripple Clockwork's pinned look digests unchanged.
- **SC-R03G0405-008**: 5 lit stills per runtime are stored with their SHA-256 and differ between the runtimes by at
  most 2/255 per channel; the lit frame's GPU cost is measured on devices only, never claimed from the simulator.

## Replay, invalid actions, UI and limits

- **Replay**: a replay gives the setting per step; each frame is recompiled and drawn with the same look and the beat
  of its frame index, so a replay looks the same; nothing depends on wall-clock time.
- **Invalid action**: refused by the rule kernel (R03-G04-01); the frame shows the unchanged state.
- **UI**: no controls; the quality tier comes from the governor (or a fixed tier in tests).
- **Limits**: glow intensity ≤ 1.5; beat period 70 … 700 frames and a multiple of 7; shimmer plus rhythm amplitude
  ≤ 0.8 of the core gain; glow targets within the shared effect quota; four tiers; one interference value per membrane
  vertex (at most the scene's vertex budget of R03-G04-04).
- **Memory**: beside the R03-G04-04 meshes, at a 1,290 × 2,796 px view a frame holds the effect scene target (about
  14 MB), an owned colour and depth target (about 29 MB), the interference copies of the membrane meshes (under
  0.5 MB) and, at tier 0, two half-size blur targets (about 14 MB). All are released on a memory warning.
- **Determinism**: the look, shading, interference, membrane states and governor use no time, randomness or noise;
  the beat is the only animation input.
- **Accessibility**: Reduce Flashing halves the glow and adds the flash limit; Reduce Motion holds the beat and the
  tick; membrane state is shown by brightness and saturation as well as colour, and shapes stay distinguishable
  without colour (rock, crown, strip, sphere, capsule). Touch, focus and spoken descriptions belong to R03-G04-06 and
  R03-G04-07.
- **Portability**: GLSL ES 3.0 through the shared expansion; no extension beyond those R03-F02 proved on both runtimes.
- **Originality and licensing**: shaders and look are written in code from the shared library; no asset, texture,
  font or third-party shader.
- **Paid content, privacy, no ads**: no network, purchase, tracking or advertising code.

## Counterexamples (real cases the look must catch)

1. Shading the membrane from its world height alone makes a high bridge bright and a low one dark whatever their
   waves do; the interference value is the lift above the chord between its own anchors.
2. An unheld membrane with an emissive core blooms like a safe one and lies to the player; membrane emission is gated
   by the field's verdicts and unheld membranes are capped below the knee's soft start.
3. A sway driven by wall-clock time makes a replay and a still differ run to run; the beat comes from the frame index
   and Reduce Motion stills must be byte-equal.

## Impossible states

A tier outside 0 … 3; a glow intensity above 1.5; a beat period that is not a multiple of 7; a held membrane for a
bridge the field says fails; a membrane drawn at a tick outside 0 … 6; a lit frame that changes the play fingerprint;
a look digest that differs between platforms; a GPU object kept after release.

## Rejection as a duplicate

This feature is rejected if it duplicates R03-F05 surface functions, the R02-F07 emissive pass or the flash limit, the
R03-G02-05 shared lighting or governor, or the R03-G03-05 glow setting or lit part drawing; or if it copies Prism
Symphony's or Ripple Clockwork's look encoding or travelling-wave gain into the Harmonic Archipelago targets instead
of lifting them into VisualCore. A new shared piece goes to VisualCore with a CPU twin where it has GLSL, `///` docs,
tests, an API baseline update and the reference regression.

## Exit gates

Host tests of the look table, twin, interference values and membrane states; VisualCore tests of the shared pieces and
the public API baseline; parity, stills, safety, fallback and leak tests on iOS 27.2 and 26.5; CI command locally; the
reference regression in two chunks (VisualCore changes); docs check; script tests; converge clean; seal and record.

## Proposed files (not yet built)

- VisualCore (shared): the look encoding and the travelling-wave gain with its GLSL twin; tests and README entries.
- `Packages/ExperiencesRound03/HarmonicArchipelago/Scene/HarmonicArchipelagoLook.swift` — look settings, table,
  digest, refusals.
- `Packages/ExperiencesRound03/HarmonicArchipelago/Scene/ArchipelagoShading.swift` — the CPU twin of the part classes.
- `Packages/ExperiencesRound03/HarmonicArchipelago/Scene/ArchipelagoInterference.swift` — interference values and
  membrane states.
- `Packages/ExperiencesRound03/HarmonicArchipelago/SceneTests/HarmonicArchipelagoLookTests.swift` — host tests.
- `Packages/ExperiencesRound03/HarmonicArchipelago/Experience/HarmonicArchipelagoShaders.swift` — the GLSL sources.
- `Packages/ExperiencesRound03/HarmonicArchipelago/Experience/HarmonicArchipelagoLitDrawing.swift` — lit drawing and
  glow.
- `Packages/ExperiencesRound03/HarmonicArchipelago/ExperienceTests/HarmonicArchipelagoLookParityTests.swift` and
  `HarmonicArchipelagoLitStillTests.swift` — simulator parity, stills, safety, fallback and leaks.

## Assumptions

- Colour roles of R03-G04-04 stay for islands, stones, storms and the unlit fallback; the membrane role colour is
  replaced by the held or ghost colour in the lit drawing only.
- The shared emissive pass and flash limit are sufficient; no new post-processing pass is needed.
- Frame budget for the governor: 16.7 ms (60 frames per second); device thresholds are confirmed in the device
  campaign.
- The beat's frame index comes from the presenter (R03-G04-06/07); this feature takes it as an input.
- Stills are simulator evidence only; device appearance and performance wait for the device campaign.
