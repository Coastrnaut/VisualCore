# Feature Specification: R03-G07-05 — Bessel Fountain: GLSL lighting and post-processing visual signature

**Feature Branch**: `r03-g07-05-glsl-lighting-and-post-processing-v` (spec directory only; work on `main`)

**Created**: 2026-12-06

**Status**: Draft

**Ledger gate**: R03-G07-05 (migration ledger, game feature of experience R03-G07) · FR-R03G0705-###,
SC-R03G0705-###, T-R03G0705-###

**Input**: the archived R03-G07-05 `/speckit-specify` prompt (round3.md line 7870) with the canonical overrides of
the invocation. Product intent: "Choose radial wave modes that raise a fountain into a target sculpture." Feature
contract: "Implement original GLSL ES shader pipeline, real renderer hero scenes, safe bloom, adaptive visual
quality." Hero art: concentric liquid-looking waves form a glowing tower; analytic oscillators, Fourier curve meshes,
interference heightfields and emissive colour. Math basis: u(t) = Σ A_i sin(ω_i t + φ_i) with quantized ratios and
phases; in this game the ring heights h(k) = Σ level · D_R(mode, k) in exact integers (R03-G07-01).

Canonical overrides:

- **Packaging (ADR-0009).** This feature adds sources to the existing `BesselFountainScene` and
  `BesselFountainExperience` targets of `Packages/ExperiencesRound03` (experience R03-G07 only). It adds no app target,
  bundle identifier, scheme or store listing; the app does not link the experience before its integration gate
  X-R03-G07. The experience is premium; entitlement comes from the shared purchase controller, untouched here.
- **No new renderer.** Everything is drawn through the existing OpenGL ES → ANGLE → Metal path with the shared
  adapters: the keyed lit part drawing and its lifecycle in VisualCoreRendering, the shared GLSL library under
  `GLSL/vc/`, and the shared emissive post-processing pass with its flash limit inside the shared `EffectScene`.
- **Maximal reuse (owner ruling, 2026-12-03).** The base lighting, the glass terms, the per-vertex part code, the
  travelling-wave gain, the radial backdrop, the look encoding, the frame-time governor, the checked glow setting, the
  keyed lit part drawing with its lifecycle and effect slot, the flash counter and the still probes are used as they
  are. A piece this game would otherwise write that a second game would copy is proposed as shared VisualCore API,
  decided by a copy check at plan; nothing game-specific moves.
- **Device-only items:** frame time, thermal behaviour and the look on D1–D3 (after ImplementationLock-100).
  **Owner-only items:** none.
- **Prior completions (traceability, the last two):**
  - R03-G07-03 (pass 2026-12-06): the 100-level curriculum in 5 bands of 20 (bundled, pinned digest; each entry a
    level, its target setting and its witness), on the shared `CurriculumBandAssembly`.
  - R03-G07-04 (pass 2026-12-06): `BesselFountainSceneCompiler` (the basin's rim, the fountain sheet through the exact
    ring heights, crown sleeves, lid slabs merged by the union rule, four emitters with mode and level beads, the pump's
    tiles; crown, lid and pump records; five pinned scene digests), the shared `Mesh.band`, and the iOS
    `BesselFountainGeometryDrawing` (flat colour roles with depth through `PartMeshDrawing`, five GL stills per runtime,
    identical bytes on iOS 27.2 and 26.5).
- **Shared features reused (never forked):** R03-G02-05 `LitShading`/`vc/lighting.glsl` and `FrameTimeGovernor`;
  R03-G03-05 `GlowSetting` and `LitPartDrawing`; R03-G04-05 `LookEncoding` and `TravellingWave`/`vc/wave.glsl`;
  R03-G05-05 `RadialGradient`/`vc/radial.glsl` and `FlashCounter`; R03-G06-05 the per-vertex part code
  (`vc/code.glsl`) and the glass shading (`vc/glass.glsl`); R03-G06-06 the lit drawing lifecycle, effect slot,
  backdrop frame and still probes; R03-F05 `vc_rimEmission` with its CPU twin `SurfaceShading`; R02-F07 emissive pass
  and `flashLimit`; `ShaderMeshRenderer`; `StillCapture`; `ProjectedCoverage`; the core's `BesselFountainBasin`
  (`heights`, `judge`, `FountainJudgement.rises`).

## Clarifications

### Session 2026-12-06

