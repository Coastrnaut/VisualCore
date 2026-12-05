# Feature Specification: R03-G05-05 — Color Alchemy Spires: GLSL lighting and post-processing visual signature

**Feature Branch**: `r03-g05-05-glsl-lighting-and-post-processing-v` (spec directory only; work on `main`)

**Created**: 2026-12-05

**Status**: Draft

**Ledger gate**: R03-G05-05 (migration ledger, game feature of experience R03-G05) · FR-R03G0505-###,
SC-R03G0505-###, T-R03G0505-###

**Input**: the archived R03-G05-05 `/speckit-specify` prompt (round3.md line 5740) with the canonical overrides of
the invocation. Product intent: "Stack color-transforming towers to turn incoming beams into a target spectrum."
Feature contract: "Implement original GLSL ES shader pipeline, real renderer hero scenes, safe bloom, adaptive visual
quality." Hero art: luminous radial gradients and faceted glass spires; GLSL hue transforms, procedural glass polygons,
spline light tubes and glow. Math basis: a discrete hue index h in Z_12 with the edge transfer h_next = (h + δ) mod 12.

Canonical overrides:

- **Packaging (ADR-0009).** This feature adds sources to the existing `ColorAlchemySpiresScene` and
  `ColorAlchemySpiresExperience` targets of `Packages/ExperiencesRound03` (experience R03-G05 only). It adds no app
  target, bundle identifier, scheme or store listing; the app does not link the experience before its integration gate
  X-R03-G05. The experience is premium; entitlement comes from the shared purchase controller, untouched here.
- **No new renderer.** Everything is drawn through the existing OpenGL ES → ANGLE → Metal path with the shared
  adapters: the keyed lit part drawing of VisualCoreRendering, the shared GLSL library (`vc/lighting.glsl`,
  `vc/surface.glsl`, `vc/hue.glsl`, `vc/wave.glsl`, `vc/color.glsl`), and the shared emissive post-processing pass
  with its flash limit inside the shared `EffectScene`.
- **Maximal reuse (owner ruling, 2026-12-03).** The base lighting (`LitShading`, `LitLight`, `vc/lighting.glsl`), the
  glass terms (`SurfaceShading.rimEmission` and `thinFilm` with `vc_rimEmission` and `vc_thinFilm`), the hue wheel
  (`HueWheel.z12` with `vc_hueWheel`), the travelling-wave gain (`TravellingWave` with `vc_travellingGain`), the look
  encoding (`LookEncoding`), the frame-time governor (`FrameTimeGovernor`), the checked glow setting (`GlowSetting`)
  and the keyed lit part drawing (`LitPartDrawing`) are used as they are. Two pieces that are generic and would be
  copied by the next game are proposed as shared VisualCore API: a radial gradient backdrop with its GLSL twin (no
  game has one yet; the hero art asks for it), and the flash counter that four games' lit still tests (Prism Symphony,
  Ripple Clockwork, Harmonic Helix, Harmonic Archipelago) each hold privately.
- **Device-only items:** frame time, thermal behaviour and the look on D1–D3 (after ImplementationLock-100).
  **Owner-only items:** none.
- **Prior completions (traceability, the last two):**
  - R03-G05-03 (pass 2026-12-05): the 100-level curriculum (bundled, pinned digest; each entry a level, its start and
    target stacks).
  - R03-G05-04 (pass 2026-12-05): `ColorAlchemySpiresSceneCompiler` (plinths of glyph discs, rocks, fixed spires,
    beam tubes with emitter and receiver spheres and their segment hues, the tray, colour roles, five pinned scene
    digests), the shared lifts `MeshError.summary`, `BatchPlanError.summary`, `MeshReport.firstLine`,
    `MeshBounds.sphere(enclosing:)` and `Mesh.laidFlat()`, and the iOS `ColorAlchemySpiresGeometryDrawing` (shared
    Lambert, with depth, five GL stills per runtime, identical bytes on iOS 27.2 and 26.5).
- **Shared features reused (never forked):** R03-G02-05 `LitShading`/`vc/lighting.glsl` and `FrameTimeGovernor`;
  R03-G03-05 `GlowSetting` and `LitPartDrawing`; R03-G04-05 `LookEncoding` and `TravellingWave`/`vc/wave.glsl`;
  R03-F05 `vc_rimEmission` and `vc_thinFilm` with their CPU twin `SurfaceShading`; R02-F07 emissive pass and
  `flashLimit`; `HueWheel`/`vc/hue.glsl`; `ShaderMeshRenderer`; `StillCapture`; `ProjectedCoverage`; the core's
  `ColorAlchemySpiresField` (`trace`, `beamHolds`, `judge`, `trayLeft`).

