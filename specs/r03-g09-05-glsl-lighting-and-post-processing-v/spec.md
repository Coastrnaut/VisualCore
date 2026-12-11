# Feature Specification: R03-G09-05 — Polar Waveglass: GLSL lighting and post-processing visual signature

**Feature Branch**: `r03-g09-05-glsl-lighting-and-post-processing-v` (spec directory only; work on `main`)

**Created**: 2026-12-11

**Status**: Draft

**Ledger gate**: R03-G09-05 (migration ledger, game feature of experience R03-G09) · FR-R03G0905-###,
SC-R03G0905-###, T-R03G0905-###

**Input**: the archived R03-G09-05 `/speckit-specify` prompt (round3.md line 10000) with the canonical overrides of
the invocation. Product intent: "Tune radial and angular wave modes to turn a disk into an iris pattern." Feature
contract: "Implement original GLSL ES shader pipeline, real renderer hero scenes, safe bloom, adaptive visual quality."
Hero art: brilliant glasslike polar waves bloom into petal geometry; analytic oscillators, Fourier curve meshes,
interference heightfields and emissive colour. Math basis: u(t) = Σ A_i sin(ω_i t + φ_i) with quantized ratios and
phases; in this game the rim radius at spoke j is r(j) = base + Σ over lenses of amplitude · C[(petals · j − twist)
mod 24], C the pinned 24-step cosine table of scale 16 (R03-G09-01), an exact integer at each of the 24 spokes.

Canonical overrides:

- **Packaging (ADR-0009).** This feature adds sources to the existing `PolarWaveglassScene` and
  `PolarWaveglassExperience` targets of `Packages/ExperiencesRound03` (experience R03-G09 only). It adds no app target,
  bundle identifier, scheme or store listing; the app does not link the experience before its integration gate
  X-R03-G09. The experience is premium; entitlement comes from the shared purchase controller, untouched here.
- **No new renderer.** Everything is drawn through the existing OpenGL ES → ANGLE → Metal path with the shared
  adapters: the keyed lit part drawing and its lifecycle in VisualCoreRendering, the shared GLSL library under
  `GLSL/vc/`, and the shared emissive post-processing pass with its flash limit inside the shared `EffectScene`.
- **Maximal reuse (owner ruling, 2026-12-03).** The base lighting, the glass and thin-film terms, the per-vertex part
  code, the travelling-wave gain, the radial backdrop, the look encoding, the frame-time governor, the checked glow
  setting, the keyed lit part drawing with its lifecycle and effect slot, the flash counter and the still probes are
  used as they are. A piece this game would otherwise write that a second game would copy is proposed as shared
  VisualCore API, decided by a copy check at plan; nothing game-specific moves.
- **Device-only items:** frame time, thermal behaviour and the look on D1–D3 (after ImplementationLock-100).
  **Owner-only items:** none.
- **Prior completions (traceability, the last two):**
  - R03-G09-03 (pass 2026-12-11): the 100-level curriculum (pw-001 … pw-100, five bands of 20), a bundled resource with
    a pinned digest; each entry a level, its target setting, its witness moves, a palette name (moonglass, tidepool,
    nacre, aurora, ember) and three variety values (shimmer 0.6 … 1.0, bloom 0.8 … 1.2, ripple 0.85 … 1.15). No entry
    is `certifiedImpossible`; 79 entries have at least one shard; at most 4 lenses, 6 gates and 8 shards per entry.
  - R03-G09-04 (pass 2026-12-11): `PolarWaveglassSceneCompiler` (frame, disk, rim with crest beads, one part per lens,
    gates, shards when present; rim, lens, gate and shard records and the judgement text; five pinned scene digests;
    the rules-maximum and largest-curriculum budgets; the shared `MeshOutline.polar` outline) and the iOS
    `PolarWaveglassGeometryDrawing` (flat colour roles with depth through `PartMeshDrawing`, five GL stills per
    runtime, digests equal on the host, iOS 27.2 and iOS 26.5).
- **Shared features reused (never forked):** R03-G02-05 `LitShading`/`vc/lighting.glsl` and `FrameTimeGovernor`;
  R03-G03-05 `GlowSetting` and `LitPartDrawing`; R03-G04-05 `LookEncoding` and `TravellingWave`/`vc/wave.glsl`;
  R03-G05-05 `RadialGradient`/`vc/radial.glsl` and `FlashCounter`; R03-G06-05 the per-vertex part code
  (`VertexCode`, `vc/code.glsl`) and the glass shading (`GlassShading`, `vc/glass.glsl`, with its thin-film term);
  R03-G06-06 the lit drawing lifecycle (`LitDrawingLifecycle`), effect slot, backdrop frame and still probes;
  R03-F05 `vc_rimEmission` with its CPU twin `SurfaceShading`; R02-F07 emissive pass and `flashLimit`;
  `ShaderMeshRenderer`; `StillCapture`; `ProjectedCoverage`; the core's `PolarWaveglassRim` (`readout`, `judge`)
  through the snapshot's records.