Resolved autonomously (owner rule: no routine questions), recommended option first; rejected alternatives recorded.
Checked read-only against the shared and game API: `LitShading.base/specular(normal:toViewer:light:)`, `luminance`,
`capLuminance(_:cap:)`, `fitted` and `encode`, and `LitLight(keyLight:keyIntensity:ambientSky:…)`;
`GlassShading.facing`, `rim`, `film`, `tint(white:colour:share:)` and `colour(tint:albedo:lit:specular:…)`;
`VertexCode.coded(_:runs:scale:)` with `VertexCodeRun(count:code:)`, `value(code:scale:)` and `code(uvx:scale:)`;
`TravellingWave.gain(core:wave:length:rhythm:position:beat:period:)`, `maxStep` and `reducedBeat`;
`RadialGradient(inner:outer:radius:falloff:)` with `color(at:)`; `DrumModes.scale` 1,024 (every row starts at 1,024 at
the centre), so |h| ≤ 1,024 · Σ |level| ≤ 1,024 · P. The R03-G07-04 layouts (verified from
`BesselFountainSceneCompiler`): the crowns part merges one band per crown in level order (a solid column on ring 0);
the lids part merges one band per slab of `lidSlabs` in order; an emitter merges its cached stand, its m mode-bead
spheres, then its |ℓ| level beads (spheres for ℓ > 0, discs for ℓ < 0); the pump merges P bevelled boxes in tile order,
the first `pumpUsed` tall. Ripple Clockwork's `ClockRippleSheet` writes uv.x = (s + 1) ÷ 2 with s = (z − planeZ) ÷
amplitude clamped to −1 … 1 (0 for a zero amplitude).

- Q: How does a crown, lid, emitter or pump vertex tell the shader which piece it belongs to? → A: by the R03-G07-04
  merge order and exact counts, in a coded copy through the shared `VertexCode` (run lengths taken from one piece built
  with the compiler's own call and detail row): crowns code c + 1 per crown (scale 32; at most 17 crowns), lids code
  s + 1 per slab (scale 16; at most 8 slabs), emitter code 0 for the stand, 1 … m for the mode beads and m + 1 …
  m + |ℓ| for the level beads (scale 16; at most 1 + 5 + 3 codes), pump code j + 1 per tile (scale 16; at most 12).
  Totals that do not match are the edge case "part codes cannot be built". Rejected: codes from vertex positions (a
  sleeve on ring 1 and a slab's inner edge share radii; the order is exact) and one part per piece (up to 40 more draw
  calls).
- Q: How does the sheet's glow follow the heights without a per-ring uniform? → A: the sheet's lit copy carries a
  height ramp in uv.x: t = (clamp(y ÷ Y, −1, 1) + 1) ÷ 2 with y the vertex's world height and Y the level's reach, the
  world height of 1,024 · P units (the most any setting of the level can raise a ring); the emission gain is glowBase +
  glowSpan · t, times `risingGain` when the fountain rises, times the ripple gain. The look keeps the not-rising peak
  below the glow threshold and the rising peak above it. Rejected: a fixed scale of 12,288 units (most levels would use
  a third of the ramp), the setting's own maximum (a ring's glow would change when another ring changes) and a
  per-ring uniform array (17 floats and a ring index per vertex for what one number per vertex says).
- Q: Which parts glow, and in which colours? → A: the sheet emits water blue (0.20, 0.65, 0.95) times its gain; a
  passed crown's whole sleeve emits gold (1.0, 0.78, 0.35) times `crownCore`, an unpassed one is dim gold with its
  linear colour capped at 0.25; lid slabs are frosted glass through the shared `GlassShading` (white tint, sheen on
  tiers 0 … 2), a touched slab tinted amber (1.0, 0.55, 0.15) by `lidTint`, capped below the glow's soft start; mode
  beads cool white (0.85, 0.90, 1.0), level beads cyan (0.30, 0.90, 1.0) for ℓ > 0 and magenta (1.0, 0.35, 0.80) for
  ℓ < 0, times `beadCore`; used pump tiles amber (1.0, 0.70, 0.30) times `pumpCore`, unused tiles lit dark metal; rim,
  plinths, locks and columns lit silver metal. Beads and tiles stay below the soft start. Rejected: glowing lids (a
  touched lid would bloom like a goal) and colour-only bead signs (spheres and discs already differ in shape).