## Clarifications

### Session 2026-12-05

Resolved autonomously (owner rule: no routine questions), recommended option first; rejected alternatives recorded.
Checked read-only against the shared and game API: `LitShading.base/specular/capLuminance(_:cap:)` and `LitLight` in
VisualCoreShaderSource; `SurfaceShading.rimEmission(normal:toViewer:power:intensity:)` and
`thinFilm(cosTheta:thicknessNm:filmIndex:)` (throwing `SurfaceShadingError`) with `vc_rimEmission`/`vc_thinFilm`;
`HueWheel.z12` with `linear(step:)`, `uniforms` and `vc_hueWheel`; `TravellingWave.gain(core:wave:length:rhythm:
position:beat:period:)`, `maxStep` and `reducedBeat` with `vc_travellingGain`; `LookEncoding.number/vector/line/
digest`; `GlowSetting(threshold:knee:intensity:radius:quality:softStartAbove:)` and `graph(reduceFlashing:)`;
`LitPartDrawing<Key>` with `draw(context:order:uniforms:)`; `FrameTimeGovernor(level:levelCount:budget:)`;
`ImageStatistics.meanLuminance` and `distinctColors` in VisualCoreTestSupport (no flash counter there yet); the
R03-G05-04 compiler's parts (plinth = base then discs bottom first; fixed = base, discs, tip; beam =
`Mesh.merged([tube, emitter, receiver])`; tray = pads and discs in slot order) and the shared `Mesh.tube` layout (one
ring of sides + 1 vertices per path point with uv = (around-ring fraction, arc-length fraction), then, with caps, two
cap fans of sides + 1 vertices with uv around (0.5, 0.5)).

- Q: How does a vertex of a plinth, fixed spire or tray part tell the shader which disc kind it belongs to? → A: on
  the CPU, in a copy of the compiled mesh whose uv.x (unused by the shading) is replaced by code ÷ 8 with code 0 for
  stone (base, pad, tip) and k + 1 for a disc of tray kind k (0 … 5); multiples of 1/8 are exact in float. The code
  follows from the vertex position and the R03-G05-04 layout: for plinths and fixed spires a vertex with y within
  0.08 + 1e-9 of a slot centre 0.20 + 0.20 i (i < stack count) belongs to disc i, a vertex with y ≤ 0.10 + 1e-9 or
  above the top disc to stone; for the tray a vertex with y ≥ 0.06 − 1e-9 belongs to the disc of the slot whose
  centre x_k is nearest, lower vertices to the pad. A vertex no rule places is the edge case "disc codes cannot be
  built". The kinds' turns reach the shader as a uniform array of 6 hue steps. Rejected: a new per-vertex stream (a
  change to the shared `Mesh` and `ShaderMeshRenderer`) and splitting every disc into its own part (up to 108 more
  draw calls, beyond the 64-call bound of R03-G05-04).
- Q: How does a beam vertex tell the shader its segment and whether it is the tube, the emitter or the receiver? →
  A: in a CPU copy of the beam mesh: uv.y keeps the tube's arc-length fraction (cap fan vertices take 0 at the
  emitter end and 1 at the receiver end; they lie inside the spheres) and uv.x becomes 0 for the tube, 0.5 for the
  emitter sphere and 1 for the receiver sphere, assigned by the merge order and the counts (n + 2)(sides + 1) +
  2(sides + 1) for the tube and the shared sphere count for each sphere. The shader computes the segment from uv.y and
  the cell count (segment rule above) and reads its hue from a uniform array of 7 hue steps; the emitter takes the
  source and the receiver the target. Rejected: a per-vertex hue (it would blend two hues across every segment and
  blur the turn) and one part per segment (up to 84 more draw calls).
- Q: Does the 0.25 luminance cap of unheld beams and receivers include the specular highlight? → A: yes; the whole
  linear colour is capped with the shared `LitShading.capLuminance(_:cap: 0.25)` after the specular term, so a dim
  beam never reaches the glow (soft start 0.55 · (1 − 0.5) = 0.275 at tier 0). The glass rim and sheen are capped the
  same way at 0.25 so a disc never blooms. Rejected: capping before the specular (a highlight could bloom).
- Q: Must the lit stills be byte-identical across iOS 27.2 and 26.5? → A: no; each runtime's PNGs and SHA-256 are
  stored and every pixel may differ by at most 2/255 per channel between the runtimes' images of the same level (the
  blur's float rounding is not guaranteed equal; Prism Symphony's, Ripple Clockwork's and Harmonic Archipelago's lit
  stills used the same rule). The look-table digest must be equal everywhere. Stills are drawn at beat 0. Rejected:
  byte equality.
