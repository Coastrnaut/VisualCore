# Feature Specification: R03-G06-05 — Gradient Locksmith: GLSL lighting and post-processing visual signature

**Feature Branch**: `r03-g06-05-glsl-lighting-and-post-processing-v` (spec directory only; work on `main`)

**Created**: 2026-12-05

**Status**: Draft

**Ledger gate**: R03-G06-05 (migration ledger, game feature of experience R03-G06) · FR-R03G0605-###,
SC-R03G0605-###, T-R03G0605-###

**Input**: the archived R03-G06-05 `/speckit-specify` prompt (round3.md line 6805) with the canonical overrides of
the invocation. Product intent: "Rotate color wheels around a 3D lock until matching hues align." Feature contract:
"Implement original GLSL ES shader pipeline, real renderer hero scenes, safe bloom, adaptive visual quality." Hero
art: iridescent concentric tori and saturated light rings; GLSL hue transforms, procedural glass polygons, spline
light tubes and glow. Math basis: a discrete hue index h in Z_12 with the edge transfer h_next = (h + δ) mod 12.

Canonical overrides:

- **Packaging (ADR-0009).** This feature adds sources to the existing `GradientLocksmithScene` and
  `GradientLocksmithExperience` targets of `Packages/ExperiencesRound03` (experience R03-G06 only). It adds no app
  target, bundle identifier, scheme or store listing; the app does not link the experience before its integration gate
  X-R03-G06. The experience is premium; entitlement comes from the shared purchase controller, untouched here.
- **No new renderer.** Everything is drawn through the existing OpenGL ES → ANGLE → Metal path with the shared
  adapters: the keyed lit part drawing of VisualCoreRendering, the shared GLSL library (`vc/lighting.glsl`,
  `vc/surface.glsl`, `vc/hue.glsl`, `vc/wave.glsl`, `vc/radial.glsl`, `vc/color.glsl`, `vc/fit.glsl`), and the shared
  emissive post-processing pass with its flash limit inside the shared `EffectScene`.
- **Maximal reuse (owner ruling, 2026-12-03).** The base lighting (`LitShading`, `LitLight`, `vc/lighting.glsl`), the
  glass terms (`SurfaceShading.rimEmission` and `thinFilm` with `vc_rimEmission` and `vc_thinFilm`), the hue wheel
  (`HueWheel.z12` with `vc_hueWheel`), the travelling-wave gain (`TravellingWave` with `vc_travellingGain`), the
  radial backdrop (`RadialGradient` with `vc_radialGradient`), the look encoding (`LookEncoding`), the frame-time
  governor (`FrameTimeGovernor`), the checked glow setting (`GlowSetting`), the keyed lit part drawing
  (`LitPartDrawing`) and the flash counter (`FlashCounter`) are used as they are. One piece that Color Alchemy Spires
  holds privately and this game would copy is proposed as shared VisualCore API: the per-vertex part code carried in a
  mesh copy's uv.x (encode code ÷ N on the CPU, decode by rounding and clamping on the CPU and in GLSL), adopted by
  Color Alchemy Spires with its stills unchanged.
- **Device-only items:** frame time, thermal behaviour and the look on D1–D3 (after ImplementationLock-100).
  **Owner-only items:** none.
- **Prior completions (traceability, the last two):**
  - R03-G06-03 (pass 2026-12-05): the 100-level curriculum (bundled, pinned digest; each entry a level, its target
    offsets and its witness turns), on the shared `CurriculumDocument`.
  - R03-G06-04 (pass 2026-12-05): `GradientLocksmithSceneCompiler` (annular blocks per sector at the wheel's offset,
    handles on free wheels, teeth on geared wheels, belt bars, pegs, hub; the spoke hues per wheel part and the pin
    records; five pinned scene digests), the shared `SceneMeshBuild`, `MeshOutline.annularSector`, `Mesh.flatPrism`
    and `SceneRowPlan`, and the iOS `GradientLocksmithGeometryDrawing` (shared Lambert with depth, five GL stills per
    runtime, identical bytes on iOS 27.2 and 26.5).
- **Shared features reused (never forked):** R03-G02-05 `LitShading`/`vc/lighting.glsl` and `FrameTimeGovernor`;
  R03-G03-05 `GlowSetting` and `LitPartDrawing`; R03-G04-05 `LookEncoding` and `TravellingWave`/`vc/wave.glsl`;
  R03-G05-05 `RadialGradient`/`vc/radial.glsl` and `FlashCounter`; R03-F05 `vc_rimEmission` and `vc_thinFilm` with
  their CPU twin `SurfaceShading`; R02-F07 emissive pass and `flashLimit`; `HueWheel`/`vc/hue.glsl`;
  `ShaderMeshRenderer`; `StillCapture`; `ProjectedCoverage`; the core's `GradientLocksmithLock` (`shown`, `judge`,
  `LockJudgement.isOpen`).