- Q: At which settings are the lit stills drawn? → A: the five curriculum levels (bf-001, bf-021, bf-041, bf-061,
  bf-081) at their target settings (every crown passed, no lid touched, the fountain rising), tier 0, beat 0,
  256 × 256, stored per runtime under `docs/apps/bessel-fountain/stills-lit/<runtime>/`, each runtime's PNGs within
  2/255 per channel of the other's; the dim-crown check uses the first of the five whose start setting leaves a crown
  unpassed, and the touched-lid check the first curriculum entry, in curriculum order, whose start setting touches a
  lid, both drawn but not stored (if no entry's start touches a lid, the lid check runs in the CPU twin only and the
  reason is recorded). Rejected: start settings for the stored stills (the blaze and the passed crowns would not show)
  and byte equality across runtimes (the blur's float rounding is not guaranteed equal).
- Q: What, if anything, moves to VisualCore? → A: the height ramp, which Ripple Clockwork already writes inline and
  this game would copy: a shared piece in VisualCoreScenes that returns a copy of a mesh whose uv.x is
  (clamp((p · axis − plane) ÷ scale, −1, 1) + 1) ÷ 2 per vertex (0.5 for a scale of 0 or less), uv.y kept. Ripple
  Clockwork's sheet forwards to it with its scene digests and lit stills unchanged (else its inline loop stays and the
  reason is recorded). It needs no GLSL twin: the shaders read uv.x as given. Everything else is used as it is; nothing
  game-specific moves. Rejected: a Bessel Fountain copy (owner ruling 2026-12-03) and a new per-vertex stream (a change
  to the shared `Mesh` and `ShaderMeshRenderer`).

## Product meaning

The look is what makes Bessel Fountain recognisable: a round basin of dark water stands in a deep teal night whose
centre glows faintly. The fountain is a sheet of liquid light: where the rings stand high it glows brighter, so the
setting the player chooses rises as a luminous sculpture of concentric terraces, and slow ripples run outward across
it from the centre, so it reads as water, not stone. Each crown is a ring of light that waits dim until the fountain's
height at its ring lies inside its window, then shines gold; each lid is a pane of frosted glass that turns a warning
amber when the fountain touches it. The four emitters stand on lit metal plinths; their beads glow softly, cool for a
positive level and warm for a negative one, so the player sees each mode and its sign. The pump's used tiles glow,
the unused stay dark. When every crown passes and no lid is touched, the fountain rises: its sheet blazes as a
glowing tower. This feature lights the meshes of R03-G07-04, adds the liquid shading of the sheet, the height glow and
the ripple, the crown, lid, bead and pump states, the rising blaze, the backdrop and the glow, and keeps the picture
safe (no flashing) and affordable on every quality tier. The picture only portrays the truth: nothing in the shading
changes what the rules judge.

## User Scenarios & Testing *(mandatory)*

### User Story 1 - A lit fountain of liquid light in a luminous night (Priority: P1)

The player sees the fountain sheet as lit water whose brightness rises with its height, lit metal plinths and rim,
softly glowing beads, frosted lid panes, and behind them a radial backdrop that is brightest under the basin's centre
and fades to black at the frame's corners.

**Why this priority**: this is the hero art and the game's identity.

**Independent Test**: draw the five curriculum stills (bf-001, bf-021, bf-041, bf-061, bf-081) at their target
settings through the GL path at tier 0 and measure each part class's masked pixels (`ProjectedCoverage`); compare GPU
shading with its CPU twin on a parity grid.

**Acceptance Scenarios**:

1. **Given** a compiled scene at tier 0 and the target setting, **When** it is drawn lit, **Then** the mean luminance
   order is passed crown > fountain sheet > emitter beads > metal (rim, plinths, columns) > backdrop, and a part facing
   away from the key light is still visible (ambient), never pure black.
2. **Given** a grid of normals, view directions, heights, part codes and beats, **When** the GPU shading and its CPU
   twin are evaluated for each part class and for the backdrop, **Then** they agree within 2/255 per 8-bit channel.
3. **Given** two places on the sheet at heights h1 < h2 with the same normal, view and ripple gain, **When** they are
   shaded, **Then** the place at h2 is at least as bright as the place at h1 (the height glow is monotone).

### User Story 2 - The sheet shows the heights and ripples like water (Priority: P1)

The sheet's height glow follows the exact ring heights the core computes; a slow ripple runs outward from the centre
along the sheet; changing a slot's mode or level changes the glow where the heights change.

**Why this priority**: "raise a fountain into a target sculpture" is the puzzle; the shading must show the heights the
rules compute.

**Independent Test**: on the host, derive the glow gain at every ring for every curriculum level at start and target
settings and compare it with the gain of `BesselFountainBasin.heights`; animate the beat and measure the ripple's
direction in the CPU twin.

**Acceptance Scenarios**:

1. **Given** a level and setting, **When** the glow gain at ring k is derived, **Then** it is the look's gain of the
   height `heights(level, setting:)[k]`, read from the core only.