- Q: Where do the two shared lifts live, what do they take, and do the four earlier games adopt the flash counter? →
  A: the radial gradient (`RadialGradient(inner:outer:radius:falloff:)`, a checked value type throwing
  `RadialGradientError.range(field:value:)`, `color(at q: Double) -> SIMD3<Double>` = mix(inner, outer,
  clamp(q ÷ radius, 0, 1)^falloff), and `uniforms`) in VisualCoreParameters beside `HueWheel`, with its GLSL twin
  `vc/radial.glsl` (`vc_radialGradient`) in VisualCoreRendering's `GLSL/vc/` and a simulator parity test; the flash
  counter (`FlashCounter.flashes(_:swing:darker:)` over a collection of luminances, defaults 0.1 and 0.8, and
  `FlashCounter.mostInWindow(_:window:)`) in VisualCoreTestSupport. The four lit still tests (Prism Symphony, Ripple
  Clockwork, Harmonic Helix, Harmonic Archipelago) replace their private `flashCount` bodies with a one-line forward
  to the shared counter, proven by their flash tests on iOS 27.2 (the same series give the same counts). Rejected: a
  game copy (owner ruling 2026-12-03) and leaving four copies in place.

## Product meaning

The look is what makes Color Alchemy Spires recognisable: a board of pale stone plinths stands in a dark violet night
whose centre glows softly, like light pooling under the towers. Each spire is a stack of faceted glass discs; every
disc is tinted with the hue turn it applies and shimmers with a thin-film sheen at its edges, so the player sees a
tower as a column of coloured lenses. The beams are tubes of light: each segment shines in the hue the light has at
that point, and the colour turns exactly where it passes a disc, so the player watches the light change step by step
on its way to the receiver. The receiver sphere always shows the hue the beam must arrive with; when the beam arrives
right, the whole beam and its receiver glow and a slow pulse runs along it; while it is still wrong it stays a dim,
unglowing line in its real colours, so the player sees which beams are solved and what each one carries. This feature
lights the meshes of R03-G05-04, adds the glass shading, the per-segment hues, the held-or-dim state of each beam, the
pulse animation, the radial backdrop and the glow, and keeps the picture safe (no flashing) and affordable on every
quality tier. The picture only portrays the truth: nothing in the shading changes what the rules judge.

## User Scenarios & Testing *(mandatory)*

### User Story 1 - Lit glass spires in a luminous night (Priority: P1)

The player sees held beams glowing in their hues, glass discs tinted by their turn with a bright sheen at grazing
angles, pale lit plinths and fixed spires, dark lit rocks, and behind them a radial backdrop that is brightest under
the board's centre and fades to black at the frame's corners.

**Why this priority**: this is the hero art and the game's identity.

**Independent Test**: draw the five curriculum stills (cas-001, cas-021, cas-041, cas-061, cas-081) at their target
stacks through the GL path at tier 0 and measure each part class's masked pixels (`ProjectedCoverage`); compare GPU
shading with its CPU twin on a parity grid.

**Acceptance Scenarios**:

1. **Given** a compiled scene at tier 0 and the target stacks, **When** it is drawn lit, **Then** the mean luminance
   order is held beam > glass disc > plinth > rock > backdrop, and a part facing away from the key light is still
   visible (ambient), never pure black.
2. **Given** a grid of normals, view directions, hue steps, disc kinds and beats, **When** the GPU shading and its CPU
   twin are evaluated for each part class and for the backdrop, **Then** they agree within 2/255 per 8-bit channel.
3. **Given** a glass disc, **When** it is drawn, **Then** its rim (normal nearly perpendicular to the view) is
   brighter than its face-on centre and stays below the glow's soft start.

### User Story 2 - The beams show their hue transforms (Priority: P1)

Each beam segment is drawn in the hue the light has between two cells; the hue turns exactly at the disc that turns
it, and the receiver shows the target hue; changing a stack re-colours the beams it crosses.

**Why this priority**: "turn incoming beams into a target spectrum" is the puzzle; the shading must show the hues the
rules compute.

**Independent Test**: on the host, derive every beam's segment hues for every curriculum level at start and target
stacks and compare them with the field's trace; in the stills, compare each segment's mean colour with the hue wheel.

**Acceptance Scenarios**:

1. **Given** a level and stacks, **When** a beam's segment hues are derived, **Then** segment 0 (emitter to the first
   cell) has the source hue and segment j (j ≥ 1) has `trace(level, stacks, beam)[j − 1]`, read from the field only,
   and the receiver has the beam's target hue.