## Clarifications

### Session 2026-12-11

Resolved autonomously (owner rule: no routine questions), recommended option first; rejected alternatives recorded.
Checked read-only against the shared and game API: `LitShading.base/specular(normal:toViewer:light:)`, `luminance`,
`capLuminance(_:cap:)`, `fitted` and `encode`; `GlassShading.facing`, `rim`, `film(cosTheta:thicknessNm:filmIndex:
…)`, `tint(white:colour:share:)` and `colour(tint:albedo:lit:specular:…)`; `VertexCode.coded(_:runs:scale:)` (scale
≤ 256) with `VertexCodeRun(count:code:)` and `code(uvx:scale:)`; `TravellingWave.gain(core:wave:length:rhythm:
position:…)`, `maxStep` and `reducedBeat`; `RadialGradient(inner:outer:radius:falloff:)`. The R03-G09-04 layouts
(verified from `PolarWaveglassSceneCompiler`): the rim part merges one closed tube along the outline, then one sphere
per crest in the record's ascending spoke order; the gates part one capsule per gate in gate order; the shards part
one extruded band per shard in shard order; a lens part merges the centre sphere or lock box, the pointer capsule,
`petals` petal marks, then `amplitude` amplitude marks; the reach is (base + 16 · Σ largest allowed amplitude) ÷ 64.
Camera, gesture, persistence and level-catalog questions belong to R03-G09-06 … 08 and R03-G09-03 and are not
applicable here.

- Q: How does a rim, gate, shard or lens vertex tell the shader which piece it belongs to? → A: by the R03-G09-04
  merge order and exact counts, in a coded copy through the shared `VertexCode` (run lengths taken from one piece
  built with the compiler's own call and detail row): rim code 0 tube, c + 1 for the bead of the c-th crest (scale
  16; at most 12), gates code g + 1 (scale 16; at most 12), shards code s + 1 (scale 32; at most 24), lens code 0
  centre or lock, 1 pointer, 2 petal marks, 3 amplitude marks (scale 8); frame and disk stay uncoded. Totals that do
  not match are the edge case "part codes cannot be built". Rejected: codes from vertex positions (a bead and the
  tube meet at the crest) and one part per bead or gate (up to 24 more draw calls).
- Q: How do the exact radii and the states reach the shader? → A: per rim and disk draw a uniform array of 24 floats
  `u_radii[j]` = r(j) (integers up to 511, exact in 32-bit floats) and `u_reach` = base + 16 · Σ largest allowed
  amplitude in radius units; the shader takes the angle θ = atan(y, x) of the world position, j = ⌊24 θ ÷ 2π⌋ and
  t = 24 θ ÷ 2π − j, and ρ = clamp(((1 − t) r(j) + t r(j + 1 mod 24)) ÷ reach, 0, 1), as the outline does; per draw
  `u_bead[12]` (0 held, 1 misplaced, 2 stray), `u_gate[12]` (1 holds) and `u_shard[24]` (1 crossed) and the solved
  flag. The CPU twin reads the same records. Rejected: the radius baked into uv.x (a second encoding, and a disk copy
  that changes with the look) and recomputing the rim from the dials on the GPU (shaders only portray truth).
- Q: Which parts glow, and in which colours? → A: the rim emits its palette's rim colour times rimBase + rimSpan · ρ
  times the shimmer gain, times `solvedGain` when solved (unsolved below the glow threshold); held beads emit gold
  (1.0, 0.80, 0.35) times `beadCore`; holding gates emit pale cyan (0.55, 0.95, 1.0) times `gateCore`; misplaced
  beads are dim amber capped at linear luminance 0.25; stray beads and crossed shards red (1.0, 0.20, 0.15) by
  `warnTint`, below the glow's soft start; gates that do not hold and the frame lit metal; uncrossed shards dark
  frosted glass; the disk glass through `GlassShading` with the film of ρ; lens centres and adjustable marks pale
  glass, locks and fixed marks lit metal, the pointer soft white times `pointerCore`. Only the solved rim, held beads
  and holding gates reach the glow. Rejected: glowing warnings (a crossed shard would bloom like a goal) and
  colour-only states (states also differ in brightness).