2. **Given** beats b and b + 1 below the period, **When** the ripple gain is evaluated along the sheet, **Then** its
   crest moves outward (away from the axis) by the shared travelling-wave rule.
3. **Given** a lit tier-0 still, **When** the sheet's masked pixels over its highest ring and over its lowest ring are
   averaged, **Then** the highest ring's mean luminance is above the lowest ring's.

### User Story 3 - Crowns light up, lids warn, the fountain rises (Priority: P1)

A crown whose ring height lies in its window glows gold; one that does not stays dim, below the glow threshold. A lid
the fountain touches turns amber, below the glow threshold; an untouched lid is clear frosted glass. When the setting
rises (every crown passed, no lid touched), the sheet blazes.

**Why this priority**: the crowns and lids are the goal and the hazard; the player must see which crowns pass, which
lids are touched, and when the fountain rises.

**Independent Test**: on the host, derive each crown's and each lid slab's state and the rising state from `judge` for
start and target settings of every curriculum level; in the target-setting stills (rising) measure crowns and sheet; in
a start-setting still with an unpassed crown or a touched lid measure that part.

**Acceptance Scenarios**:

1. **Given** a level and setting, **When** the states are derived, **Then** crown c is passed exactly when
   `judge(level, setting:).crowns[c].passed`, a lid slab is touched exactly when a lid it covers is touched, and the
   fountain rises exactly when `judge(level, setting:).rises`; the derivation reads the core only.
2. **Given** a passed crown, **When** its sleeve is shaded, **Then** it carries an emissive gold band that reaches the
   glow; **given** an unpassed crown, **Then** it has no emission and its whole linear colour is capped at luminance
   0.25; **given** a touched lid, **Then** it is tinted amber, emits nothing and stays below the glow's soft start.
3. **Given** a step that changes a crown's or a lid's state or the rising state, **When** the next frame is drawn,
   **Then** the new states reach the shader as uniforms (the states alone rebuild no mesh).

### User Story 4 - Rippling water and a breathing glow, safely (Priority: P1)

A slow ripple runs outward across the sheet; bright parts get a soft halo, yet the glow never washes out the frame and
never flashes. Reduce Motion stops the ripple; Reduce Flashing halves the glow.

**Why this priority**: the moving light and the glow are the signature; photosensitive safety is not optional.

**Independent Test**: draw the stills with and without the glow and compare the band just outside the sheet's and the
passed crowns' silhouettes; animate the beat over one period and count flashes per region.

**Acceptance Scenarios**:

1. **Given** tier 0 and a rising setting, **When** the glow runs, **Then** the 4-px band outside the sheet's and the
   passed crowns' silhouettes gains at least 0.02 mean linear luminance over the same frame without glow, and backdrop
   pixels farther than 16 px from every part stay below 5 % luminance.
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

**Why this priority**: the same app runs on every supported device; the visual regression (R03-G07-09) and the rules
depend on it.

**Independent Test**: a look digest pinned on the host and both simulators; one still per tier; the play fingerprint
before and after drawing; five lit PNGs per runtime with their SHA-256.

**Acceptance Scenarios**:

1. **Given** the look table, **When** tiers 0 … 3 are drawn, **Then** tier 0 has full shading, the ripple, the lid
   sheen and glow; tier 3 has no glow, no ripple and no sheen (the height glow, the crown, lid and pump states, the
   rising blaze and the backdrop stay).
2. **Given** the shared governor at tier t, **When** frames run over budget or recover, **Then** the presenter's tier
   follows the governor's level (shared rule, unchanged), and the look table's digest equals the pinned value on the
   host and both simulators.
3. **Given** the five curriculum levels at their target settings, beat 0, tier 0, **When** the still test runs with
   the write switch, **Then** five lit PNGs per runtime are stored with their SHA-256 under
   `docs/apps/bessel-fountain/stills-lit/`, and the play state's fingerprint is unchanged by drawing.

### Edge Cases

- A level without lids: no lid part; nothing warns; the stills still glow from the sheet and the passed crowns.
- A fountain whose heights are all 0 (every level 0): the sheet lies flat on the rest plane with the base glow only;
  nothing divides by the height range.
- A negative height (a trough): the sheet below the rest plane gets the glow of its height by the same rule (dimmer
  than the rest plane), never a negative or non-finite gain.
- A crown on ring 0 (a column, not a sleeve): coded and lit like any other crown.
- Two lids merged into one slab (R03-G07-04 union rule): the slab is touched when either lid is touched; its code is the
  slab's index, not a lid's.