2. **Given** a beam vertex at arc-length fraction s, **When** its segment is computed, **Then** it is the segment whose
   arc-length span contains s (the turn sits at the cell centre, not before it).
3. **Given** a lit tier-0 still, **When** a held beam segment's masked pixels (at least 30) are averaged, **Then** the
   nearest of the 12 wheel colours to their mean chromaticity is that segment's hue.

### User Story 3 - Solved beams glow, unsolved ones stay dim (Priority: P1)

A beam that arrives with its target hue glows, with its receiver; any other beam is drawn in its true hues but dim,
below the glow threshold, and its receiver shows the target hue dimly. Solving the level therefore lights every
beam.

**Why this priority**: a beam that arrives right is the goal; the player must see which beams are already solved.

**Independent Test**: on the host, derive each beam's state from the field for start and target stacks of every
curriculum level; in the target-stack stills (every beam held) measure beam luminance; in a start-stack still with an
unheld beam measure that beam.

**Acceptance Scenarios**:

1. **Given** a level and stacks, **When** the beam states are derived, **Then** beam b is held exactly when
   `beamHolds(level, beam: b, stacks:)` is true, and the derivation reads the field only.
2. **Given** a held beam, **When** it is shaded, **Then** it carries an emissive core that reaches the glow; **given**
   an unheld beam, **Then** it has no emission and its whole linear colour is capped at luminance 0.25.
3. **Given** a stack change that makes a beam hold, **When** the next frame is drawn, **Then** the beam's state and
   hues reach the shader as uniforms (the state alone rebuilds no mesh).

### User Story 4 - Pulsing beams and a breathing glow, safely (Priority: P1)

A slow pulse of light travels along held beams from emitter to receiver; bright parts get a soft halo, yet the glow
never washes out the frame and never flashes. Reduce Motion stops the pulse; Reduce Flashing halves the glow.

**Why this priority**: the moving light and the glow are the signature; photosensitive safety is not optional.

**Independent Test**: draw the stills with and without the glow and compare the band just outside the held beams'
silhouettes; animate the beat over one period and count flashes per region.

**Acceptance Scenarios**:

1. **Given** tier 0, **When** the glow runs, **Then** the 4-px band outside the held beams' silhouettes gains at least
   0.02 mean linear luminance over the same frame without glow, and backdrop pixels farther than 16 px from every
   part stay below 5 % luminance.
2. **Given** the beat animation, **When** one full beat period of frames is drawn, **Then** no 8 × 8 pixel region
   flashes more than 3 times in any 60-frame (one-second) window (a flash: two opposing luminance changes of at least
   0.1 each whose darker state is below 0.8), counted with the shared flash counter.
3. **Given** Reduce Motion, **When** frames are drawn, **Then** the beat is held at 0 and two frames at different
   frame indices are identical; **given** Reduce Flashing, **Then** the glow intensity is halved and the shared flash
   limit pass runs.

### User Story 5 - Adaptive quality, same picture everywhere, real hero stills (Priority: P2)

On every quality tier the game keeps its identity at a lower cost; the shared governor steps the tier with the frame
time. The same inputs give the same look settings everywhere, drawing never changes the game state, and the project
keeps real screenshots of the lit scene drawn by the GL renderer, not mock-ups.

**Why this priority**: the same app runs on every supported device; the visual regression (R03-G05-09) and the rules
depend on it.

**Independent Test**: a look digest pinned on the host and both simulators; one still per tier; the play fingerprint
before and after drawing; five lit PNGs per runtime with their SHA-256.

**Acceptance Scenarios**:

1. **Given** the look table, **When** tiers 0 … 3 are drawn, **Then** tier 0 has full shading, the thin-film sheen,
   the pulse and glow; tier 3 has no glow, no pulse and no thin-film sheen (the segment hues, the disc tints, the
   backdrop and the held-or-dim states stay); the colour roles and hues are the same on every tier.
2. **Given** the shared governor at tier t, **When** frames run over budget or recover, **Then** the presenter's tier
   follows the governor's level (shared rule, unchanged), and the look table's digest equals the pinned value on the
   host and both simulators.
3. **Given** the five curriculum levels at their target stacks, beat 0, tier 0, **When** the still test runs with the
   write switch, **Then** five lit PNGs per runtime are stored with their SHA-256 under
   `docs/apps/color-alchemy-spires/stills-lit/`, and the play state's fingerprint is unchanged by drawing.

### Edge Cases

- A beam that crosses no disc at its height: every segment has the source hue, and it is held only if the source
  equals the target.
