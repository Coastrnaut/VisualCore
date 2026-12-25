# Feature Specification: R03-G10-05 — Standing Wave Garden: GLSL lighting and post-processing visual signature

**Feature Branch**: `r03-g10-05-glsl-lighting-and-post-processing-v` (spec directory only; work on `main`)

**Created**: 2026-12-25

**Status**: Draft

**Ledger gate**: R03-G10-05 (migration ledger, game feature of experience R03-G10) · FR-R03G1005-###,
SC-R03G1005-###, T-R03G1005-###

**Input**: the archived R03-G10-05 `/speckit-specify` prompt (round3.md line 11065) with the canonical overrides of
the invocation. Product intent: "Change boundary lengths so growing peaks lift tiny seeds into sockets." Feature
contract: "Implement original GLSL ES shader pipeline, real renderer hero scenes, safe bloom, adaptive visual quality."
Hero art: rippling 3D membrane meshes and glowing resonant crest lines; analytic oscillators, Fourier curve meshes,
interference heightfields and emissive colour. Math basis: u(t) = Σ A_i sin(ω_i t + φ_i) with quantized ratios and
phases; in this game a bed between walls a and e in mode m with amplitude A gives a seed at position X the height
A · S[(X − a) · 24 m ÷ (e − a) mod 48] when that index is whole (the pinned 48-step sine table of scale 16,
R03-G10-01), an exact integer of −64 … 64 height units; a seed on a wall stands at 0.

Canonical overrides:

- **Packaging (ADR-0009).** This feature adds sources to the existing `StandingWaveGardenScene` and
  `StandingWaveGardenExperience` targets of `Packages/ExperiencesRound03` (experience R03-G10 only). It adds no app
  target, bundle identifier, scheme or store listing; the app does not link the experience before its integration
  gate X-R03-G10. The experience is premium; entitlement comes from the shared purchase controller, untouched here.
- **No new renderer.** Everything is drawn through the existing OpenGL ES → ANGLE → Metal path with the shared
  adapters: the keyed lit part drawing and its lifecycle in VisualCoreRendering, the shared GLSL library under
  `GLSL/vc/`, and the shared emissive post-processing pass with its flash limit inside the shared `EffectScene`.
- **Maximal reuse (owner ruling, 2026-12-03).** The base lighting, the glass and thin-film terms, the per-vertex part
  code, the travelling-wave gain, the radial backdrop, the look encoding, the frame-time governor, the checked glow
  setting, the keyed lit part drawing with its lifecycle and effect slot, the flash counter and the still probes are
  used as they are. A piece this game would otherwise write that a second game would copy is shared VisualCore API,
  decided by the copy check at plan (research D0): the zero-filled uniform array (`UniformArrayPadding.padded`) and the
  variety-scaled glow (`GlowSetting.scaled`) move to VisualCore; nothing game-specific moves.
- **Device-only items:** frame time, thermal behaviour and the look on D1–D3 (after ImplementationLock-100).
  **Owner-only items:** none.
- **Prior completions (traceability, the last two):**
  - R03-G10-03 (pass 2026-12-25): the 100-level curriculum (swg-001 … swg-100, five bands of 20), a bundled resource
    with a pinned digest; each entry a level, its target setting, its witness moves, a palette name (meadow,
    tidewater, dusk, coral, frost; 21, 21, 18, 19, 21 entries) and three variety values (ripple 0.85 … 1.15, glow
    0.8 … 1.2, seedSize 0.9 … 1.1). No entry is `certifiedImpossible`; 24 entries have at least one thorn; at most
    4 walls, 5 beds, 8 seeds and 3 thorns per entry; widths up to 96 cells.
  - R03-G10-04 (pass 2026-12-25): `StandingWaveGardenSceneCompiler` (frame with end posts, ground line and wall marks;
    one membrane part per bed, a strip through the exact cell heights with its mode marks; one part per wall; the
    seeds part, a bead per seed with its rise; the sockets part; the thorns part when present; bed, wall, seed and
    thorn records and the judgement text; five pinned scene digests; the rules-maximum and largest-curriculum budgets;
    the shared `MinimumSpan.widened` and `Mesh.dialMark`) and the iOS `StandingWaveGardenGeometryDrawing` (flat colour
    roles with depth through `PartMeshDrawing`, five GL stills per runtime, digests equal on the host, iOS 27.2 and
    iOS 26.5).
- **Shared features reused (never forked):** R03-G02-05 `LitShading`/`vc/lighting.glsl` and `FrameTimeGovernor`;
  R03-G03-05 `GlowSetting` and `LitPartDrawing`; R03-G04-05 `LookEncoding` and `TravellingWave`/`vc/wave.glsl`;
  R03-G05-05 `RadialGradient`/`vc/radial.glsl` and `FlashCounter`; R03-G06-05 the per-vertex part code
  (`VertexCode`, `vc/code.glsl`) and the glass shading (`GlassShading`, `vc/glass.glsl`, with its thin-film term);
  R03-G06-06 the lit drawing lifecycle (`LitDrawingLifecycle`), effect slot, backdrop frame and still probes;
  R03-F05 `vc_rimEmission` with its CPU twin `SurfaceShading`; R02-F07 emissive pass and `flashLimit`;
  `ShaderMeshRenderer`; `StillCapture`; `ProjectedCoverage`; the core's `StandingWaveGardenField` (`readout`, `judge`)
  through the snapshot's records.