- A fixed slot (no level column): its lock and beads are lit like any other emitter; it has no level beads to glow
  when its level is 0.
- A setting that uses the whole pump: every tile glows; one that uses none: every tile is dark metal.
- A setting at start where nothing passes: nothing blazes; the frame keeps its lit parts and backdrop.
- A normal of zero length must not produce NaN colour; the shared base terms guard it.
- A view-size change or context loss rebuilds programs, the GPU buffers of the coded mesh copies and glow targets (the
  coded copies themselves are CPU data and are kept); nothing partial is drawn.
- The glow targets exceed the effect memory quota at a very large view: the shared effect renderer refuses the graph,
  passes the scene through without glow and records the error; at the largest supported view (2,048 × 2,732 px) every
  tier's graph fits the default quota.
- A shader compile failure on a runtime: the drawing falls back to the flat `BesselFountainGeometryDrawing` of
  R03-G07-04 and records the reason; nothing crashes.
- The part codes cannot be built for a part (a vertex that no rule places): that part is drawn lit untinted, the reason
  is recorded, and every other part still draws lit.

## Requirements *(mandatory)*

### Functional Requirements

- **FR-R03G0705-001**: The parts MUST be lit with one directional key light, a hemisphere ambient term and a specular
  highlight, in linear light, in GLSL ES programs of the experience compiled through the shared shader path; the base
  terms MUST be the shared `LitShading`/`vc/lighting.glsl` (no game copy).
- **FR-R03G0705-002**: The fountain sheet MUST be shaded as lit water: a liquid tint, the shared rim emission at grazing
  angles, and an emissive height glow that is a monotone function of the world height, carried per vertex in the
  sheet's lit copy as the shared height ramp over the level's reach (clarification 2; the sheet's vertices lie exactly
  at the scaled ring heights, R03-G07-04); the rim (basin), plinths, locks and columns MUST
  be lit metal, the lid slabs frosted glass through the shared glass shading, none of them emitting above the glow's
  soft start.
- **FR-R03G0705-003**: The ripple MUST be the shared `TravellingWave` gain along the sheet's radius (position = the
  radius divided by the basin's outer radius), from an integer beat (frame index modulo the beat period) and never from
  wall-clock time, moving outward; Reduce Motion holds the beat at 0.
- **FR-R03G0705-004**: Crown states (passed or dim), lid slab states (touched or clear) and the rising state MUST be
  derived from `BesselFountainBasin.judge` only, and MUST reach the shader as uniforms (no mesh rebuild on a state
  change alone); the vertices of crown c MUST carry the part code c + 1 and those of lid slab s the code s + 1,
  following from the R03-G07-04 merge order and counts through the shared per-vertex part code.
- **FR-R03G0705-005**: Passed crowns MUST add an emissive gold band whose peak luminance exceeds the glow threshold;
  unpassed crowns MUST NOT emit and their whole linear colour is capped at luminance 0.25; touched lids MUST be tinted
  amber, never emitting and staying below the glow's soft start. When the fountain rises, the sheet's height glow MUST
  be raised by the look's rising gain; when it does not, the sheet's emission stays below the glow threshold.
- **FR-R03G0705-006**: Emitter beads MUST glow softly below the glow's soft start: mode beads in a neutral cool white,
  level beads cool (cyan) for a positive level and warm (magenta) for a negative level, so the sign is shown by shape
  (sphere or disc, R03-G07-04) and colour; the pump's used tiles MUST glow amber below the soft start and unused tiles
  stay lit dark metal; the bead and tile codes follow the R03-G07-04 merge order.
- **FR-R03G0705-007**: The frame MUST be drawn over the shared radial gradient backdrop (`RadialGradient`,
  `vc_radialGradient`) centred on the projection of the scene's bounds centre, brightest there and falling to its outer
  colour at the frame's corners, below 5 % luminance everywhere.
- **FR-R03G0705-008**: The shading MUST have a CPU twin evaluated from the same look settings; GPU and twin MUST agree
  within 2/255 per 8-bit channel on a parity grid for every part class and the backdrop on both simulator runtimes.
- **FR-R03G0705-009**: The frame MUST pass through the shared emissive pass configured from the tier's shared
  `GlowSetting`, with its Reduce Flashing rule (intensity halved, shared flash limit pass); no other post-processing is
  added.
- **FR-R03G0705-010**: A look table MUST define tiers 0 … 3 (shading switches, sheen, ripple and glow parameters,
  backdrop); the height glow, the states and the backdrop are the same on every tier; tier 3 has no glow, ripple or
  sheen. The tier MUST come from the shared `FrameTimeGovernor` (unchanged), and the table MUST have a SHA-256 digest of
  a canonical encoding written with the shared `LookEncoding`, pinned in tests and equal on the host and both
  simulators.