- A disc that turns a beam by 6 (the opposite hue): the turn is drawn at the cell centre like any other.
- A beam whose line is 2 cells long (the smallest board): 3 segments, arc-length spans 0.75, 1, 0.75 of 2.5.
- A level whose beams are all unheld at a stacks state: nothing glows; the frame keeps its lit parts and backdrop.
- A cell with a rock or a fixed spire: rocks are lit stone (no tint); a fixed spire's discs are tinted and lit like
  plinth discs, its tip is lit gold.
- A tray slot whose kind is exhausted: its empty pad is drawn as lit stone (code 0); the tray never emits.
- A normal of zero length must not produce NaN colour; the shared base terms guard it.
- A view-size change or context loss rebuilds programs, tinted mesh copies and glow targets; nothing partial is drawn.
- The glow targets exceed the effect memory quota at a very large view: the shared effect renderer refuses the graph,
  passes the scene through without glow and records the error; at the largest supported view (2,048 × 2,732 px) every
  tier's graph fits the default quota.
- A shader compile failure on a runtime: the drawing falls back to the Lambert `ColorAlchemySpiresGeometryDrawing` of
  R03-G05-04 and records the reason; nothing crashes.
- The disc codes cannot be built for a part (a vertex outside every slot span): that part is drawn lit untinted, the
  reason is recorded, and every other part still draws lit.

## Requirements *(mandatory)*

### Functional Requirements

- **FR-R03G0505-001**: The parts MUST be lit with one directional key light, a hemisphere ambient term and a specular
  highlight, in linear light, in GLSL ES programs of the experience compiled through the shared shader path; the base
  terms MUST be the shared `LitShading`/`vc/lighting.glsl` (no game copy).