## Clarifications

### Session 2026-12-25

Resolved autonomously (owner rule: no routine questions), recommended option first; rejected alternatives recorded.
Checked read-only against the shared and game API: `VertexCode.coded(_:runs:scale:)` with `VertexCodeRun` and
`code(uvx:scale:)` (VisualCoreScenes); `GlassShading` and `LitShading` (VisualCoreShaderSource); `RadialGradient`
(VisualCoreParameters); `GlowSetting` (VisualCoreEffectsGraph); `LookEncoding` (VisualCoreMath); `FrameTimeGovernor`
(VisualCoreDiagnostics); `FlashCounter` (VisualCoreTestSupport); `LitPartDrawing` and `LitDrawingLifecycle`
(VisualCoreRendering, `LitPartRenderScene.swift`); `TravellingWave.gain(core:wave:length:rhythm:position:beat:period:)`
= core · (1 + wave · sin(2π · wavePhase) + rhythm · sin(2π · b ÷ P)) and `maxStep`, `reducedBeat`; Polar Waveglass's
`u_radii` array pattern in `PolarWaveglassShaders.swift`. The R03-G10-04 layouts (verified from
`StandingWaveGardenSceneCompiler`): a membrane part merges the strip through the bed's cell points, then `mode` mode
marks through `Mesh.dialMark`; a wall part is one capsule or one lock box; the seeds part merges per seed in level
order a bead sphere, then its rise capsule when h ≠ 0; the sockets part one capsule per seed in level order; the thorns
part one bevelled box per thorn in level order. Camera, gesture, persistence and level-catalog questions belong to
R03-G10-06 … 08 and R03-G10-03 and are not applicable here.

- Q: How does a seed, socket, thorn or membrane vertex tell the shader which piece it belongs to? → A: by the
  R03-G10-04 merge order and exact counts, in a coded copy through the shared `VertexCode` (run lengths taken from one
  piece built with the compiler's own call and detail row; a seed's run is its bead's count plus its rise's count, or
  the bead's alone when h = 0): seeds code s + 1 (scale 16), sockets code s + 1 (scale 16), thorns code t + 1 (scale
  16), membrane code 0 strip and 1 mode marks (scale 4), frame code 0 end posts and ground line and 1 wall marks
  (scale 4; the frame merges the adjustable walls' position marks, checked at plan); walls stay uncoded. Totals that
  do not match are the edge case "part codes cannot be built". Rejected: codes from vertex positions (a bead and its
  rise meet) and one part per seed (up to 24 more draw calls).
- Q: How do the exact heights and the states reach the shader? → A: per membrane draw a uniform array of at most 97
  floats `u_heights[k]` = profile[k] of the bed (integers −64 … 64, exact in 32-bit floats) and `u_left` = a; the
  shader takes X = 8 · x of the world position, k = clamp(⌊X − a⌋, 0, e − a − 1), t = X − a − k and
  η = clamp(|(1 − t) h(k) + t h(k + 1)| ÷ 64, 0, 1), so η equals the core's exact height at every cell point; per draw
  `u_placed[12]` (1 placed) for seeds and sockets, `u_snagged[12]` (1 snagged) for thorns and the solved flag. The CPU
  twin reads the same records and the same rule. Rejected: the height read from the vertex's y (the strip's tube ring
  is offset by its thickness) and recomputing the heights from the dials on the GPU (shaders only portray truth).
- Q: Which parts glow, and in which colours? → A: each membrane emits its palette's crest colour times crestBase +
  crestSpan · η · p (p the standing pulse), times `solvedGain` when solved (unsolved below the glow threshold); placed
  seeds emit gold (1.0, 0.80, 0.35) times `seedCore` times the seedSize variety; lit sockets emit pale green
  (0.55, 0.95, 0.70) times `socketCore`; seeds outside their sockets are dim amber capped at linear luminance 0.25;
  snagged thorns red (1.0, 0.20, 0.15) by `warnTint`, below the glow's soft start; dark sockets, end posts, locks,
  fixed marks and the frame lit metal; unswept thorns dark frosted glass; the membrane strips glass through
  `GlassShading` with the film of η; adjustable walls and mode marks pale glass; wall marks soft white times
  `markCore`. Only the solved membranes, placed seeds and lit sockets reach the glow. Rejected: glowing warnings (a
  snagged thorn would bloom like a goal) and colour-only states (states also differ in brightness).