- **FR-R03G0705-011**: Drawing MUST NOT change the play state (fingerprint unchanged) and MUST NOT feed back into the
  rules. GPU programs, coded mesh copies and glow targets MUST belong to the GL context that made them; they MUST be
  rebuilt after context loss or resize and released on a memory warning, with no leaked GPU objects, through the shared
  lit drawing and its lifecycle. A shader build failure MUST fall back to the flat drawing of R03-G07-04 and record the
  reason.
- **FR-R03G0705-012**: Invalid look settings (non-finite values, out-of-range glow, height glow, ripple, sheen or
  backdrop parameters, a tier outside 0 … 3, a beat period outside its range) MUST be refused with reason code
  `r3-g07.look`; five lit stills per runtime MUST be drawn off screen through the GL path and stored as PNG evidence
  with their SHA-256; the photosensitive check MUST use the shared flash counter; the height ramp MUST be a shared
  VisualCore piece (proposal), adopted by Ripple Clockwork with its scene digests and lit stills unchanged.

### Input schema (proposal)

`FountainLook` per tier: `tier` (0 … 3), the shared `LitLight` (key direction, intensity, sky and ground ambient,
specular power and intensity), the sheet's `waterTint` (linear colour, each channel 0 … 1), `waterRimPower`
(0.5 … 16) and `waterRimIntensity` (0 … 4) (shared ranges), the height glow `glowBase` (0 … 1), `glowSpan` (0 … 2,
the extra gain over the height range) and `risingGain` (1 … 4), `crownCore` (emissive gain 0 … 4), `lidTint`
(0 … 1), `lidSheen` (0 … 1, 0 = no sheen), `beadCore` and `pumpCore` (0 … 1, kept below the soft start),
`rippleLength` (0.05 … 1, of the basin radius), `rippleAmplitude` (0 … 0.5), `rhythmAmplitude` (0 … 0.3),
`beatPeriod` (60 … 720 frames), the backdrop (the shared `RadialGradient`: `inner` and `outer` linear colours, each
channel 0 … 0.05, `radius` 0.1 … 2 of the frame's half-diagonal, `falloff` 0.25 … 4), and the shared glow setting (nil
for none, else threshold 0 … 16, knee 0 … 1, intensity 0 … 1.5, radius 1 … 16, quality 0 or 1). Proposed tier values
(tuned at implement and recorded in the implementation log):

| Tier | Lid sheen | Ripple (length, amplitude) | Rhythm | Glow (threshold, knee, intensity, radius, quality) |
|---|---|---|---|---|
| 0 | 0.40 | 0.30, 0.25 | 0.10 | 0.55, 0.5, 1.0, 8, half |
| 1 | 0.40 | 0.30, 0.25 | 0.10 | 0.55, 0.5, 0.9, 6, half |
| 2 | 0.25 | 0.30, 0.15 | 0.08 | 0.55, 0.5, 0.8, 4, quarter |
| 3 | 0 (none) | none (0) | 0.08 | none |

Beat period 480 frames on every tier (8 s at 60 frames per second); backdrop inner (0.010, 0.030, 0.040), outer
(0.002, 0.005, 0.008), radius 1, falloff 1.5 on every tier.

**Height glow (proposal).** With y the sheet vertex's world height and Y the level's reach (the world height of
1,024 · P units), t = (clamp(y ÷ Y, −1, 1) + 1) ÷ 2 is carried in uv.x of the sheet's lit copy (the shared height
ramp); the glow gain is glowBase + glowSpan · t, times `risingGain` when the fountain rises; the sheet's emission is
the water tint times that gain times the ripple gain.

**Part codes (proposal).** Crowns part: code c + 1 for a vertex of crown c's sleeve or column (scale 32); lids part:
code s + 1 for a vertex of slab s (slabs in `lidSlabs` order; scale 16); emitter part: code 0 for the stand, codes
1 … m for the mode beads and m + 1 … m + |ℓ| for the level beads (scale 16); pump part: code j + 1 for tile j (scale
16). Run lengths are the exact vertex counts of one piece built with the compiler's own call; the decode is the shared
one.

### Key Entities

- **FountainLook / FountainLookTable**: the look settings of one tier (above); the four tiers and their digest.
- **Shared height ramp** (VisualCore, proposal): a mesh copy whose uv.x carries the normalised height of each vertex
  along an axis about a plane and scale (clarification 5); used by Ripple Clockwork's sheet and this game's sheet.