## Clarifications

### Session 2026-12-05

Resolved autonomously (owner rule: no routine questions), recommended option first; rejected alternatives recorded.
Checked read-only against the shared and game API: `LitShading.base/specular(normal:toViewer:light:)`,
`luminance`, `capLuminance(_:cap:)`, `fitted` and `encode`, and `LitLight(keyLight:keyIntensity:ambientSky:…)` in
VisualCoreShaderSource; `SurfaceShading.rimEmission(normal:toViewer:power:intensity:)` and
`thinFilm(cosTheta:thicknessNm:filmIndex:)` (throwing `SurfaceShadingError`); `HueWheel.z12` with `linear(step:)` and
`uniforms`; `TravellingWave.gain(core:wave:length:rhythm:position:beat:period:)`, `maxStep` and `reducedBeat`;
`RadialGradient(inner:outer:radius:falloff:)` with `color(at:)` and `uniforms`; `LookEncoding.number/vector/line/
digest`; `GlowSetting(threshold:knee:intensity:radius:quality:softStartAbove:)`, `softStart`, `intensityCap` 1.5 and
`graph(reduceFlashing:)`; `FrameTimeGovernor(level:levelCount:budget:)`; `LitPartDrawing<Key>(label:programs:)` with
`LitProgramSource` and `LitPart(key:mesh:programClass:)`; `FlashCounter.flashes(_:swing:darker:)`,
`mostInWindow(_:window:swing:darker:)`, `regionMeans` and `linearLuminance`; Color Alchemy Spires'
`SpireDiscCodes.code(uvx:)` (round(uv.x · 8) clamped 0 … 7) and `SpireBeamShading.coded(_:cells:sides:)` (ring
vertices keep the arc fraction in uv.y; cap fans get uv.y 0 and 1). The R03-G06-04 layouts (verified from
`GradientLocksmithSceneCompiler`): a wheel part is `Mesh.merged` of S block prisms in sector order (sector j at spoke
(j + offset) mod S), then a handle sphere (free) or S tooth prisms (geared); the pins part merges one revolution peg per
pin in pin order, translated to the seam radius and the spoke angle; a belt part merges two capped two-point tubes
from the driver's mid radius to the geared wheel's; the hub is one sphere.

- Q: How does a wheel or pins vertex tell the shader which block or peg it belongs to? → A: by the merge order and
  the counts of R03-G06-04, on the CPU, in a copy whose uv.x is code ÷ 16 for wheels and code ÷ 64 for pins (exact in
  float; analysis A1): in a wheel part the first
  S runs of equal length (one block prism each; the run length is one block's exact vertex count, built once from the
  compiler's own outline call; research D3) get code spoke + 1 for spoke (j + offset) mod S, the rest (handle or
  teeth) code 0; in the pins part the P runs of one peg's exact vertex count get codes 1 … P. Totals that do not match
  are the edge case "part codes cannot be built". Rejected: codes from the vertex angle (a block's gap and the tooth
  wedges sit on the sector boundary only approximately; the order is exact) and one part per block (up to 72 more
  draw calls).