- Q: At which settings are the lit stills drawn? → A: the five curriculum levels (swg-001, swg-021, swg-041, swg-061,
  swg-081) at their target settings (every seed placed, no thorn snagged, solved), tier 0, beat 0, 256 × 256, stored
  per runtime under `docs/apps/standing-wave-garden/stills-lit/<runtime>/`, each runtime's PNGs within 2/255 per
  channel of the other's; the seed-outside check uses the first of the five whose start setting has a seed outside its
  socket, and the snagged-thorn check the first curriculum entry, in curriculum order, whose start setting snags a
  thorn, both drawn but not stored (if none exists, that check runs in the CPU twin only and the reason is recorded).
  Rejected: start settings for the stored stills (the solved blaze would not show) and byte equality across runtimes
  (the blur's float rounding is not guaranteed equal).
- Q: What, if anything, moves to VisualCore? → A: nothing expected for the pulse: the standing pulse is the shared
  `TravellingWave.gain` with wave 0 and rhythm = pulseAmplitude (core · (1 + rhythm · sin(2π · b ÷ P)), the same
  factor at every position), and its GPU twin `vc_travellingGain`; the coding, film, gradient, glow, look encoding and
  lit drawing pieces are shared already, and the crest glow by height, the seed, socket and thorn states and the
  palettes are Standing Wave Garden's own. The copy check at plan confirms it against the round-three look files
  (including whether the look-table scaffolding that Polar Waveglass's look also writes is a lift candidate); a piece
  a second game would copy goes to VisualCore with tests, an API baseline update and the reference regression.
  Rejected: a new shared standing-wave gain (it equals the travelling gain at wave 0) and a Standing Wave Garden copy
  of any shared piece (owner ruling 2026-12-03).

## Product meaning

The look is what makes Standing Wave Garden recognisable: a garden of glass membranes is strung between dark metal
walls in a soft night, and every membrane rings in its mode. The crests and troughs of each membrane glow; the higher
a point stands from the ground line, the brighter its line of light, so the shape of the standing wave the player
sets reads as light itself. The membranes carry a thin-film sheen whose colour follows the exact height, so the
antinodes bloom in interference bands and the nodes stay calm. A slow pulse breathes through the crests in place, as
a standing wave does, never travelling along the bed. Each seed is a bead of light on a thin stem: a seed that rests
inside its socket shines gold and its socket lights up beneath it; a seed outside its socket stays a dim amber and its
socket stays dull. A thorn whose band the seed's stem sweeps through turns red. When the garden is solved, every
membrane blazes. This feature lights the meshes of R03-G10-04, adds the crest glow by height, the membrane film, the
seed, socket and thorn states, the solved blaze, the pulse, the backdrop and the glow, and keeps the picture safe (no
flashing) and affordable on every quality tier. The picture only portrays the truth: nothing in the shading changes
what the rules judge.

## User Scenarios & Testing *(mandatory)*

### User Story 1 - A lit garden of glass membranes in a soft night (Priority: P1)

The player sees each membrane as glass whose emissive crest lines follow the exact heights, lit metal walls, frame and
locks, softly lit mode marks, and behind them a radial backdrop that is brightest under the garden's centre and fades
to black at the frame's corners.

**Why this priority**: this is the hero art and the game's identity.

**Independent Test**: draw the five curriculum stills (swg-001, swg-021, swg-041, swg-061, swg-081) at their target
settings through the GL path at tier 0 and measure each part class's masked pixels (`ProjectedCoverage`); compare GPU
shading with its CPU twin on a parity grid.

**Acceptance Scenarios**:

1. **Given** a compiled scene at tier 0 and the target setting, **When** it is drawn lit, **Then** the mean luminance
   order is seeds > membranes > sockets > walls > frame > backdrop, and a part facing away from the key light is still
   visible (ambient), never pure black.
2. **Given** a grid of normals, view directions, heights, part codes and beats, **When** the GPU shading and its CPU
   twin are evaluated for each part class and for the backdrop, **Then** they agree within 2/255 per 8-bit channel.
3. **Given** two membrane points with |heights| η1 < η2 (relative to the garden's peak of 64 height units) and the
   same normal, view and pulse gain, **When** they are shaded, **Then** the point at η2 is at least as bright as the
   point at η1 (the crest glow is monotone in the absolute height).

### User Story 2 - The membranes show the exact standing wave (Priority: P1)

The crest glow and the film colour follow the exact integer heights the core computes at every cell, drawn between
cells by the same linear rule as the strip; moving a wall or changing a mode changes the glow and the film where the
heights change.

**Why this priority**: "change boundary lengths so growing peaks lift tiny seeds into sockets" is the puzzle; the
shading must show the heights the rules compute.

**Independent Test**: on the host, derive the crest gain and the film thickness at every cell of every bed for every
curriculum level at start and target settings and compare them with the look's functions of
`StandingWaveGardenField.profile(bed)` heights; animate the beat and check the pulse in the CPU twin.

**Acceptance Scenarios**:

1. **Given** a level and setting, **When** the crest gain at cell X of bed b is derived, **Then** it is the look's gain
   of η = |profile[X − a]| ÷ 64 with the profile of the snapshot's bed record b, which equals the core's height there;
   between cells X and X + 1 the height used is (1 − t) h(X) + t h(X + 1) at the position fraction t, as the strip's
   cell points are joined.
2. **Given** beats b and b + 1 below the period, **When** the pulse gain is evaluated along a bed, **Then** its value
   at every point changes in place by the same factor (a standing pulse: no crest moves along the bed), and at a node
   (height 0) the crest glow is the base value on every beat.
3. **Given** a lit tier-0 still, **When** the masked membrane pixels near a bed's largest |height| and near one of its
   walls are averaged, **Then** the antinode region's mean luminance is above the node region's.

### User Story 3 - Seeds rest in sockets, thorns warn, the garden blazes when solved (Priority: P1)

A seed bead shines gold when its height lies in its socket, and its socket post lights; a seed outside its socket is
a dim amber bead with a dull socket. A thorn band whose interval the seed's stem sweeps turns red, below the glow
threshold; an unswept thorn is dark frosted glass. When the setting solves the level, every membrane blazes.

**Why this priority**: the sockets and thorns are the goal and the hazard; the player must see which seeds are lifted
into place, which thorns are snagged, and when the garden is solved.

**Independent Test**: on the host, derive each seed's, socket's and thorn's state and the solved state from the
snapshot's records for start and target settings of every curriculum level; in the target-setting stills (solved)
measure seeds, sockets and membranes; in a start-setting still with a seed outside its socket or a snagged thorn
measure that part.

**Acceptance Scenarios**:

1. **Given** a level and setting, **When** the states are derived, **Then** seed s is placed exactly when seed record
   s has `inSocket`; socket s lights exactly when seed s is placed; thorn t is snagged exactly when thorn record t is
   `snagged`; the garden is solved exactly when the judgement text is "solved"; the derivation reads the snapshot's
   records only (built from the core).
2. **Given** a placed seed or a lit socket, **When** it is shaded, **Then** it carries an emissive band that reaches the
   glow; **given** a seed outside its socket, **Then** it has no emission and its whole linear colour is capped at
   luminance 0.25; **given** a snagged thorn, **Then** it is tinted red, emits nothing and stays below the glow's soft
   start; a dark socket is lit metal.
3. **Given** a step that changes a seed's, a socket's or a thorn's state or the solved state, **When** the next frame is
   drawn, **Then** the new states reach the shader as uniforms (the states alone rebuild no sockets or thorns mesh).

### User Story 4 - A breathing pulse and a soft glow, safely (Priority: P1)

A slow pulse breathes through the crests; bright parts get a soft halo, yet the glow never washes out the frame and
never flashes. Reduce Motion stops the pulse; Reduce Flashing halves the glow.

**Why this priority**: the moving light and the glow are the signature; photosensitive safety is not optional.

**Independent Test**: draw the stills with and without the glow and compare the band just outside the placed seeds'
and the membranes' silhouettes; animate the beat over one period and count flashes per region.

**Acceptance Scenarios**:

1. **Given** tier 0 and a solved setting, **When** the glow runs, **Then** the 4-px band outside the placed seeds' and
   the membranes' silhouettes gains at least 0.02 mean linear luminance over the same frame without glow, and backdrop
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

**Why this priority**: the same app runs on every supported device; the visual regression (R03-G10-09) and the rules
depend on it.

**Independent Test**: a look digest pinned on the host and both simulators; one still per tier; the play fingerprint
before and after drawing; five lit PNGs per runtime with their SHA-256.

**Acceptance Scenarios**:

1. **Given** the look table, **When** tiers 0 … 3 are drawn, **Then** tier 0 has full shading, the pulse, the
   membrane film and glow; tier 3 has no glow, no pulse and no film (the crest glow by height, the seed, socket and
   thorn states, the solved blaze and the backdrop stay).
2. **Given** the shared governor at tier t, **When** frames run over budget or recover, **Then** the presenter's tier
   follows the governor's level (shared rule, unchanged), and the look table's digest equals the pinned value on the
   host and both simulators.
3. **Given** the five curriculum levels at their target settings, beat 0, tier 0, **When** the still test runs with
   the write switch, **Then** five lit PNGs per runtime are stored with their SHA-256 under
   `docs/apps/standing-wave-garden/stills-lit/`, and the play state's fingerprint is unchanged by drawing.

### Edge Cases

- A level without thorns (76 of 100 entries): no thorns part; nothing warns from a band; the stills still glow from the
  membranes, the seeds and the lit sockets.
- A seed on a wall stands at height 0 with no stem (R03-G10-04 draws no rise for h = 0); it is placed only when its
  socket contains 0, and its state is still read from its record.
- A bed of mode m has nodes wherever the profile is 0; the crest glow there is the base value and the film the minimum
  thickness on every beat (the pulse scales only the height-driven part).
- A height above 64 or below −64 cannot occur (amplitude ≤ 4 times the table's scale 16, R03-G10-01); η is still
  clamped to 0 … 1 so no gain leaves its range.
- A membrane vertex lies off the cell points (the strip's tube ring at ±0.20 in z and ±0.02 in thickness): its η
  comes from its world x through the bed's height array (clarification 2), not from its y, so the ring's offset does
  not change the glow; at a cell point η is the exact height ÷ 64.
- A fixed wall (a lock instead of a capsule) and fixed mode marks (cubes instead of spheres): locks and cubes are lit
  metal, the adjustable pieces pale glass, so fixed and adjustable stay distinguishable without colour.
- A setting at start where nothing is placed: nothing blazes; the frame keeps its lit parts and backdrop.
- A normal of zero length must not produce NaN colour; the shared base terms guard it.
- A view-size change or context loss rebuilds programs, the GPU buffers of the coded mesh copies and glow targets (the
  coded copies themselves are CPU data and are kept); nothing partial is drawn.
- The glow targets exceed the effect memory quota at a very large view: the shared effect renderer refuses the graph,
  passes the scene through without glow and records the error; at the largest supported view (2,048 × 2,732 px) every
  tier's graph fits the default quota.
- A shader compile failure on a runtime: the drawing falls back to the flat `StandingWaveGardenGeometryDrawing` of
  R03-G10-04 and records the reason; nothing crashes.
- No curriculum entry's start setting snags a thorn: that state's check runs in the CPU twin only and the reason is
  recorded (measured at plan).
- The part codes cannot be built for a part (a vertex that no rule places): that part is drawn lit untinted, the reason
  is recorded, and every other part still draws lit.

## Requirements *(mandatory)*

### Functional Requirements

- **FR-R03G1005-001**: The parts MUST be lit with one directional key light, a hemisphere ambient term and a specular
  highlight, in linear light, in GLSL ES programs of the experience compiled through the shared shader path; the base
  terms MUST be the shared `LitShading`/`vc/lighting.glsl` (no game copy).
- **FR-R03G1005-002**: Each membrane strip MUST be shaded as glass with an emissive crest line in the level palette's
  crest colour times a gain that is a monotone function of η = |h| ÷ 64, with h the exact cell height of the
  snapshot's bed record (`StandingWaveGardenField.profile`) joined linearly between cells (the strip's rule) and
  passed as a uniform array of at most 97 values with the bed's left wall; the gain
  MUST be raised by the look's solved gain when the judgement is "solved" and, unsolved, MUST keep the membrane below
  the glow threshold.
- **FR-R03G1005-003**: The pulse MUST be a standing gain that scales the height-driven part of the crest glow in place
  (the same factor at every point of a bed on a given beat, no crest moving along a bed), from an integer beat (frame
  index modulo the beat period) and never from wall-clock time; Reduce Motion holds the beat at 0. It MUST be the
  shared `TravellingWave` gain with wave 0 (clarification 5), whose GPU twin is `vc_travellingGain`.
- **FR-R03G1005-004**: Seed states (placed or not), socket states (lit or not), thorn states (snagged or not) and the
  solved state MUST be derived from the snapshot's seed and thorn records and its judgement text only, and MUST reach
  the shader as uniforms (no mesh rebuild on a state change alone); the vertices of seed s's bead and stem MUST carry
  the part code s + 1, those of socket s the code s + 1 and those of thorn t the code t + 1, following from the
  R03-G10-04 merge order and counts through the shared per-vertex part code; a membrane part's strip carries code 0
  and its mode marks code 1.
- **FR-R03G1005-005**: Placed seeds and lit sockets MUST add an emissive band whose peak luminance exceeds the glow
  threshold; seeds outside their sockets MUST NOT emit and their whole linear colour is capped at luminance 0.25;
  snagged thorns MUST be tinted red, never emitting and staying below the glow's soft start; dark sockets are lit
  metal and unswept thorns dark frosted glass.
- **FR-R03G1005-006**: The membranes MUST be glass through the shared glass shading with the shared thin-film term
  whose film thickness follows η at the point (between a look minimum and maximum), so antinodes show as film colour
  bands; adjustable walls and mode marks MUST be lit pale glass, locks, fixed marks, end posts and the frame lit metal,
  the wall marks a soft emissive white below the glow's soft start.
- **FR-R03G1005-007**: The frame MUST be drawn over the shared radial gradient backdrop (`RadialGradient`,
  `vc_radialGradient`) centred on the projection of the garden's bounds centre, brightest there with the inner colour
  of the level's palette (meadow, tidewater, dusk, coral, frost) and falling to its outer colour at the frame's
  corners, below 5 % luminance everywhere.
- **FR-R03G1005-008**: The shading MUST have a CPU twin evaluated from the same look settings; GPU and twin MUST agree
  within 2/255 per 8-bit channel on a parity grid for every part class and the backdrop on both simulator runtimes.
- **FR-R03G1005-009**: The frame MUST pass through the shared emissive pass configured from the tier's shared
  `GlowSetting`, with its Reduce Flashing rule (intensity halved, shared flash limit pass); no other post-processing
  is added. The curriculum entry's variety values MAY scale the look within its ranges (glow the glow intensity,
  ripple the pulse amplitude, seedSize the seed bead's emissive core) and the scaled values MUST stay inside the
  look's limits.
- **FR-R03G1005-010**: A look table MUST define tiers 0 … 3 (shading switches, film, pulse and glow parameters,
  backdrop); the crest glow by height, the palette colours, the states and the backdrop are the same on every tier;
  tier 3 has no glow, pulse or film. The tier MUST come from the shared `FrameTimeGovernor` (unchanged), and the table
  MUST have a SHA-256 digest of a canonical encoding written with the shared `LookEncoding`, pinned in tests and equal
  on the host and both simulators.
- **FR-R03G1005-011**: Drawing MUST NOT change the play state (fingerprint unchanged) and MUST NOT feed back into the
  rules. GPU programs, coded mesh copies and glow targets MUST belong to the GL context that made them; they MUST be
  rebuilt after context loss or resize and released on a memory warning, with no leaked GPU objects, through the
  shared lit drawing and its lifecycle. A shader build failure MUST fall back to the flat drawing of R03-G10-04 and
  record the reason.
- **FR-R03G1005-012**: Invalid look settings (non-finite values, out-of-range glow, crest, pulse, film, variety or
  backdrop parameters, a tier outside 0 … 3, a beat period outside its range, a palette colour outside 0 … 1) MUST be
  refused with reason code `r3-g10.look`; five lit stills per runtime MUST be drawn off screen through the GL path and
  stored as PNG evidence with their SHA-256; the photosensitive check MUST use the shared flash counter; any piece the
  copy check at plan finds a second game would copy MUST go to VisualCore.

### Input schema (proposal)

`GardenLook` per tier: `tier` (0 … 3), the shared `LitLight` (key direction, intensity, sky and ground ambient,
specular power and intensity), five palettes (meadow, tidewater, dusk, coral, frost), each a `crest` colour and a
backdrop `inner` colour (linear, each channel 0 … 1, inner ≤ 0.05), the crest glow `crestBase` (0 … 1), `crestSpan`
(0 … 2, the extra gain from η = 0 to 1) and `solvedGain` (1 … 4), `seedCore` and `socketCore` (emissive gains
0 … 4), `warnTint` (0 … 1), `filmMin` and `filmMax` (nm, 100 … 800, min < max), `filmIndex` (1.0 … 2.5),
`filmShare` (0 … 1, 0 = no film), `markCore` (0 … 1, kept below the soft start), `pulseAmplitude` (0 … 0.5),
`beatPeriod` (60 … 720 frames), the backdrop (the shared `RadialGradient`: one `outer` linear colour, each channel
0 … 0.05, `radius` 0.1 … 2 of the frame's half-diagonal, `falloff` 0.25 … 4), and the shared glow setting (nil for
none, else threshold 0 … 16, knee 0 … 1, intensity 0 … 1.5, radius 1 … 16, quality 0 or 1). Drawing inputs (not look
fields): the palette index and the three variety values of the curriculum entry. Proposed tier values (tuned at
implement and recorded in the implementation log):

| Tier | Film share | Pulse amplitude | Glow (threshold, knee, intensity, radius, quality) |
|---|---|---|---|
| 0 | 0.60 | 0.25 | 0.55, 0.5, 1.0, 8, half |
| 1 | 0.60 | 0.25 | 0.55, 0.5, 0.9, 6, half |
| 2 | 0.40 | 0.15 | 0.55, 0.5, 0.8, 4, quarter |
| 3 | 0 (none) | none (0) | none |

Beat period 480 frames on every tier (8 s at 60 frames per second); backdrop outer (0.002, 0.002, 0.006), radius 1,
falloff 1.5 on every tier; palette colours in the implementation log. With the variety values applied, the glow
intensity is at most 1.0 · 1.2 = 1.2 ≤ 1.5, the pulse amplitude at most 0.25 · 1.15 = 0.2875 and the seed core at
most seedCore · 1.1.

**Crest glow (proposal).** With η = clamp(|h| ÷ 64, 0, 1), the membrane's gain is crestBase + crestSpan · η · p, with
p = `TravellingWave.gain(core: 1, wave: 0, length: 1, rhythm: pulseAmplitude, position: 0, beat:, period:
beatPeriod)` = 1 + pulseAmplitude · sin(2π · b ÷ beatPeriod) the standing pulse, times `solvedGain` when the
judgement is "solved"; the membrane's emission is the palette's crest colour times that gain. The film thickness at
the point is filmMin + (filmMax − filmMin) · η.

**Part codes (proposal).** Seeds part: code s + 1 for the bead and stem of seed s in level order (scale 16; at most 12
seeds by the rules); sockets part: code s + 1 per socket post (scale 16); thorns part: code t + 1 per thorn band
(scale 16; at most 12 thorns); membrane part: code 0 strip, 1 mode marks (scale 4); wall part: one class each, no
code. Frame part: code 0 end posts and ground line, 1 wall marks (scale 4). Run lengths are the exact vertex counts
of one piece built with the compiler's own call and detail row; the decode is the shared one.

### Key Entities

- **GardenLook / GardenLookTable**: the look settings of one tier (above); the four tiers and their digest.
- **GardenPartCodes**: the coding rules of the seeds, sockets, thorns and membrane parts (runs by merge order and exact
  vertex counts).
- **GardenStateUniforms**: per membrane its cell heights and left wall, per seed its placed flag (which also lights
  its socket), per thorn its snagged flag, the solved flag, the palette index and the variety values (drawing inputs
  from the curriculum entry, not level fields).
- **GardenShading (CPU twin)**: the colour of a part class from the shared base terms plus its tint, film, glow and
  emission rules, and the backdrop colour.
- **StandingWaveGardenLitDrawing** (iOS): draws a scene snapshot lit, with part codes, state uniforms, beat and
  backdrop, through the glow.

## Success Criteria *(mandatory)*

### Measurable Outcomes

- **SC-R03G1005-001**: GPU shading equals its CPU twin within 2/255 per channel over a 64 × 64 parity grid for each
  part class and the backdrop on 2 of 2 simulator runtimes.
- **SC-R03G1005-002**: In 5 of 5 tier-0 stills (target settings) the mean luminance of the lit frame before the glow
  pass decreases in the order seeds, then membranes and sockets (one tier, either first), walls, frame, backdrop, and
  each membrane near its largest |height| is brighter than near its walls wherever the two heights differ. (Amended at
  implement, 2026-12-25: a lit socket is a post of 13 … 35 pixels whose peak FR-R03G1005-005 holds above the glow
  threshold, so its mean is about 0.63 … 0.72; on the low-amplitude solved levels swg-021 and swg-041 the membranes'
  area mean stays 0.01 … 0.05 below it at every constant that keeps the probe's order, runs sim-27-b … sim-27-d.)
- **SC-R03G1005-003**: The crest gain and the film thickness equal the look's functions of the core's heights at 100 %
  of the cells over the 200 scenes of the curriculum (100 levels × start and target settings), and the part code of a
  vertex equals its seed, socket, thorn, membrane or frame piece at 100 % of the coded vertices of those scenes.
- **SC-R03G1005-004**: Seed, socket, thorn and solved states equal the snapshot's records and judgement in 100 % of the
  200 curriculum scenes; every seed is placed, no thorn is snagged and the judgement is "solved" at every target
  setting; seeds outside their sockets stay at luminance ≤ 0.25 and snagged thorns below the glow's soft start in the
  CPU twin over the parity grid.
- **SC-R03G1005-005**: In 5 of 5 tier-0 stills the glow raises the mean linear luminance of the 4-px band outside the
  placed seeds' and the membranes' silhouettes by at least 0.02 over the same still without glow; backdrop pixels
  farther than 16 px from every part stay below 5 % luminance; at tier 3 the band is unchanged.
- **SC-R03G1005-006**: Over one beat period (480 frames at 128 × 128 px), no 8 × 8 region shows more than 3 flashes in
  any 60-frame window (WCAG 2.x general flash threshold, 3 per second) by the shared flash counter; with Reduce
  Flashing the glow intensity is half and the shared flash limit pass runs; with Reduce Motion two frames at different
  frame indices are byte-equal.
- **SC-R03G1005-007**: The look-table digest is equal on 3 of 3 platforms (host, iOS 27.2, iOS 26.5); at least 6
  invalid look settings are refused with `r3-g10.look`; a forced shader failure draws the flat fallback; 0 leaked GPU
  objects after release; 0 changes to the play fingerprint; the film colours at η = 0, 0.5 and 1 differ pairwise by at
  least 0.05 in linear colour in the CPU twin.
- **SC-R03G1005-008**: 5 lit stills per runtime are stored with their SHA-256 and differ between the runtimes by at
  most 2/255 per channel; the lit frame's GPU cost is measured on devices only, never claimed from the simulator.

## Replay, invalid actions, UI and limits

- **Replay**: a replay gives the setting per step; each frame is recompiled and drawn with the same look and the beat
  of its frame index, so a replay looks the same; nothing depends on wall-clock time.
- **Invalid action**: refused by the rule kernel (R03-G10-01); the frame shows the unchanged state.
- **UI**: no controls; the quality tier comes from the governor (or a fixed tier in tests).
- **Limits**: glow intensity ≤ 1.5 after the glow variety; beat period 60 … 720 frames; pulse amplitude ≤ 0.5 after the
  ripple variety; solved gain ≤ 4; at most 5 beds, 4 walls, 12 seeds and 12 thorns by the rules; glow targets within
  the shared effect quota; four tiers; one part code per vertex of the coded copies (at most the scene's vertex budget
  of R03-G10-04).
- **Memory**: beside the R03-G10-04 meshes, at a 1,290 × 2,796 px view a frame holds the effect scene target (about
  14 MB), an owned colour and depth target (about 29 MB), the coded copies of the frame, seeds, sockets, thorns and
  membrane meshes (under 1 MB for the rules maximum of 22,459 vertices at 32 bytes each) and, at tier 0, two
  half-size blur targets (about 14 MB). All are released on a memory warning.
- **Determinism**: the look, shading, crest glow, states, backdrop and governor use no time, randomness or noise; the
  beat is the only animation input.
- **Accessibility**: Reduce Flashing halves the glow and adds the flash limit; Reduce Motion holds the beat; seed state
  is shown by brightness as well as hue, socket state by emission as well as hue, fixed and adjustable walls and modes
  by shape (R03-G10-04), a seed's height by its position as well as its glow. Touch, focus and spoken descriptions
  belong to R03-G10-06 and R03-G10-07.
- **Portability**: GLSL ES 3.0 through the shared expansion; no extension beyond those R03-F02 proved on both runtimes;
  at most 97 + 12 + 12 = 121 float array uniforms (121 vectors at worst packing) beyond the shared ones per draw,
  inside the ES 3.0 minimum of 224 fragment uniform vectors.
- **Originality and licensing**: shaders and look are written in code from the shared library; no asset, texture,
  font or third-party shader.
- **Paid content, privacy, no ads**: no network, purchase, tracking or advertising code.

## Counterexamples (real cases the look must catch)

1. A membrane drawn in one flat brightness hides the wave: in swg-001 (width 19, a wall at 5 or 6 between a mode-1 and
   a mode-2 bed, one seed at 7 with socket 22 … 26) the player cannot see whether the crest over cell 7 is high
   enough. The crest glow follows the exact height |h| ÷ 64 at every cell, joined as the strip is.
2. A seed that shines gold while its height is outside its socket lies to the player; seed emission is gated by the
   seed record's `inSocket` flag, seeds outside are capped below the glow's soft start, and the membranes blaze only
   when the judgement is "solved".
3. A pulse driven by wall-clock time, or one that travels along the bed, makes a replay and a still differ run to run
   and shows a travelling wave the rules do not have; the beat comes from the frame index, the pulse scales in place,
   and Reduce Motion stills must be byte-equal.

## Impossible states

A tier outside 0 … 3; a glow intensity above 1.5; a beat period outside 60 … 720; a gold seed whose height is outside
its socket; a lit socket whose seed is not placed; a dark thorn the core says is snagged; blazing membranes while the
judgement is not "solved"; a crest glow that does not follow the core's heights; a pulse that moves a crest along a
bed; a part code outside the counts of its part; a lit frame that changes the play fingerprint; a look digest that
differs between platforms; a GPU object kept after release.

## Rejection as a duplicate

This feature is rejected if it duplicates R03-F05 surface functions, the R02-F07 emissive pass or the flash limit, the
R03-G02-05 shared lighting or governor, the R03-G03-05 glow setting or lit part drawing, the R03-G04-05 look encoding
or travelling-wave gain, the R03-G05-05 radial gradient or flash counter, the R03-G06-05 part code or glass and
thin-film shading, or the R03-G06-06 lit drawing lifecycle, effect slot or still probes; or if it puts a piece a second
game would copy into the Standing Wave Garden targets instead of VisualCore. A new shared piece goes to VisualCore with
a CPU twin where it has GLSL, `///` docs, tests, an API baseline update and the reference regression.

## Exit gates

Host tests of the look table, twin, crest glow, film, part codes and states; parity, stills, safety, fallback and leak
tests on iOS 27.2 and 26.5; CI command locally; docs check; script tests; converge clean; seal and record. For the two
shared pieces of the copy check: their VisualCore tests, the public API baseline and the reference regression in two
chunks.

## Proposed files (not yet built)

- `Packages/ExperiencesRound03/StandingWaveGarden/Scene/StandingWaveGardenLook.swift` — look settings, table, digest,
  refusals.
- `Packages/ExperiencesRound03/StandingWaveGarden/Scene/GardenShading.swift` — the CPU twin of the part classes and the
  backdrop.
- `Packages/ExperiencesRound03/StandingWaveGarden/Scene/GardenPartCodes.swift` — heights, states and part codes.
- `Packages/ExperiencesRound03/StandingWaveGarden/SceneTests/StandingWaveGardenLookTests.swift` — host tests.
- `Packages/ExperiencesRound03/StandingWaveGarden/Experience/StandingWaveGardenShaders.swift` — the GLSL sources.
- `Packages/ExperiencesRound03/StandingWaveGarden/Experience/StandingWaveGardenLitDrawing.swift` — lit drawing,
  backdrop and glow.
- `Packages/ExperiencesRound03/StandingWaveGarden/ExperienceTests/StandingWaveGardenLookParityTests.swift` and
  `StandingWaveGardenLitStillTests.swift` — simulator parity, stills, safety, fallback and leaks.
- `docs/apps/standing-wave-garden/stills-lit/ios27/` and `.../ios26/` — five lit PNGs each.
- The two shared pieces of the copy check (research D0): `GlowSetting.scaled(by:softStartAbove:)` in
  `Packages/VisualCore/Sources/VisualCoreEffectsGraph/GlowSetting.swift` with `GlowSettingScaledTests.swift`, and
  `UniformArrayPadding.padded(_:count:)` in
  `Packages/VisualCore/Sources/VisualCoreShaderSource/UniformArrayPadding.swift` with `UniformArrayPaddingTests.swift`;
  the API baseline under `docs/api/`.

## Assumptions

- Colour roles of R03-G10-04 stay for the flat fallback; the lit drawing replaces them with lit glass, metal, crest,
  seed, socket, thorn and mark shading.
- The shared emissive pass and flash limit are sufficient; no new post-processing pass is needed. The backdrop is drawn
  in the scene pass, before the parts, not as post-processing.
- Frame budget for the governor: 16.7 ms (60 frames per second); device thresholds are confirmed in the device
  campaign.
- The beat's frame index comes from the presenter (R03-G10-06/07); this feature takes it as an input.
- The level's palette name and variety values come from its curriculum entry; a level outside the curriculum uses
  meadow and variety 1, 1, 1.
- Stills are simulator evidence only; device appearance and performance wait for the device campaign.