- **FountainPartCodes**: the coding rules of the crowns, lids, emitter and pump parts (runs by merge order and exact
  vertex counts).
- **FountainStateUniforms**: per crown its passed flag, per lid slab its touched flag, per emitter its level sign, the
  pump use and the rising flag.
- **FountainShading (CPU twin)**: the colour of a part class from the shared base terms plus its tint, glow, sheen and
  emission rules, and the backdrop colour.
- **BesselFountainLitDrawing** (iOS): draws a scene snapshot lit, with part codes, state uniforms, beat and backdrop,
  through the glow.

## Success Criteria *(mandatory)*

### Measurable Outcomes

- **SC-R03G0705-001**: GPU shading equals its CPU twin within 2/255 per channel over a 64 × 64 parity grid for each
  part class and the backdrop on 2 of 2 simulator runtimes.
- **SC-R03G0705-002**: In 5 of 5 tier-0 stills (target settings) the mean luminance of the lit frame before the glow
  pass decreases in the order passed crown, fountain sheet, emitter beads, metal, backdrop, and the sheet's highest
  ring is brighter than its lowest.
- **SC-R03G0705-003**: The height glow gain at every ring equals the look's gain of the core's height at 100 % of the
  rings over the 200 scenes of the curriculum (100 levels × start and target settings), and the part code of a vertex
  equals its crown, slab, bead or tile at 100 % of the coded vertices of those scenes.
- **SC-R03G0705-004**: Crown, lid and rising states equal `judge` in 100 % of the 200 curriculum scenes; every crown
  passes, no lid is touched and the fountain rises at every target setting; unpassed crowns stay at luminance ≤ 0.25
  and touched lids below the glow's soft start in the CPU twin over the parity grid.
- **SC-R03G0705-005**: In 5 of 5 tier-0 stills the glow raises the mean linear luminance of the 4-px band outside the
  sheet's and passed crowns' silhouettes by at least 0.02 over the same still without glow; backdrop pixels farther
  than 16 px from every part stay below 5 % luminance; at tier 3 the band is unchanged.
- **SC-R03G0705-006**: Over one beat period (480 frames at 128 × 128 px), no 8 × 8 region shows more than 3 flashes in
  any 60-frame window (WCAG 2.x general flash threshold, 3 per second) by the shared flash counter; with Reduce
  Flashing the glow intensity is half and the shared flash limit pass runs; with Reduce Motion two frames at different
  frame indices are byte-equal.
- **SC-R03G0705-007**: The look-table digest is equal on 3 of 3 platforms (host, iOS 27.2, iOS 26.5); at least 6
  invalid look settings are refused with `r3-g07.look`; a forced shader failure draws the flat fallback; 0 leaked GPU
  objects after release; 0 changes to the play fingerprint; the shared height ramp passes its own VisualCore tests and
  Ripple Clockwork's scene digests and lit stills keep their values after adopting it.
- **SC-R03G0705-008**: 5 lit stills per runtime are stored with their SHA-256 and differ between the runtimes by at
  most 2/255 per channel; the lit frame's GPU cost is measured on devices only, never claimed from the simulator.

## Replay, invalid actions, UI and limits

- **Replay**: a replay gives the setting per step; each frame is recompiled and drawn with the same look and the beat
  of its frame index, so a replay looks the same; nothing depends on wall-clock time.