- Q: Which part of a peg glows, and in which colour? → A: the head ring: the vertices of the peg's profile at
  y ≥ 0.27 (head points 0.28, 0.34, 0.36; pegs stand on y = 0) emit in the hue-wheel colour of the held pin's `outer`
  hue; the stem is lit silver metal. An unheld pin's whole peg is tinted with its dim hue ((inner + δ) mod 12) and its
  linear colour capped at 0.25. The open hub emits warm white (1.0, 0.92, 0.75) times `hubCore`; a closed hub is lit
  silver metal. Rejected: glowing the whole peg (the stem in the seam would bloom over both rings) and a separate ring
  mesh (a change to R03-G06-04's geometry and digests).
- Q: How does the belt pulse know where a fragment lies along the bar? → A: from uv.y, the tube's arc fraction (0 at
  the driver end, 1 at the geared end) interpolated across the bar and evaluated per fragment; the belt's coded copy
  sets the first cap fan's uv.y to 0 and the second's to 1 (as Color Alchemy Spires does for its beams), and uv.x to
  code 0. The belt colour is warm amber (1.0, 0.70, 0.35) times the travelling gain, capped below the glow's soft
  start. Rejected: per-vertex gain (two rings per bar would smear the pulse) and a gain from the world position (the
  bar's direction differs per belt).
- Q: At which offsets are the lit stills drawn? → A: the five curriculum levels (gl-001, gl-021, gl-041, gl-061,
  gl-081) at their target offsets (every pin held, the lock open), tier 0, beat 0, 256 × 256, stored per runtime under
  `docs/apps/gradient-locksmith/stills-lit/<runtime>/`, each runtime's PNGs within 2/255 per channel of the other's;
  the dim checks use the first of the five whose start offsets leave a pin unheld, drawn but not stored. Rejected:
  start offsets for the stored stills (the open hub and held pegs would not show) and byte equality across runtimes
  (the blur's float rounding is not guaranteed equal).
- Q: What exactly moves to VisualCore, and does Color Alchemy Spires adopt it? → A: a shared vertex-code piece in
  VisualCoreScenes: a copy of a mesh whose uv.x carries one code per vertex as code ÷ N for runs of vertices, a
  decode round(uv.x · N) clamped to 0 … N − 1 (non-finite → 0), and the capped-tube arc fix (cap fans' uv.y to 0 and
  1); its GLSL twin decode (`vc_vertexCode`) in VisualCoreRendering's `GLSL/vc/`. Color Alchemy Spires forwards
  `SpireDiscCodes.code(uvx:)` and its beam cap fix to it on the CPU, proven by its host code tests and its lit stills'
  SHA-256 per runtime; its shader adopts the GLSL twin only if its lit stills keep their SHA-256 (else its inline
  expression, identical in arithmetic, stays and the reason is recorded). Rejected: a Gradient Locksmith copy (owner
  ruling 2026-12-03) and a new per-vertex stream (a change to the shared `Mesh` and `ShaderMeshRenderer`).

## Product meaning

The look is what makes Gradient Locksmith recognisable: a lock of concentric glass rings floats in a deep blue night
whose centre glows faintly, like light leaking from the lock's core. Every ring is a circle of glass blocks; each
block is tinted with the hue it shows at its spoke and shimmers with an iridescent thin-film sheen at its edges, so the
player sees the lock as rings of coloured lenses that turn. The pins between the rings are small pegs: a pin that
holds lights up as a saturated ring of light in the hue its outer wheel brings; a pin that does not hold stays a dim
peg showing faintly the hue its outer wheel must bring, so the player sees which pins are solved and what each one
still asks for. The belts that couple geared wheels are thin light tubes along which a slow pulse runs from the
driver to the follower, so the player sees which way the turn is passed on. When the lock opens, the hub at its centre
blazes with light. This feature lights the meshes of R03-G06-04, adds the glass shading, the per-sector hues, the
held-or-dim state of each pin, the belt pulse, the open hub, the radial backdrop and the glow, and keeps the picture
safe (no flashing) and affordable on every quality tier. The picture only portrays the truth: nothing in the shading
changes what the rules judge.

## User Scenarios & Testing *(mandatory)*

### User Story 1 - Lit glass rings in a luminous night (Priority: P1)

The player sees glass blocks tinted by their spoke's hue with an iridescent sheen at grazing angles, lit silver
handles and gold teeth, lit pegs, belts as faint light tubes, and behind them a radial backdrop that is brightest under
the lock's centre and fades to black at the frame's corners.

**Why this priority**: this is the hero art and the game's identity.

**Independent Test**: draw the five curriculum stills (gl-001, gl-021, gl-041, gl-061, gl-081) at their target
offsets through the GL path at tier 0 and measure each part class's masked pixels (`ProjectedCoverage`); compare GPU
shading with its CPU twin on a parity grid.

**Acceptance Scenarios**:

1. **Given** a compiled scene at tier 0 and the target offsets, **When** it is drawn lit, **Then** the mean luminance
   order is open hub > held peg > glass block > metal (handles and teeth) > backdrop, and a part facing away from the
   key light is still visible (ambient), never pure black.
2. **Given** a grid of normals, view directions, hue steps, part codes and beats, **When** the GPU shading and its CPU
   twin are evaluated for each part class and for the backdrop, **Then** they agree within 2/255 per 8-bit channel.
3. **Given** a glass block, **When** it is drawn, **Then** its rim (normal nearly perpendicular to the view) is
   brighter than its face-on centre and stays below the glow's soft start.

### User Story 2 - The rings show their hues where they stand (Priority: P1)

Each block is drawn in the hue the lock shows at its spoke for the current offsets; turning a free wheel turns its
blocks' colours with it, and its geared followers' colours follow.

**Why this priority**: "rotate color wheels until matching hues align" is the puzzle; the shading must show the hues
the rules compute.

**Independent Test**: on the host, derive every block's hue for every curriculum level at start and target offsets
and compare it with `GradientLocksmithLock.shown`; in the stills, compare each block's mean colour with the hue wheel.

**Acceptance Scenarios**:

1. **Given** a level and offsets, **When** the hue of the block at spoke p of wheel w is derived, **Then** it is
   `shown(level, offsets:, wheel: w, spoke: p)`, read from the core only.
2. **Given** a wheel vertex, **When** its part code is derived, **Then** a block vertex carries its spoke p (code
   p + 1) and a handle or tooth vertex carries the metal code; the code follows from the R03-G06-04 layout only.
3. **Given** a lit tier-0 still, **When** a block's masked pixels (at least 30) are averaged, **Then** the nearest of
   the 12 wheel colours to their mean chromaticity is that block's hue.

### User Story 3 - Held pins light up, the open lock blazes (Priority: P1)

A pin that holds glows as a ring of light in its outer hue; a pin that does not hold stays dim, below the glow
threshold, showing faintly the hue it asks for (inner + δ). When the lock is open, the hub glows; otherwise it is lit
metal.

**Why this priority**: the pins are the goal; the player must see which pins hold and when the lock opens.

**Independent Test**: on the host, derive each pin's state and colour and the hub's state from `judge` for start and
target offsets of every curriculum level; in the target-offset stills (lock open) measure pegs and hub; in a
start-offset still with an unheld pin measure that peg.

**Acceptance Scenarios**:

1. **Given** a level and offsets, **When** the pin states are derived, **Then** pin i is held exactly when
   `judge(level, offsets:).pins[i].holds`, its glow hue is that state's `outer` and its dim hue is
   (`inner` + δ_i) mod 12, and the hub is open exactly when `judge(level, offsets:).isOpen`; the derivation reads the
   core only.
2. **Given** a held pin, **When** its peg is shaded, **Then** its head carries an emissive ring that reaches the glow;
   **given** an unheld pin, **Then** it has no emission and its whole linear colour is capped at luminance 0.25.
3. **Given** a turn that changes a pin's state or the open state, **When** the next frame is drawn, **Then** the new
   states and hues reach the shader as uniforms (the states alone rebuild no mesh).

### User Story 4 - Pulsing belts and a breathing glow, safely (Priority: P1)

A slow pulse of light runs along each belt from its driver to its follower; bright parts get a soft halo, yet the glow
never washes out the frame and never flashes. Reduce Motion stops the pulse; Reduce Flashing halves the glow.

**Why this priority**: the moving light and the glow are the signature; photosensitive safety is not optional.

**Independent Test**: draw the stills with and without the glow and compare the band just outside the held pegs' and
the open hub's silhouettes; animate the beat over one period and count flashes per region.

**Acceptance Scenarios**:

1. **Given** tier 0 and an open lock, **When** the glow runs, **Then** the 4-px band outside the held pegs' and hub's
   silhouettes gains at least 0.02 mean linear luminance over the same frame without glow, and backdrop pixels farther
   than 16 px from every part stay below 5 % luminance.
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

**Why this priority**: the same app runs on every supported device; the visual regression (R03-G06-09) and the rules
depend on it.

**Independent Test**: a look digest pinned on the host and both simulators; one still per tier; the play fingerprint
before and after drawing; five lit PNGs per runtime with their SHA-256.

**Acceptance Scenarios**:

1. **Given** the look table, **When** tiers 0 … 3 are drawn, **Then** tier 0 has full shading, the thin-film sheen,
   the belt pulse and glow; tier 3 has no glow, no pulse and no thin-film sheen (the block hues, the pin states, the
   open hub's brightness and the backdrop stay); the hues are the same on every tier.
2. **Given** the shared governor at tier t, **When** frames run over budget or recover, **Then** the presenter's tier
   follows the governor's level (shared rule, unchanged), and the look table's digest equals the pinned value on the
   host and both simulators.
3. **Given** the five curriculum levels at their target offsets, beat 0, tier 0, **When** the still test runs with the
   write switch, **Then** five lit PNGs per runtime are stored with their SHA-256 under
   `docs/apps/gradient-locksmith/stills-lit/`, and the play state's fingerprint is unchanged by drawing.

### Edge Cases

- A lock with no geared wheel: no belts; nothing pulses; the stills still have glow from held pegs and the open hub.
- A pin whose δ is 11 (the largest step): its dim hue is (inner + 11) mod 12, one step below the inner hue; drawn
  like any other pin (the level format allows δ 1 … 11 only, so the dim hue never equals the inner hue).
- A lock of 3 sectors (the widest blocks): codes follow from the merge order and exact counts (clarification 1),
  never from a vertex angle or a centroid, so wide blocks are coded like narrow ones.
- A lock at start offsets where every pin fails: nothing glows; the frame keeps its lit parts and backdrop.
- A fixed wheel (wheel 0): its blocks are tinted and lit like any other; it has neither handle nor teeth.
- A normal of zero length must not produce NaN colour; the shared base terms guard it.
- A view-size change or context loss rebuilds programs, the GPU buffers of the coded mesh copies and glow targets
  (the coded copies themselves are CPU data and are kept); nothing partial is drawn.
- The glow targets exceed the effect memory quota at a very large view: the shared effect renderer refuses the graph,
  passes the scene through without glow and records the error; at the largest supported view (2,048 × 2,732 px) every
  tier's graph fits the default quota.
- A shader compile failure on a runtime: the drawing falls back to the Lambert `GradientLocksmithGeometryDrawing` of
  R03-G06-04 and records the reason; nothing crashes.
- The part codes cannot be built for a part (a vertex that no rule places): that part is drawn lit untinted, the
  reason is recorded, and every other part still draws lit.

## Requirements *(mandatory)*

### Functional Requirements

- **FR-R03G0605-001**: The parts MUST be lit with one directional key light, a hemisphere ambient term and a specular
  highlight, in linear light, in GLSL ES programs of the experience compiled through the shared shader path; the base
  terms MUST be the shared `LitShading`/`vc/lighting.glsl` (no game copy).
- **FR-R03G0605-002**: Glass blocks MUST be tinted with the hue-wheel colour of their spoke's shown hue (`HueWheel.z12`)
  and add the shared rim emission and, on tiers 0 … 2, the shared thin-film sheen at the grazing edges (so the face
  keeps its hue), both kept below the glow's soft start; handles MUST be lit silver and teeth lit gold metal, belts a
  faint warm light tube, none emitting above the glow's soft start.
- **FR-R03G0605-003**: Every block MUST be drawn in the hue the core shows at its spoke for the current offsets; the
  spoke of a wheel vertex MUST follow from the R03-G06-04 merge order and counts (clarification 1) and reach the
  shader as a per-vertex part code; the hues reach the shader as a uniform array of 12 hue steps per wheel part.
- **FR-R03G0605-004**: Pin state (held or dim), the pins' glow and dim hues and the open state MUST be derived from
  `GradientLocksmithLock.judge` only, and MUST reach the shader as uniforms (no mesh rebuild on a state or hue change
  alone); the peg of pin i MUST carry the part code i + 1.
- **FR-R03G0605-005**: Held pegs MUST add an emissive head ring whose peak luminance exceeds the glow threshold, and
  the open hub an emissive glow; belts MUST carry a travelling pulse from the shared `TravellingWave` gain (position =
  arc-length fraction along the bar from the driver end), from an integer beat (frame index modulo the beat period)
  and never from wall-clock time; Reduce Motion holds the beat at 0. Unheld pegs and a closed hub MUST NOT emit and
  their whole linear colour is capped at luminance 0.25; belts stay below the glow's soft start.
- **FR-R03G0605-006**: The frame MUST be drawn over the shared radial gradient backdrop (`RadialGradient`,
  `vc_radialGradient`) centred on the projection of the scene's bounds centre, brightest there and falling to its
  outer colour at the frame's corners, below 5 % luminance everywhere.
- **FR-R03G0605-007**: The shading MUST have a CPU twin evaluated from the same look settings; GPU and twin MUST agree
  within 2/255 per 8-bit channel on a parity grid for every part class and the backdrop on both simulator runtimes.
- **FR-R03G0605-008**: The frame MUST pass through the shared emissive pass configured from the tier's shared
  `GlowSetting`, with its Reduce Flashing rule (intensity halved, shared flash limit pass); no other post-processing is
  added.
- **FR-R03G0605-009**: A look table MUST define tiers 0 … 3 (shading switches, sheen, pulse and glow parameters,
  backdrop); hues and the backdrop are the same on every tier; tier 3 has no glow, pulse or sheen. The tier MUST come
  from the shared `FrameTimeGovernor` (unchanged), and the table MUST have a SHA-256 digest of a canonical encoding
  written with the shared `LookEncoding`, pinned in tests and equal on the host and both simulators.
- **FR-R03G0605-010**: Drawing MUST NOT change the play state (fingerprint unchanged) and MUST NOT feed back into the
  rules; block hues, pin states and the open state read the level and the offsets only.
- **FR-R03G0605-011**: GPU programs, coded mesh copies and glow targets MUST belong to the GL context that made them;
  they MUST be rebuilt after context loss or resize and released on a memory warning, with no leaked GPU objects,
  through the shared `LitPartDrawing`. A shader build failure MUST fall back to the Lambert drawing of R03-G06-04 and
  record the reason.
- **FR-R03G0605-012**: Invalid look settings (non-finite values, out-of-range glow, sheen, pulse or backdrop
  parameters, a tier outside 0 … 3, a beat period outside its range) MUST be refused with reason code `r3-g06.look`;
  five lit stills per runtime MUST be drawn off screen through the GL path and stored as PNG evidence with their
  SHA-256; the photosensitive check MUST use the shared flash counter; the per-vertex part code MUST be a shared
  VisualCore piece with a GLSL twin (proposal), adopted by Color Alchemy Spires with its lit stills unchanged.

### Input schema (proposal)

`LockLook` per tier: `tier` (0 … 3), the shared `LitLight` (key direction, intensity, sky and ground ambient,
specular power and intensity), `glassRimPower` (0.5 … 16) and `glassRimIntensity` (0 … 4) (shared ranges),
`glassTint` (0 … 1, the share of the block colour taken from its hue), `filmThickness` (100 … 1,000 nm),
`filmIndex` (1.2 … 2.0) and `filmStrength` (0 … 1, 0 = no sheen), `pegCore` and `hubCore` (emissive gains 0 … 4),
`beltCore` (0 … 1, kept below the soft start), `pulseLength` (0.05 … 1, of the bar's arc length), `pulseAmplitude`
(0 … 0.5 of the belt gain), `rhythmAmplitude` (0 … 0.3), `beatPeriod` (60 … 720 frames), the backdrop (the shared
`RadialGradient`: `inner` and `outer` linear colours, each channel 0 … 0.05, `radius` 0.1 … 2 of the frame's
half-diagonal, `falloff` 0.25 … 4), and the shared glow setting (nil for none, else threshold 0 … 16, knee 0 … 1,
intensity 0 … 1.5, radius 1 … 16, quality 0 or 1). Proposed tier values (tuned at implement and recorded in the
implementation log):

| Tier | Film strength | Pulse (length, amplitude) | Rhythm | Glow (threshold, knee, intensity, radius, quality) |
|---|---|---|---|---|
| 0 | 0.40 | 0.25, 0.30 | 0.10 | 0.55, 0.5, 1.0, 8, half |
| 1 | 0.40 | 0.25, 0.30 | 0.10 | 0.55, 0.5, 0.9, 6, half |
| 2 | 0.25 | 0.25, 0.20 | 0.08 | 0.55, 0.5, 0.8, 4, quarter |
| 3 | 0 (none) | none (0) | 0.08 | none |

Beat period 480 frames on every tier (8 s at 60 frames per second); backdrop inner (0.020, 0.025, 0.050), outer
(0.003, 0.004, 0.010), radius 1, falloff 1.5 on every tier.

**Part codes (proposal).** A coded copy of a part's mesh keeps positions, normals, indices and uv.y and writes uv.x =
code ÷ 16 (exact in float). Wheel parts: code p + 1 for a vertex of the block at spoke p (1 … 12), code 0 for a handle
or tooth vertex (silver on a free wheel, gold on a geared wheel), by merge order and counts; wheel copies use uv.x =
code ÷ 16. Pins part: code i + 1 for a vertex of pin i's peg (the level format allows 60 pins, the curriculum at most
10), written as code ÷ 64; its head ring is y ≥ 0.27. Belt (uv.y the arc fraction, caps 0 and 1), hub: no code. The
decode is round(uv.x · N) clamped to 0 … N − 1 with N 16 or 64.

**Pulse and rhythm (proposal).** With s the arc-length fraction from the driver end, b the beat and P the period,
the belt gain is the shared `TravellingWave.gain(core: beltCore, wave: pulseAmplitude, length: pulseLength, rhythm:
rhythmAmplitude, position: s, beat: b, period: P)`; its largest change per frame is the shared
`TravellingWave.maxStep`.

**Backdrop (proposal).** With q the pixel's distance from the projected lock centre divided by the frame's
half-diagonal, colour = the shared `RadialGradient.color(at: q)`.

### Key Entities

- **LockLook / LockLookTable**: the look settings of one tier (above); the four tiers and their digest.
- **Shared vertex code** (VisualCore, proposal): a mesh copy carrying one small integer per vertex in uv.x (code ÷ N)
  for runs of vertices, the CPU decode and its GLSL twin, and the capped-tube arc fix (clarification 5); usable by
  every game that shades parts of one merged mesh differently.
- **LockPartCodes**: the coding rules of the wheel and pins parts (runs by merge order and the exact vertex counts of
  one block or one peg; clarification 1).
- **LockPinUniforms**: per pin its held flag, glow hue (outer) and dim hue (inner + δ); the open flag; per wheel part
  its 12 spoke hues.
- **LockShading (CPU twin)**: the colour of a part class from the shared base terms plus its tint, sheen and emission
  rules, and the backdrop colour.
- **GradientLocksmithLitDrawing** (iOS): draws a scene snapshot lit, with part codes, hue and pin uniforms, beat and
  backdrop, through the glow.

## Success Criteria *(mandatory)*

### Measurable Outcomes

- **SC-R03G0605-001**: GPU shading equals its CPU twin within 2/255 per channel over a 64 × 64 parity grid for each
  part class and the backdrop on 2 of 2 simulator runtimes.
- **SC-R03G0605-002**: In 5 of 5 tier-0 stills (target offsets) the mean luminance of the lit frame before the glow
  pass decreases in the order open hub, held peg, glass block, metal, backdrop, and every block with at least 30
  masked pixels has its hue as the nearest wheel colour of its mean chromaticity.
- **SC-R03G0605-003**: Block hues equal `shown` at 100 % of (wheel, spoke) places over the 200 scenes of the
  curriculum (100 levels × start and target offsets), and the part code of a vertex equals its spoke (or metal, or
  peg) at 100 % of wheel and pins vertices of those scenes.
- **SC-R03G0605-004**: Pin states and the open state equal `judge` in 100 % of the 200 curriculum scenes; every pin is
  held and the lock is open at every target offsets state; unheld pegs and a closed hub stay at luminance ≤ 0.25 in the
  CPU twin over the parity grid.
- **SC-R03G0605-005**: In 5 of 5 tier-0 stills the glow raises the mean linear luminance of the 4-px band outside the
  held pegs' and hub's silhouettes by at least 0.02 over the same still without glow; backdrop pixels farther than
  16 px from every part stay below 5 % luminance; at tier 3 the band is unchanged.
- **SC-R03G0605-006**: Over one beat period (480 frames at 128 × 128 px), no 8 × 8 region shows more than 3 flashes in
  any 60-frame window (WCAG 2.x general flash threshold, 3 per second) by the shared flash counter; with Reduce
  Flashing the glow intensity is half and the shared flash limit pass runs; with Reduce Motion two frames at different
  frame indices are byte-equal.
- **SC-R03G0605-007**: The look-table digest is equal on 3 of 3 platforms (host, iOS 27.2, iOS 26.5); at least 6
  invalid look settings are refused with `r3-g06.look`; a forced shader failure draws the Lambert fallback; 0 leaked
  GPU objects after release; 0 changes to the play fingerprint; the shared part code passes its own VisualCore tests
  (round trip, decode clamping, GLSL twin parity) and Color Alchemy Spires' lit stills keep their SHA-256 after
  adopting it.
- **SC-R03G0605-008**: 5 lit stills per runtime are stored with their SHA-256 and differ between the runtimes by at
  most 2/255 per channel; the lit frame's GPU cost is measured on devices only, never claimed from the simulator.

## Replay, invalid actions, UI and limits

- **Replay**: a replay gives the offsets per step; each frame is recompiled and drawn with the same look and the beat
  of its frame index, so a replay looks the same; nothing depends on wall-clock time.
- **Invalid action**: refused by the rule kernel (R03-G06-01); the frame shows the unchanged state.
- **UI**: no controls; the quality tier comes from the governor (or a fixed tier in tests).
- **Limits**: glow intensity ≤ 1.5; beat period 60 … 720 frames; pulse plus rhythm amplitude ≤ 0.8 of the belt gain;
  at most 6 wheel parts of 12 spoke hues, 60 pins (curriculum 10) and 4 belts; codes 0 … 12 (wheels) and 0 … 60
  (pins); glow targets within the shared effect
  quota; four tiers; one part code per vertex of the wheel and pins copies (at most the scene's vertex budget of
  R03-G06-04).
- **Memory**: beside the R03-G06-04 meshes, at a 1,290 × 2,796 px view a frame holds the effect scene target (about
  14 MB), an owned colour and depth target (about 29 MB), the coded copies of the wheel and pins meshes (under 0.8 MB
  for the largest lock) and, at tier 0, two half-size blur targets (about 14 MB). All are released on a memory
  warning.
- **Determinism**: the look, shading, block hues, pin states, backdrop and governor use no time, randomness or noise;
  the beat is the only animation input.
- **Accessibility**: Reduce Flashing halves the glow and adds the flash limit; Reduce Motion holds the beat; wheel
  kinds stay distinguishable without colour (heights, handles and teeth from R03-G06-04), and pin state is shown by
  brightness as well as hue. Touch, focus and spoken descriptions belong to R03-G06-06 and R03-G06-07.
- **Portability**: GLSL ES 3.0 through the shared expansion; no extension beyond those R03-F02 proved on both runtimes.
- **Originality and licensing**: shaders and look are written in code from the shared library; no asset, texture,
  font or third-party shader.
- **Paid content, privacy, no ads**: no network, purchase, tracking or advertising code.

## Counterexamples (real cases the look must catch)

1. Colouring a whole ring with one hue hides the spoke hues the pins compare; the player cannot see which place
   breaks a pin. Each block carries its own spoke's shown hue, turning with the wheel.
2. A peg that glows before its pin holds lies to the player; peg emission is gated by `judge(...).pins[i].holds` and
   unheld pegs are capped below the glow's soft start; the hub glows only when `isOpen`.
3. A belt pulse driven by wall-clock time makes a replay and a still differ run to run; the beat comes from the frame
   index and Reduce Motion stills must be byte-equal.

## Impossible states

A tier outside 0 … 3; a glow intensity above 1.5; a beat period outside 60 … 720; a held peg for a pin the core says
fails; an open hub while the core says closed; a block hue outside 0 … 11 or different from `shown`; a part code
outside 0 … 12 (wheels) or 0 … 60 (pins); a lit frame that changes the play fingerprint; a look digest that differs
between platforms; a GPU
object kept after release.

## Rejection as a duplicate

This feature is rejected if it duplicates R03-F05 surface functions, the R02-F07 emissive pass or the flash limit, the
R03-G02-05 shared lighting or governor, the R03-G03-05 glow setting or lit part drawing, the R03-G04-05 look encoding
or travelling-wave gain, the R03-G05-05 radial gradient or flash counter, or the hue wheel; or if it puts a per-vertex
part code into the Gradient Locksmith targets instead of VisualCore while Color Alchemy Spires keeps its own. A new
shared piece goes to VisualCore with a CPU twin where it has GLSL, `///` docs, tests, an API baseline update and the
reference regression.

## Exit gates

Host tests of the look table, twin, block hues, part codes and pin states; VisualCore tests of the shared part code
and the public API baseline; parity, stills, safety, fallback and leak tests on iOS 27.2 and 26.5; Color Alchemy
Spires' lit stills after adoption; CI command locally; the reference regression in two chunks (VisualCore changes);
docs check; script tests; converge clean; seal and record.

## Proposed files (not yet built)

- VisualCore (shared): the per-vertex part code with its GLSL twin in VisualCoreRendering's `GLSL/vc/`; tests and
  README entries; Color Alchemy Spires' disc codes and spire program switched to it.
- `Packages/ExperiencesRound03/GradientLocksmith/Scene/GradientLocksmithLook.swift` — look settings, table, digest,
  refusals.
- `Packages/ExperiencesRound03/GradientLocksmith/Scene/LockShading.swift` — the CPU twin of the part classes and the
  backdrop.
- `Packages/ExperiencesRound03/GradientLocksmith/Scene/LockPartCodes.swift` — block hues, pin states and part codes.
- `Packages/ExperiencesRound03/GradientLocksmith/SceneTests/GradientLocksmithLookTests.swift` — host tests.
- `Packages/ExperiencesRound03/GradientLocksmith/Experience/GradientLocksmithShaders.swift` — the GLSL sources.
- `Packages/ExperiencesRound03/GradientLocksmith/Experience/GradientLocksmithLitDrawing.swift` — lit drawing,
  backdrop and glow.
- `Packages/ExperiencesRound03/GradientLocksmith/ExperienceTests/GradientLocksmithLookParityTests.swift` and
  `GradientLocksmithLitStillTests.swift` — simulator parity, stills, safety, fallback and leaks.

## Assumptions

- Colour roles of R03-G06-04 stay for the Lambert fallback; the lit drawing replaces them with lit glass, metal, pin
  and belt shading.
- The shared emissive pass and flash limit are sufficient; no new post-processing pass is needed. The backdrop is
  drawn in the scene pass, before the parts, not as post-processing.
- Conflicting unpinned seam places (two equal hues side by side) are shown by the clue features (R03-G06-06/07), not by
  this look.
- Frame budget for the governor: 16.7 ms (60 frames per second); device thresholds are confirmed in the device
  campaign.
- The beat's frame index comes from the presenter (R03-G06-06/07); this feature takes it as an input.
- Stills are simulator evidence only; device appearance and performance wait for the device campaign.