- **FR-R03G0505-002**: Glass discs MUST be tinted with the hue-wheel colour of their kind's turn (`HueWheel.z12` at step
  δ) and add the shared rim emission and, on tiers 0 … 2, the shared thin-film sheen at the grazing edges (so the face
  keeps its turn's tint), both kept below the glow's soft start; plinths, fixed-spire bases and the tray's pads MUST be
  lit pale stone (the tray's discs are glass), rocks lit dark stone and fixed-spire tips lit gold, none emitting above
  the glow's soft start.
- **FR-R03G0505-003**: Every beam segment MUST be drawn in the hue-wheel colour of its hue: segment 0 the source,
  segment j the field's trace after cell j − 1, the emitter sphere the source and the receiver sphere the beam's
  target; the segment of a vertex MUST follow from its arc-length fraction so that each turn sits at a cell centre.
- **FR-R03G0505-004**: Beam state (held or dim) MUST be derived from `ColorAlchemySpiresField.beamHolds` only, and the
  state and segment hues MUST reach the shader as uniforms (no mesh rebuild on a state or hue change alone).
- **FR-R03G0505-005**: Held beams MUST add an emissive core whose peak luminance exceeds the glow threshold, and a
  travelling pulse along the beam from the shared `TravellingWave` gain (position = arc-length fraction), from an
  integer beat (frame index modulo the beat period) and never from wall-clock time; Reduce Motion holds the beat at 0.
  Unheld beams and their receivers MUST NOT emit and their whole linear colour is capped at luminance 0.25.
- **FR-R03G0505-006**: The frame MUST be drawn over a radial gradient backdrop centred on the projection of the
  composition's bounds centre (the bounding-sphere centre of board and tray), brightest there and falling to its outer
  colour at the frame's corners, below 5 % luminance everywhere; the gradient MUST be a shared VisualCore function with
  a GLSL twin (proposal).
- **FR-R03G0505-007**: The shading MUST have a CPU twin evaluated from the same look settings; GPU and twin MUST agree
  within 2/255 per 8-bit channel on a parity grid for every part class and the backdrop on both simulator runtimes.
- **FR-R03G0505-008**: The frame MUST pass through the shared emissive pass configured from the tier's shared
  `GlowSetting`, with its Reduce Flashing rule (intensity halved, shared flash limit pass); no other post-processing is
  added.
- **FR-R03G0505-009**: A look table MUST define tiers 0 … 3 (shading switches, sheen, pulse and glow parameters,
  backdrop); colour roles, hues and the backdrop are the same on every tier; tier 3 has no glow, pulse or sheen. The
  tier MUST come from the shared `FrameTimeGovernor` (unchanged), and the table MUST have a SHA-256 digest of a
  canonical encoding written with the shared `LookEncoding`, pinned in tests and equal on the host and both
  simulators.
- **FR-R03G0505-010**: Drawing MUST NOT change the play state (fingerprint unchanged) and MUST NOT feed back into the
  rules; segment hues and beam states read the level and the stacks only.
- **FR-R03G0505-011**: GPU programs, tinted mesh copies and glow targets MUST belong to the GL context that made them;
  they MUST be rebuilt after context loss or resize and released on a memory warning, with no leaked GPU objects,
  through the shared `LitPartDrawing`. A shader build failure MUST fall back to the Lambert drawing of R03-G05-04 and
  record the reason.
- **FR-R03G0505-012**: Invalid look settings (non-finite values, out-of-range glow, sheen, pulse or backdrop
  parameters, a tier outside 0 … 3, a beat period outside its range) MUST be refused with reason code `r3-g05.look`;
  five lit stills per runtime MUST be drawn off screen through the GL path and stored as PNG evidence with their
  SHA-256; the photosensitive check MUST use the shared flash counter (proposal), which the four earlier lit still
  tests adopt.

### Input schema (proposal)

`SpireLook` per tier: `tier` (0 … 3), the shared `LitLight` (key direction, intensity, sky and ground ambient,
specular power and intensity), `glassRimPower` (0.5 … 16) and `glassRimIntensity` (0 … 4) (shared ranges),
`glassTint` (0 … 1, the share of the disc colour taken from its hue), `filmThickness` (100 … 1,000 nm),
`filmIndex` (1.2 … 2.0) and `filmStrength` (0 … 1, 0 = no sheen), `beamCore` (emissive gain 0 … 4), `pulseLength`
(0.05 … 1, of the beam's arc length), `pulseAmplitude` (0 … 0.5 of the core gain), `rhythmAmplitude` (0 … 0.3 of the
core gain), `beatPeriod` (60 … 720 frames), the backdrop (`inner` and `outer` linear colours, each channel 0 … 0.05,
`radius` 0.1 … 2 of the frame's half-diagonal, `falloff` 0.25 … 4), and the shared glow setting (nil for none, else
threshold 0 … 16, knee 0 … 1, intensity 0 … 1.5, radius 1 … 16, quality 0 or 1). Proposed tier values (tuned at
implement and recorded in the implementation log):

| Tier | Film strength | Pulse (length, amplitude) | Rhythm | Glow (threshold, knee, intensity, radius, quality) |
|---|---|---|---|---|
| 0 | 0.35 | 0.25, 0.20 | 0.10 | 0.55, 0.5, 1.0, 8, half |
| 1 | 0.35 | 0.25, 0.20 | 0.10 | 0.55, 0.5, 0.9, 6, half |
| 2 | 0.20 | 0.25, 0.15 | 0.08 | 0.55, 0.5, 0.8, 4, quarter |
| 3 | 0 (none) | none (0) | 0.08 | none |

Beat period 480 frames on every tier (8 s at 60 frames per second); backdrop inner (0.030, 0.020, 0.045), outer
(0.004, 0.003, 0.008), radius 1, falloff 1.5 on every tier.

**Segments (proposal).** A beam over n cells has n + 1 segments: the emitter run of 0.75 world units, n − 1 runs of 1
between cell centres, and the receiver run of 0.75; its arc length is n + 0.5. A tube vertex with arc-length fraction
s lies in segment 0 when s · (n + 0.5) < 0.75, else in segment min(n, ⌊s · (n + 0.5) − 0.75⌋ + 1). The hues of a beam
(at most 7) and its target reach the shader as a fixed uniform array of 7 hue steps (unused entries repeat the last)
plus the cell count and the held flag.

**Pulse and rhythm (proposal).** With s the arc-length fraction, b the beat and P the period, the emission gain is
the shared `TravellingWave.gain(core: beamCore, wave: pulseAmplitude, length: pulseLength, rhythm: rhythmAmplitude,
position: s, beat: b, period: P)`; its largest change per frame is the shared `TravellingWave.maxStep`.

**Backdrop (proposal).** With q the pixel's distance from the projected board centre divided by the frame's
half-diagonal, t = clamp(q ÷ radius, 0, 1)^falloff and colour = mix(inner, outer, t) — the shared radial gradient.

### Key Entities

- **SpireLook / SpireLookTable**: the look settings of one tier (above); the four tiers and their digest.
- **Shared radial gradient** (VisualCore, proposal): mix(inner, outer, clamp(q ÷ radius, 0, 1)^falloff) with its GLSL
  twin and checked parameters, usable by every backdrop.
- **Shared flash counter** (VisualCore test support, proposal): the flashes of a luminance series (swings of at least
  0.1 between local extremes whose darker end is below 0.8; two counted swings are one flash) and the most flashes in
  any window of a given length.
- **SpireBeamUniforms**: per beam its segment hues, target hue, cell count and held flag, from the field (the
  segment rule and the beam copies are `SpireBeamShading`).
- **SpireDiscCodes**: per plinth, fixed and tray part a copy of its mesh whose uv.x carries code ÷ 8 (0 for the base,
  pad or tip; k + 1 for a disc of tray kind k), and per beam a copy whose uv.x marks tube (0), emitter (0.5) or
  receiver (1) (clarifications 1, 2).
- **SpireShading (CPU twin)**: the colour of a part class from the shared base terms plus its tint, sheen and emission
  rules, and the backdrop colour.
- **ColorAlchemySpiresLitDrawing** (iOS): draws a scene snapshot lit, with disc codes, beam uniforms, beat and
  backdrop, through the glow.

## Success Criteria *(mandatory)*

### Measurable Outcomes

- **SC-R03G0505-001**: GPU shading equals its CPU twin within 2/255 per channel over a 64 × 64 parity grid for each
  part class and the backdrop on 2 of 2 simulator runtimes.
- **SC-R03G0505-002**: In 5 of 5 tier-0 stills the mean luminance of the lit frame before the glow pass decreases in
  the order held beam, glass disc, plinth, rock, backdrop (classes absent from a level are skipped and counted), and
  every held beam segment with at least 30 masked pixels has the segment's hue as the nearest wheel colour of its mean
  chromaticity.
- **SC-R03G0505-003**: Segment hues equal the field's source and trace at 100 % of beam segments over the 200 scenes
  of the curriculum (100 levels × start and target stacks), and the segment of a vertex equals its arc-length span at
  100 % of tube vertices of those scenes.
- **SC-R03G0505-004**: Beam states equal `beamHolds` in 100 % of the 200 curriculum scenes; every beam is held at every
  target stacks state; unheld beams and their receivers stay at luminance ≤ 0.25 in the CPU twin over the parity grid.
- **SC-R03G0505-005**: In 5 of 5 tier-0 stills the glow raises the mean linear luminance of the 4-px band outside the
  held beams' silhouettes by at least 0.02 over the same still without glow; backdrop pixels farther than 16 px from
  every part stay below 5 % luminance; at tier 3 the band is unchanged.
- **SC-R03G0505-006**: Over one beat period (480 frames at 128 × 128 px), no 8 × 8 region shows more than 3 flashes in
  any 60-frame window (WCAG 2.x general flash threshold, 3 per second) by the shared flash counter; with Reduce
  Flashing the glow intensity is half and the shared flash limit pass runs; with Reduce Motion two frames at different
  frame indices are byte-equal.
- **SC-R03G0505-007**: The look-table digest is equal on 3 of 3 platforms (host, iOS 27.2, iOS 26.5); at least 6
  invalid look settings are refused with `r3-g05.look`; a forced shader failure draws the Lambert fallback; 0 leaked
  GPU objects after release; 0 changes to the play fingerprint; the shared pieces pass their own VisualCore tests
  (gradient twin parity, flash counter cases) and the four earlier games' flash tests pass unchanged after adopting the
  shared counter.
- **SC-R03G0505-008**: 5 lit stills per runtime are stored with their SHA-256 and differ between the runtimes by at
  most 2/255 per channel; the lit frame's GPU cost is measured on devices only, never claimed from the simulator.

## Replay, invalid actions, UI and limits

- **Replay**: a replay gives the stacks per step; each frame is recompiled and drawn with the same look and the beat
  of its frame index, so a replay looks the same; nothing depends on wall-clock time.
- **Invalid action**: refused by the rule kernel (R03-G05-01); the frame shows the unchanged state.
- **UI**: no controls; the quality tier comes from the governor (or a fixed tier in tests).
- **Limits**: glow intensity ≤ 1.5; beat period 60 … 720 frames; pulse plus rhythm amplitude ≤ 0.8 of the core gain;
  at most 7 hues per beam and 12 beams; glow targets within the shared effect quota; four tiers; one disc code per
  vertex of the plinth, fixed and tray copies (at most the scene's vertex budget of R03-G05-04).
- **Memory**: beside the R03-G05-04 meshes, at a 1,290 × 2,796 px view a frame holds the effect scene target (about
  14 MB), an owned colour and depth target (about 29 MB), the disc-coded copies of the plinth, fixed and tray meshes
  (under 0.6 MB) and, at tier 0, two half-size blur targets (about 14 MB). All are released on a memory warning.
- **Determinism**: the look, shading, segment hues, beam states, backdrop and governor use no time, randomness or
  noise; the beat is the only animation input.
- **Accessibility**: Reduce Flashing halves the glow and adds the flash limit; Reduce Motion holds the beat; disc kinds
  stay distinguishable without colour (side count k + 3, from R03-G05-04), and beam state is shown by brightness as
  well as hue. Touch, focus and spoken descriptions belong to R03-G05-06 and R03-G05-07.
- **Portability**: GLSL ES 3.0 through the shared expansion; no extension beyond those R03-F02 proved on both runtimes.
- **Originality and licensing**: shaders and look are written in code from the shared library; no asset, texture,
  font or third-party shader.
- **Paid content, privacy, no ads**: no network, purchase, tracking or advertising code.

## Counterexamples (real cases the look must catch)

1. Colouring a whole beam with its arrival hue hides every turn; the player cannot see which disc changed the light.
   Each segment carries its own hue from the field's trace, turning at the cell centre.
2. A beam that glows before it arrives right lies to the player; beam emission is gated by `beamHolds` and unheld
   beams are capped below the glow's soft start.
3. A pulse driven by wall-clock time makes a replay and a still differ run to run; the beat comes from the frame index
   and Reduce Motion stills must be byte-equal.

## Impossible states

A tier outside 0 … 3; a glow intensity above 1.5; a beat period outside 60 … 720; a held beam for a beam the field
says fails; a segment hue outside 0 … 11 or different from the trace; a lit frame that changes the play fingerprint; a
look digest that differs between platforms; a GPU object kept after release.

## Rejection as a duplicate

This feature is rejected if it duplicates R03-F05 surface functions, the R02-F07 emissive pass or the flash limit, the
R03-G02-05 shared lighting or governor, the R03-G03-05 glow setting or lit part drawing, the R03-G04-05 look encoding
or travelling-wave gain, or the hue wheel; or if it puts a radial gradient or a flash counter into the Color Alchemy
Spires targets instead of VisualCore. A new shared piece goes to VisualCore with a CPU twin where it has GLSL, `///`
docs, tests, an API baseline update and the reference regression.

## Exit gates

Host tests of the look table, twin, segment hues, disc codes and beam states; VisualCore tests of the shared pieces
and the public API baseline; parity, stills, safety, fallback and leak tests on iOS 27.2 and 26.5; the four earlier
games' flash tests after adoption; CI command locally; the reference regression in two chunks (VisualCore changes);
docs check; script tests; converge clean; seal and record.

## Proposed files (not yet built)

- VisualCore (shared): the radial gradient with its GLSL twin `vc/radial.glsl`; the flash counter in
  VisualCoreTestSupport; tests and README entries; the four earlier lit still tests switched to the shared counter.
- `Packages/ExperiencesRound03/ColorAlchemySpires/Scene/ColorAlchemySpiresLook.swift` — look settings, table, digest,
  refusals.
- `Packages/ExperiencesRound03/ColorAlchemySpires/Scene/SpireShading.swift` — the CPU twin of the part classes and
  the backdrop.
- `Packages/ExperiencesRound03/ColorAlchemySpires/Scene/SpireBeamShading.swift` — segment hues, beam states and disc
  codes.
- `Packages/ExperiencesRound03/ColorAlchemySpires/SceneTests/ColorAlchemySpiresLookTests.swift` — host tests.
- `Packages/ExperiencesRound03/ColorAlchemySpires/Experience/ColorAlchemySpiresShaders.swift` — the GLSL sources.
- `Packages/ExperiencesRound03/ColorAlchemySpires/Experience/ColorAlchemySpiresLitDrawing.swift` — lit drawing,
  backdrop and glow.
- `Packages/ExperiencesRound03/ColorAlchemySpires/ExperienceTests/ColorAlchemySpiresLookParityTests.swift` and
  `ColorAlchemySpiresLitStillTests.swift` — simulator parity, stills, safety, fallback and leaks.

## Assumptions

- Colour roles of R03-G05-04 stay for the Lambert fallback; the lit drawing replaces them with lit stone, glass tints
  and beam hues.
- The shared emissive pass and flash limit are sufficient; no new post-processing pass is needed. The backdrop is
  drawn in the scene pass, before the parts, not as post-processing.
- Same-height conflicts between neighbouring discs are shown by the clue features (R03-G05-06/07), not by this look.
- Frame budget for the governor: 16.7 ms (60 frames per second); device thresholds are confirmed in the device
  campaign.
- The beat's frame index comes from the presenter (R03-G05-06/07); this feature takes it as an input.
- Stills are simulator evidence only; device appearance and performance wait for the device campaign.