- **Invalid action**: refused by the rule kernel (R03-G07-01); the frame shows the unchanged state.
- **UI**: no controls; the quality tier comes from the governor (or a fixed tier in tests).
- **Limits**: glow intensity ≤ 1.5; beat period 60 … 720 frames; ripple plus rhythm amplitude ≤ 0.8 of the sheet
  gain; rising gain ≤ 4; at most 17 crowns, 8 lid slabs, 4 emitters (at most 5 mode beads and 3 level beads each)
  and 12 pump tiles; glow targets within the shared effect quota; four tiers; one part code per vertex of the coded
  copies (at most the scene's vertex budget of R03-G07-04).
- **Memory**: beside the R03-G07-04 meshes, at a 1,290 × 2,796 px view a frame holds the effect scene target (about
  14 MB), an owned colour and depth target (about 29 MB), the sheet's ramped copy and the coded copies of the crowns,
  lids, emitter and pump meshes (under 1.5 MB for the largest level) and, at tier 0, two half-size blur targets (about
  14 MB). All are released on a memory warning.
- **Determinism**: the look, shading, height glow, states, backdrop and governor use no time, randomness or noise; the
  beat is the only animation input.
- **Accessibility**: Reduce Flashing halves the glow and adds the flash limit; Reduce Motion holds the beat; emitter
  kinds and bead signs stay distinguishable without colour (stands, spheres and discs from R03-G07-04), and crown state
  is shown by brightness as well as hue. Touch, focus and spoken descriptions belong to R03-G07-06 and R03-G07-07.
- **Portability**: GLSL ES 3.0 through the shared expansion; no extension beyond those R03-F02 proved on both runtimes.
- **Originality and licensing**: shaders and look are written in code from the shared library; no asset, texture,
  font or third-party shader.
- **Paid content, privacy, no ads**: no network, purchase, tracking or advertising code.

## Counterexamples (real cases the look must catch)

1. A sheet coloured with one flat colour hides its heights; the player cannot see which ring stands too high or too
   low for its crown. The height glow follows the exact ring heights.
2. A crown that glows before its height lies in its window lies to the player; crown emission is gated by
   `judge(...).crowns[c].passed` and unpassed crowns are capped below the glow's soft start; the sheet blazes only when
   `rises`.
3. A ripple driven by wall-clock time makes a replay and a still differ run to run; the beat comes from the frame index
   and Reduce Motion stills must be byte-equal.

## Impossible states

A tier outside 0 … 3; a glow intensity above 1.5; a beat period outside 60 … 720; a glowing crown the core says fails;
a clear lid the core says is touched; a blazing sheet while the core says it does not rise; a part code outside the
counts of its part; a lit frame that changes the play fingerprint; a look digest that differs between platforms; a GPU
object kept after release.

## Rejection as a duplicate

This feature is rejected if it duplicates R03-F05 surface functions, the R02-F07 emissive pass or the flash limit, the
R03-G02-05 shared lighting or governor, the R03-G03-05 glow setting or lit part drawing, the R03-G04-05 look encoding
or travelling-wave gain, the R03-G05-05 radial gradient or flash counter, the R03-G06-05 part code or glass shading, or
the R03-G06-06 lit drawing lifecycle, effect slot or still probes; or if it puts the height ramp (or any piece a
second game would copy) into the Bessel Fountain targets instead of VisualCore while Ripple Clockwork keeps its own. A
new shared piece goes to VisualCore with a CPU twin where it has GLSL, `///` docs, tests, an API baseline update and
the reference regression.

## Exit gates

Host tests of the look table, twin, height glow, part codes and states; VisualCore tests of the shared height ramp and
the public API baseline; Ripple Clockwork's scene digests and lit stills after adoption; parity, stills, safety,
fallback and leak tests on iOS 27.2 and 26.5; CI command locally; the reference regression in two chunks; docs check;
script tests; converge clean; seal and record.

## Proposed files (not yet built)

- `Packages/ExperiencesRound03/BesselFountain/Scene/BesselFountainLook.swift` — look settings, table, digest, refusals.
- `Packages/ExperiencesRound03/BesselFountain/Scene/FountainShading.swift` — the CPU twin of the part classes and the
  backdrop.
- `Packages/ExperiencesRound03/BesselFountain/Scene/FountainPartCodes.swift` — height glow inputs, states and part
  codes.
- `Packages/ExperiencesRound03/BesselFountain/SceneTests/BesselFountainLookTests.swift` — host tests.
- `Packages/ExperiencesRound03/BesselFountain/Experience/BesselFountainShaders.swift` — the GLSL sources.
- `Packages/ExperiencesRound03/BesselFountain/Experience/BesselFountainLitDrawing.swift` — lit drawing, backdrop and
  glow.
- `Packages/ExperiencesRound03/BesselFountain/ExperienceTests/BesselFountainLookParityTests.swift` and
  `BesselFountainLitStillTests.swift` — simulator parity, stills, safety, fallback and leaks.
- VisualCore (shared): the height ramp in VisualCoreScenes with tests and a README entry; Ripple Clockwork's sheet
  switched to it.

## Assumptions

- Colour roles of R03-G07-04 stay for the flat fallback; the lit drawing replaces them with lit water, metal, glass,
  crown, bead and pump shading.
- The shared emissive pass and flash limit are sufficient; no new post-processing pass is needed. The backdrop is drawn
  in the scene pass, before the parts, not as post-processing.
- Frame budget for the governor: 16.7 ms (60 frames per second); device thresholds are confirmed in the device
  campaign.
- The beat's frame index comes from the presenter (R03-G07-06/07); this feature takes it as an input.
- Stills are simulator evidence only; device appearance and performance wait for the device campaign.