- Q: At which settings are the lit stills drawn? → A: the five curriculum levels (pw-001, pw-021, pw-041, pw-061,
  pw-081) at their target settings (every gate holds, no shard crossed, solved), tier 0, beat 0, 256 × 256, stored per
  runtime under `docs/apps/polar-waveglass/stills-lit/<runtime>/`, each runtime's PNGs within 2/255 per channel of
  the other's; the misplaced or stray bead check uses the first of the five whose start setting has such a bead, and
  the crossed-shard check the first curriculum entry, in curriculum order, whose start setting crosses a shard, both
  drawn but not stored (if none exists, that check runs in the CPU twin only and the reason is recorded). Rejected:
  start settings for the stored stills (the solved blaze would not show) and byte equality across runtimes (the
  blur's float rounding is not guaranteed equal).
- Q: What, if anything, moves to VisualCore? → A: nothing expected: the coding, film, wave, gradient, glow, look
  encoding and lit drawing pieces are shared already, and the rim glow by radius, the bead, gate and shard states and
  the palettes are Polar Waveglass's own; the linear polar interpolation of the radii is the shared `MeshOutline.polar`
  rule written as a GLSL function of this game's shader (its CPU twin calls the same arithmetic). The copy check at
  plan confirms it against the round-three look files; a piece a second game would copy goes to VisualCore with
  tests, an API baseline update and the reference regression. Rejected: lifting the rim glow (no other game has a
  polar rim) and a Polar Waveglass copy of any shared piece (owner ruling 2026-12-03).

## Product meaning

The look is what makes Polar Waveglass recognisable: a disk of dark glass floats in a deep night, and its edge is a
line of light shaped by the player's lenses. Where the rim reaches far out it burns brighter; where it dips in towards
the hub it glows softly, so the petal pattern the dials make reads as light itself. The glass of the disk carries a
thin-film shimmer whose colour follows the rim's exact radius at each angle, so the petals bloom across the disk in
interference bands. Each crest of the rim carries a bead: a bead that sits inside its gate's window shines gold, a
bead on a gate but outside its window stays a dim amber, and a stray crest that no gate wants is tinted a warning red.
Gates light up when they hold and stay dull metal otherwise; a shard band that the rim's sweep crosses turns red. A
slow shimmer runs around the rim, so the light reads as a travelling wave, not a lamp. When the iris is solved, the
whole rim blazes. This feature lights the meshes of R03-G09-04, adds the rim glow by radius, the disk film, the crest,
gate and shard states, the solved blaze, the shimmer, the backdrop and the glow, and keeps the picture safe (no
flashing) and affordable on every quality tier. The picture only portrays the truth: nothing in the shading changes
what the rules judge.

## User Scenarios & Testing *(mandatory)*

### User Story 1 - A lit iris of glass and light in a luminous night (Priority: P1)

The player sees the rim as emissive light whose brightness follows the exact rim radius, the disk as glass with a
film shimmer, lit metal frame, gates and locks, softly lit lenses, and behind them a radial backdrop that is brightest
under the disk's centre and fades to black at the frame's corners.

**Why this priority**: this is the hero art and the game's identity.

**Independent Test**: draw the five curriculum stills (pw-001, pw-021, pw-041, pw-061, pw-081) at their target
settings through the GL path at tier 0 and measure each part class's masked pixels (`ProjectedCoverage`); compare GPU
shading with its CPU twin on a parity grid.

**Acceptance Scenarios**:

1. **Given** a compiled scene at tier 0 and the target setting, **When** it is drawn lit, **Then** the mean luminance
   order is crest beads > rim > gates > disk > lenses (centres, pointers, adjustable marks) > metal (frame, locks, fixed
   marks) > backdrop, and a part facing away from the key light is still visible (ambient), never pure black.
2. **Given** a grid of normals, view directions, radii, angles, part codes and beats, **When** the GPU shading and its
   CPU twin are evaluated for each part class and for the backdrop, **Then** they agree within 2/255 per 8-bit channel.
3. **Given** two rim points with radii ρ1 < ρ2 (relative to the level's reach) and the same normal, view and shimmer
   gain, **When** they are shaded, **Then** the point at ρ2 is at least as bright as the point at ρ1 (the rim glow is
   monotone in the radius).

### User Story 2 - The rim and the disk show the exact polar wave (Priority: P1)

The rim's glow and the disk's film colour follow the exact integer radii the core computes, drawn between spokes by
the same linear rule as the outline; turning a dial changes the glow and the film where the radii change.

**Why this priority**: "tune radial and angular wave modes to turn a disk into an iris pattern" is the puzzle; the
shading must show the radii the rules compute.

**Independent Test**: on the host, derive the rim gain and the film thickness at every spoke for every curriculum
level at start and target settings and compare them with the look's functions of `readout(level, setting)` radii;
animate the beat and measure the shimmer's direction in the CPU twin.

**Acceptance Scenarios**:

1. **Given** a level and setting, **When** the rim gain at spoke j is derived, **Then** it is the look's gain of
   ρ = r(j) ÷ reach with r(j) the snapshot's rim record radius there, which equals the core's readout radius; between
   spokes j and j + 1 the radius used is (1 − t) r(j) + t r(j + 1) at the angle fraction t, as in the outline.
2. **Given** beats b and b + 1 below the period, **When** the shimmer gain is evaluated around the rim, **Then** its
   crest moves counter-clockwise (increasing spoke angle) by the shared travelling-wave rule.
3. **Given** a lit tier-0 still, **When** the masked rim pixels near the largest-radius spoke and near the
   smallest-radius spoke are averaged, **Then** the larger-radius region's mean luminance is above the other's.

### User Story 3 - Beads sit in gates, gates hold, shards warn, the iris blazes when solved (Priority: P1)

A crest bead shines gold when its spoke is a gate that holds, stays dim amber when its spoke is a gate whose window it
misses, and is tinted red (below the glow threshold) when it is a stray crest. A holding gate glows; a gate that does
not hold is dull metal. A shard band whose sweep the rim crosses turns red, below the glow threshold; an uncrossed
shard is dark frosted glass. When the setting solves the level, the whole rim blazes.

**Why this priority**: the gates and shards are the goal and the hazard; the player must see which crests are placed,
which gates hold, which shards are crossed, and when the iris is solved.

**Independent Test**: on the host, derive each bead's, gate's and shard's state and the solved state from the
snapshot's records for start and target settings of every curriculum level; in the target-setting stills (solved)
measure beads, gates and rim; in a start-setting still with a stray or misplaced crest or a crossed shard measure
that part.

**Acceptance Scenarios**:

1. **Given** a level and setting, **When** the states are derived, **Then** the bead of crest spoke c is held exactly
   when some gate record with spoke c has `holds`, misplaced exactly when some gate record with spoke c does not hold,
   and stray otherwise; gate g holds exactly when gate record g has `holds`; shard s is crossed exactly when shard
   record s is `crossed`; the iris is solved exactly when the judgement text is "solved"; the derivation reads the
   snapshot's records only (built from the core).
2. **Given** a held bead or a holding gate, **When** it is shaded, **Then** it carries an emissive band that reaches
   the glow; **given** a misplaced bead, **Then** it has no emission and its whole linear colour is capped at
   luminance 0.25; **given** a stray bead or a crossed shard, **Then** it is tinted red, emits nothing and stays below
   the glow's soft start; a gate that does not hold is lit metal.
3. **Given** a step that changes a bead's, a gate's or a shard's state or the solved state, **When** the next frame is
   drawn, **Then** the new states reach the shader as uniforms (the states alone rebuild no gates or shards mesh).

### User Story 4 - A travelling shimmer and a breathing glow, safely (Priority: P1)

A slow shimmer runs around the rim; bright parts get a soft halo, yet the glow never washes out the frame and never
flashes. Reduce Motion stops the shimmer; Reduce Flashing halves the glow.

**Why this priority**: the moving light and the glow are the signature; photosensitive safety is not optional.

**Independent Test**: draw the stills with and without the glow and compare the band just outside the held beads'
and the rim's silhouettes; animate the beat over one period and count flashes per region.

**Acceptance Scenarios**:

1. **Given** tier 0 and a solved setting, **When** the glow runs, **Then** the 4-px band outside the held beads' and
   the rim's silhouettes gains at least 0.02 mean linear luminance over the same frame without glow, and backdrop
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

**Why this priority**: the same app runs on every supported device; the visual regression (R03-G09-09) and the rules
depend on it.

**Independent Test**: a look digest pinned on the host and both simulators; one still per tier; the play fingerprint
before and after drawing; five lit PNGs per runtime with their SHA-256.

**Acceptance Scenarios**:

1. **Given** the look table, **When** tiers 0 … 3 are drawn, **Then** tier 0 has full shading, the shimmer, the disk
   film and glow; tier 3 has no glow, no shimmer and no film (the rim glow by radius, the bead, gate and shard states,
   the solved blaze and the backdrop stay).
2. **Given** the shared governor at tier t, **When** frames run over budget or recover, **Then** the presenter's tier
   follows the governor's level (shared rule, unchanged), and the look table's digest equals the pinned value on the
   host and both simulators.
3. **Given** the five curriculum levels at their target settings, beat 0, tier 0, **When** the still test runs with
   the write switch, **Then** five lit PNGs per runtime are stored with their SHA-256 under
   `docs/apps/polar-waveglass/stills-lit/`, and the play state's fingerprint is unchanged by drawing.

### Edge Cases

- A level without shards: no shards part; nothing warns from a band; the stills still glow from the rim, the beads
  and the holding gates.
- A rim radius above the level's reach or below zero cannot occur (the reach R bounds every setting, R03-G09-04); ρ is
  still clamped to 0 … 1 so no gain leaves its range and nothing divides by zero (the reach is at least 1/64).
- Two neighbouring spokes of equal radius (a plateau): neither is a crest (R03-G09-01); no bead is drawn there and the
  rim glow over the plateau is flat.
- A crest on a gate spoke at a radius outside the window: its bead is misplaced (dim amber), the gate does not hold.
- Two gates on one spoke cannot occur: gate spokes strictly increase in a valid level (R03-G09-01, "gateOrder"), so a
  crest spoke has at most one gate record.
- A fixed lens (a lock instead of a centre sphere, cubes instead of sphere marks): the lock and the cube marks are lit
  metal, the adjustable pieces pale glass, so fixed and adjustable stay distinguishable without colour.
- A setting at start where nothing holds: nothing blazes; the frame keeps its lit parts and backdrop.
- A normal of zero length must not produce NaN colour; the shared base terms guard it.
- A view-size change or context loss rebuilds programs, the GPU buffers of the coded mesh copies and glow targets (the
  coded copies themselves are CPU data and are kept); nothing partial is drawn.
- The glow targets exceed the effect memory quota at a very large view: the shared effect renderer refuses the graph,
  passes the scene through without glow and records the error; at the largest supported view (2,048 × 2,732 px) every
  tier's graph fits the default quota.
- A shader compile failure on a runtime: the drawing falls back to the flat `PolarWaveglassGeometryDrawing` of
  R03-G09-04 and records the reason; nothing crashes.
- No curriculum entry's start setting crosses a shard or leaves a stray crest: that state's check runs in the CPU twin
  only and the reason is recorded.
- The part codes cannot be built for a part (a vertex that no rule places): that part is drawn lit untinted, the reason
  is recorded, and every other part still draws lit.

## Requirements *(mandatory)*

### Functional Requirements

- **FR-R03G0905-001**: The parts MUST be lit with one directional key light, a hemisphere ambient term and a specular
  highlight, in linear light, in GLSL ES programs of the experience compiled through the shared shader path; the base
  terms MUST be the shared `LitShading`/`vc/lighting.glsl` (no game copy).
- **FR-R03G0905-002**: The rim tube MUST be shaded as emissive light in the level palette's rim colour times a gain that
  is a monotone function of ρ = r(θ) ÷ reach, with r(θ) the snapshot's exact rim radii interpolated linearly in angle
  between neighbouring spokes (the outline's rule) and passed as a uniform array of 24 values with the reach
  (clarification 2); the gain MUST be raised by the look's solved gain when the judgement is "solved" and, unsolved,
  MUST keep the rim below the glow threshold.
- **FR-R03G0905-003**: The shimmer MUST be the shared `TravellingWave` gain around the rim (position = the angle θ
  divided by 2π, counter-clockwise from spoke 0), from an integer beat (frame index modulo the beat period) and never
  from wall-clock time; Reduce Motion holds the beat at 0.
- **FR-R03G0905-004**: Bead states (held, misplaced, stray), gate states (holds or not), shard states (crossed or not)
  and the solved state MUST be derived from the snapshot's rim, gate and shard records and its judgement text only, and
  MUST reach the shader as uniforms (no mesh rebuild on a state change alone); the vertices of the c-th crest bead
  (ascending spoke) MUST carry the part code c + 1 and the tube the code 0, those of gate g the code g + 1 and those of
  shard s the code s + 1, following from the R03-G09-04 merge order and counts through the shared per-vertex part code
  (clarification 1).
- **FR-R03G0905-005**: Held beads and holding gates MUST add an emissive band whose peak luminance exceeds the glow
  threshold; misplaced beads MUST NOT emit and their whole linear colour is capped at luminance 0.25; stray beads and
  crossed shards MUST be tinted red, never emitting and staying below the glow's soft start; gates that do not hold are
  lit metal and uncrossed shards dark frosted glass (colours: clarification 3).
- **FR-R03G0905-006**: The disk MUST be glass through the shared glass shading with the shared thin-film term whose
  film thickness follows ρ at the point's angle (between a look minimum and maximum), so the petal pattern shows as
  film colour bands; lens centres and adjustable marks MUST be lit pale glass, locks, fixed marks and the frame lit
  metal, the pointer a soft emissive white below the glow's soft start; the lens codes follow the R03-G09-04 merge
  order (centre or lock, pointer, petal marks, amplitude marks).
- **FR-R03G0905-007**: The frame MUST be drawn over the shared radial gradient backdrop (`RadialGradient`,
  `vc_radialGradient`) centred on the projection of the disk's centre, brightest there with the inner colour of the
  level's palette (moonglass, tidepool, nacre, aurora, ember) and falling to its outer colour at the frame's corners,
  below 5 % luminance everywhere.
- **FR-R03G0905-008**: The shading MUST have a CPU twin evaluated from the same look settings; GPU and twin MUST agree
  within 2/255 per 8-bit channel on a parity grid for every part class and the backdrop on both simulator runtimes.
- **FR-R03G0905-009**: The frame MUST pass through the shared emissive pass configured from the tier's shared
  `GlowSetting`, with its Reduce Flashing rule (intensity halved, shared flash limit pass); no other post-processing is
  added. The curriculum entry's variety values MAY scale the look within its ranges (bloom the glow intensity,
  shimmer the shimmer amplitude, ripple the shimmer length) and the scaled values MUST stay inside the look's limits.
- **FR-R03G0905-010**: A look table MUST define tiers 0 … 3 (shading switches, film, shimmer and glow parameters,
  backdrop); the rim glow by radius, the palette colours, the states and the backdrop are the same on every tier;
  tier 3 has no glow, shimmer or film. The tier MUST come from the shared `FrameTimeGovernor` (unchanged), and the
  table MUST have a SHA-256 digest of a canonical encoding written with the shared `LookEncoding`, pinned in tests and
  equal on the host and both simulators.
- **FR-R03G0905-011**: Drawing MUST NOT change the play state (fingerprint unchanged) and MUST NOT feed back into the
  rules. GPU programs, coded mesh copies and glow targets MUST belong to the GL context that made them; they MUST be
  rebuilt after context loss or resize and released on a memory warning, with no leaked GPU objects, through the shared
  lit drawing and its lifecycle. A shader build failure MUST fall back to the flat drawing of R03-G09-04 and record the
  reason.
- **FR-R03G0905-012**: Invalid look settings (non-finite values, out-of-range glow, rim glow, shimmer, film, variety or
  backdrop parameters, a tier outside 0 … 3, a beat period outside its range, a palette colour outside 0 … 1) MUST be
  refused with reason code `r3-g09.look`; five lit stills per runtime MUST be drawn off screen through the GL path and
  stored as PNG evidence with their SHA-256; the photosensitive check MUST use the shared flash counter; any piece the
  copy check at plan finds a second game would copy MUST go to VisualCore (proposal: none expected).

### Input schema (proposal)

`WaveglassLook` per tier: `tier` (0 … 3), the shared `LitLight` (key direction, intensity, sky and ground ambient,
specular power and intensity), five palettes (moonglass, tidepool, nacre, aurora, ember), each a `rim` colour and a
backdrop `inner` colour (linear, each channel 0 … 1, inner ≤ 0.05), the rim glow `rimBase` (0 … 1), `rimSpan`
(0 … 2, the extra gain from ρ = 0 to 1) and `solvedGain` (1 … 4), `beadCore` and `gateCore` (emissive gains 0 … 4),
`warnTint` (0 … 1), `filmMin` and `filmMax` (nm, 100 … 800, min < max), `filmIndex` (1.0 … 2.5), `filmShare`
(0 … 1, 0 = no film), `pointerCore` (0 … 1, kept below the soft start), `shimmerLength` (0.05 … 1, of the turn),
`shimmerAmplitude` (0 … 0.5), `rhythmAmplitude` (0 … 0.3), `beatPeriod` (60 … 720 frames), the backdrop (the shared
`RadialGradient`: one `outer` linear colour, each channel 0 … 0.05, `radius` 0.1 … 2 of the frame's half-diagonal,
`falloff` 0.25 … 4), and the shared glow setting (nil for none, else threshold 0 … 16, knee 0 … 1, intensity
0 … 1.5, radius 1 … 16, quality 0 or 1). Drawing inputs (not look fields): the palette index and the three variety
values of the curriculum entry. Proposed tier values (tuned at implement and recorded in the implementation log):

| Tier | Film share | Shimmer (length, amplitude) | Rhythm | Glow (threshold, knee, intensity, radius, quality) |
|---|---|---|---|---|
| 0 | 0.60 | 0.30, 0.25 | 0.10 | 0.55, 0.5, 1.0, 8, half |
| 1 | 0.60 | 0.30, 0.25 | 0.10 | 0.55, 0.5, 0.9, 6, half |
| 2 | 0.40 | 0.30, 0.15 | 0.08 | 0.55, 0.5, 0.8, 4, quarter |
| 3 | 0 (none) | none (0) | 0.08 | none |

Beat period 480 frames on every tier (8 s at 60 frames per second); backdrop outer (0.002, 0.002, 0.006), radius 1,
falloff 1.5 on every tier; palette colours in the implementation log. With the variety values applied, the glow
intensity is at most 1.0 · 1.2 = 1.2 ≤ 1.5, the shimmer amplitude at most 0.25 and the shimmer length at most
0.30 · 1.15 = 0.345.

**Rim glow (proposal).** With ρ = clamp(r(θ) ÷ reach, 0, 1), the rim's gain is rimBase + rimSpan · ρ, times
`solvedGain` when the judgement is "solved"; the rim's emission is the palette's rim colour times that gain times the
shimmer gain. The film thickness of the disk at angle θ is filmMin + (filmMax − filmMin) · ρ.

**Part codes (proposal).** Rim part: code 0 for the tube, code c + 1 for the bead of the c-th crest in ascending spoke
order (scale 16; at most 12 beads); gates part: code g + 1 per gate post (scale 16; at most 12 gates); shards part:
code s + 1 per shard band (scale 32; at most 24 shards); lens part: code 0 centre or lock, 1 pointer, 2 petal marks,
3 amplitude marks (scale 8). Frame and disk are one class each and carry no code. Run lengths are the exact vertex
counts of one piece built with the compiler's own call and detail row; the decode is the shared one.

### Key Entities

- **WaveglassLook / WaveglassLookTable**: the look settings of one tier (above); the four tiers and their digest.
- **WaveglassPartCodes**: the coding rules of the rim, gates, shards and lens parts (runs by merge order and exact
  vertex counts).
- **WaveglassStateUniforms**: the 24 exact rim radii and the reach, per crest bead its state, per gate its holds flag,
  per shard its crossed flag, the solved flag, the palette index and the variety values (drawing inputs from the
  curriculum entry, not level fields).
- **WaveglassShading (CPU twin)**: the colour of a part class from the shared base terms plus its tint, film, glow and
  emission rules, and the backdrop colour.
- **PolarWaveglassLitDrawing** (iOS): draws a scene snapshot lit, with part codes, state uniforms, beat and backdrop,
  through the glow.

## Success Criteria *(mandatory)*

### Measurable Outcomes

- **SC-R03G0905-001**: GPU shading equals its CPU twin within 2/255 per channel over a 64 × 64 parity grid for each
  part class and the backdrop on 2 of 2 simulator runtimes.
- **SC-R03G0905-002**: In 5 of 5 tier-0 stills (target settings) the mean luminance of the lit frame before the glow
  pass decreases in the order crest beads, rim, gates, disk, lenses, frame, backdrop, and the rim near its
  largest-radius spoke is brighter than near its smallest-radius spoke wherever the two radii differ.
- **SC-R03G0905-003**: The rim gain and the film thickness equal the look's functions of the core's radii at 100 % of
  the 24 spokes over the 200 scenes of the curriculum (100 levels × start and target settings), and the part code of a
  vertex equals its bead, gate, shard or piece at 100 % of the coded vertices of those scenes.
- **SC-R03G0905-004**: Bead, gate, shard and solved states equal the snapshot's records and judgement in 100 % of the
  200 curriculum scenes; every gate holds, no shard is crossed, no crest is stray and the judgement is "solved" at
  every target setting; misplaced beads stay at luminance ≤ 0.25 and stray beads and crossed shards below the glow's
  soft start in the CPU twin over the parity grid.
- **SC-R03G0905-005**: In 5 of 5 tier-0 stills the glow raises the mean linear luminance of the 4-px band outside the
  held beads' and the rim's silhouettes by at least 0.02 over the same still without glow; backdrop pixels farther
  than 16 px from every part stay below 5 % luminance; at tier 3 the band is unchanged.
- **SC-R03G0905-006**: Over one beat period (480 frames at 128 × 128 px), no 8 × 8 region shows more than 3 flashes in
  any 60-frame window (WCAG 2.x general flash threshold, 3 per second) by the shared flash counter; with Reduce
  Flashing the glow intensity is half and the shared flash limit pass runs; with Reduce Motion two frames at different
  frame indices are byte-equal.
- **SC-R03G0905-007**: The look-table digest is equal on 3 of 3 platforms (host, iOS 27.2, iOS 26.5); at least 6
  invalid look settings are refused with `r3-g09.look`; a forced shader failure draws the flat fallback; 0 leaked GPU
  objects after release; 0 changes to the play fingerprint; the film colours at ρ = 0, 0.5 and 1 differ pairwise by at
  least 0.05 in linear colour in the CPU twin.
- **SC-R03G0905-008**: 5 lit stills per runtime are stored with their SHA-256 and differ between the runtimes by at
  most 2/255 per channel; the lit frame's GPU cost is measured on devices only, never claimed from the simulator.

## Replay, invalid actions, UI and limits

- **Replay**: a replay gives the setting per step; each frame is recompiled and drawn with the same look and the beat
  of its frame index, so a replay looks the same; nothing depends on wall-clock time.
- **Invalid action**: refused by the rule kernel (R03-G09-01); the frame shows the unchanged state.
- **UI**: no controls; the quality tier comes from the governor (or a fixed tier in tests).
- **Limits**: glow intensity ≤ 1.5 after the bloom variety; beat period 60 … 720 frames; shimmer plus rhythm amplitude
  ≤ 0.8 of the rim gain; solved gain ≤ 4; 24 spokes, at most 12 crest beads, 12 gates, 24 shards and 4 lenses; glow
  targets within the shared effect quota; four tiers; one part code per vertex of the coded copies (at most the
  scene's vertex budget of R03-G09-04).
- **Memory**: beside the R03-G09-04 meshes, at a 1,290 × 2,796 px view a frame holds the effect scene target (about
  14 MB), an owned colour and depth target (about 29 MB), the coded copies of the rim, gates, shards and lens meshes
  (under 1 MB for the rules maximum of 17,333 vertices at 32 bytes each) and, at tier 0, two half-size blur targets
  (about 14 MB). All are released on a memory warning.
- **Determinism**: the look, shading, rim glow, states, backdrop and governor use no time, randomness or noise; the
  beat is the only animation input.
- **Accessibility**: Reduce Flashing halves the glow and adds the flash limit; Reduce Motion holds the beat; bead state
  is shown by brightness as well as hue, gate state by emission as well as hue, fixed and adjustable dials by shape
  (R03-G09-04), the rim's radius by its position as well as its glow. Touch, focus and spoken descriptions belong to
  R03-G09-06 and R03-G09-07.
- **Portability**: GLSL ES 3.0 through the shared expansion; no extension beyond those R03-F02 proved on both runtimes;
  at most 24 + 12 + 12 + 24 = 72 float array uniforms (72 vectors at worst packing) for the states plus 19 look and
  state vectors, 91 per part program at most (implement round 1), inside the ES 3.0 minimum of 224 fragment uniform
  vectors.
- **Originality and licensing**: shaders and look are written in code from the shared library; no asset, texture,
  font or third-party shader.
- **Paid content, privacy, no ads**: no network, purchase, tracking or advertising code.

## Counterexamples (real cases the look must catch)

1. A rim drawn in one flat brightness hides the wave: the player cannot see which petal reaches far enough for a
   gate. The rim glow follows the exact radius r(θ) ÷ reach, interpolated as the outline is.
2. A bead that shines gold on a gate spoke while its radius is outside the window lies to the player; bead emission is
   gated by the gate record's `holds` flag, misplaced beads are capped below the glow's soft start, and the rim blazes
   only when the judgement is "solved".
3. A shimmer driven by wall-clock time makes a replay and a still differ run to run; the beat comes from the frame
   index and Reduce Motion stills must be byte-equal.

## Impossible states

A tier outside 0 … 3; a glow intensity above 1.5; a beat period outside 60 … 720; a gold bead whose gate does not
hold; a glowing gate the core says does not hold; a dark shard the core says is crossed; a blazing rim while the
judgement is not "solved"; a rim glow that does not follow the core's radii; a part code outside the counts of its
part; a lit frame that changes the play fingerprint; a look digest that differs between platforms; a GPU object kept
after release.

## Rejection as a duplicate

This feature is rejected if it duplicates R03-F05 surface functions, the R02-F07 emissive pass or the flash limit, the
R03-G02-05 shared lighting or governor, the R03-G03-05 glow setting or lit part drawing, the R03-G04-05 look encoding
or travelling-wave gain, the R03-G05-05 radial gradient or flash counter, the R03-G06-05 part code or glass and
thin-film shading, or the R03-G06-06 lit drawing lifecycle, effect slot or still probes; or if it puts a piece a second
game would copy into the Polar Waveglass targets instead of VisualCore. A new shared piece goes to VisualCore with a
CPU twin where it has GLSL, `///` docs, tests, an API baseline update and the reference regression.

## Exit gates

Host tests of the look table, twin, rim glow, film, part codes and states; parity, stills, safety, fallback and leak
tests on iOS 27.2 and 26.5; CI command locally; docs check; script tests; converge clean; seal and record. If the copy
check moves a piece to VisualCore: its VisualCore tests, the public API baseline and the reference regression in two
chunks.

## Proposed files (not yet built)

- `Packages/ExperiencesRound03/PolarWaveglass/Scene/PolarWaveglassLook.swift` — look settings, table, digest,
  refusals.
- `Packages/ExperiencesRound03/PolarWaveglass/Scene/WaveglassShading.swift` — the CPU twin of the part classes and the
  backdrop.
- `Packages/ExperiencesRound03/PolarWaveglass/Scene/WaveglassPartCodes.swift` — rim radii, states and part codes.
- `Packages/ExperiencesRound03/PolarWaveglass/SceneTests/PolarWaveglassLookTests.swift` — host tests.
- `Packages/ExperiencesRound03/PolarWaveglass/Experience/PolarWaveglassShaders.swift` — the GLSL sources.
- `Packages/ExperiencesRound03/PolarWaveglass/Experience/PolarWaveglassLitDrawing.swift` — lit drawing, backdrop and
  glow.
- `Packages/ExperiencesRound03/PolarWaveglass/ExperienceTests/PolarWaveglassLookParityTests.swift` and
  `PolarWaveglassLitStillTests.swift` — simulator parity, stills, safety, fallback and leaks.
- `docs/apps/polar-waveglass/stills-lit/ios27/` and `.../ios26/` — five lit PNGs each.

## Assumptions

- Colour roles of R03-G09-04 stay for the flat fallback; the lit drawing replaces them with lit glass, metal, rim,
  bead, gate, shard and lens shading.
- The shared emissive pass and flash limit are sufficient; no new post-processing pass is needed. The backdrop is drawn
  in the scene pass, before the parts, not as post-processing.
- Frame budget for the governor: 16.7 ms (60 frames per second); device thresholds are confirmed in the device
  campaign.
- The beat's frame index comes from the presenter (R03-G09-06/07); this feature takes it as an input.
- The level's palette name and variety values come from its curriculum entry; a level outside the curriculum uses
  moonglass and variety 1, 1, 1.
- Stills are simulator evidence only; device appearance and performance wait for the device campaign.
