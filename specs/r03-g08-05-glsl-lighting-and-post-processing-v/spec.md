# Feature Specification: R03-G08-05 — Phase Prism: GLSL lighting and post-processing visual signature

**Feature Branch**: `r03-g08-05-glsl-lighting-and-post-processing-v` (spec directory only; work on `main`)

**Created**: 2026-12-10

**Status**: Draft

**Ledger gate**: R03-G08-05 (migration ledger, game feature of experience R03-G08) · FR-R03G0805-###,
SC-R03G0805-###, T-R03G0805-###

**Input**: the archived R03-G08-05 `/speckit-specify` prompt (round3.md line 8935) with the canonical overrides of
the invocation. Product intent: "Route coherent light packets through wave-splitting chambers." Feature contract:
"Implement original GLSL ES shader pipeline, real renderer hero scenes, safe bloom, adaptive visual quality." Hero
art: interference beads light up along crystal facets; analytic oscillators, Fourier curve meshes, interference
heightfields and emissive colour. Math basis: u(t) = Σ A_i sin(ω_i t + φ_i) with quantized ratios and phases; in this
game a packet of harmonic h meets a chamber of arm a and dial d at the seen phase (h · a + d) mod 4, and its intensity
on the facet of layer k is an exact numerator n over 4^k (R03-G08-01).

Canonical overrides:

- **Packaging (ADR-0009).** This feature adds sources to the existing `PhasePrismScene` and `PhasePrismExperience`
  targets of `Packages/ExperiencesRound03` (experience R03-G08 only). It adds no app target, bundle identifier, scheme
  or store listing; the app does not link the experience before its integration gate X-R03-G08. The experience is
  premium; entitlement comes from the shared purchase controller, untouched here.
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
  - R03-G08-03 (pass 2026-12-10): the 100-level curriculum (pp-001 … pp-100, five bands of 20), a bundled resource
    with a pinned digest; each entry a level, its target setting, its witness moves and a palette name (quartz,
    citrine, amethyst, sapphire, opal). No entry is `certifiedImpossible`; 80 entries have at least one trap.
  - R03-G08-04 (pass 2026-12-10): `PhasePrismSceneCompiler` (frame, chambers with body, arm marks, hub or lock and
    dial pointer, sources with emitter, harmonic marks and collar, one light part per packet with one sphere per lit
    facet of radius 0.05 + 0.11 √n ÷ 2^k, the bead rings, the trap cages; chamber, light, ring and cage records and
    the judgement text; five pinned scene digests; the rules-maximum and largest-curriculum budgets) and the iOS
    `PhasePrismGeometryDrawing` (flat colour roles with depth through `PartMeshDrawing`, five GL stills per runtime,
    identical bytes on iOS 27.2 and 26.5).
- **Shared features reused (never forked):** R03-G02-05 `LitShading`/`vc/lighting.glsl` and `FrameTimeGovernor`;
  R03-G03-05 `GlowSetting` and `LitPartDrawing`; R03-G04-05 `LookEncoding` and `TravellingWave`/`vc/wave.glsl`;
  R03-G05-05 `RadialGradient`/`vc/radial.glsl` and `FlashCounter`; R03-G06-05 the per-vertex part code
  (`VertexCode`, `vc/code.glsl`) and the glass shading (`GlassShading`, `vc/glass.glsl`, with its thin-film term);
  R03-G06-06 the lit drawing lifecycle (`LitDrawingLifecycle`), effect slot, backdrop frame and still probes;
  R03-F05 `vc_rimEmission` with its CPU twin `SurfaceShading`; R02-F07 emissive pass and `flashLimit`;
  `ShaderMeshRenderer`; `StillCapture`; `ProjectedCoverage`; the core's `PhasePrismCrystal` (`seenPhase`, `readout`,
  `judge`) through the snapshot's records.

## Clarifications

### Session 2026-12-10

Resolved autonomously (owner rule: no routine questions), recommended option first; rejected alternatives recorded.
Checked read-only against the shared and game API: `LitShading.base/specular(normal:toViewer:light:)`, `luminance`,
`capLuminance(_:cap:)`, `fitted` and `encode`; `GlassShading.facing`, `rim`, `film(cosTheta:thicknessNm:filmIndex:
strength:)` (zero for strength ≤ 0), `tint(white:colour:share:)` and `colour(tint:albedo:lit:specular:…)`, twin of
`vc_glassColour`; `VertexCode.coded(_:runs:scale:)` (scale ≤ 256) with `VertexCodeRun(count:code:)` and
`code(uvx:scale:)`; `TravellingWave.gain(core:wave:length:rhythm:position:beat:period:)`, `maxStep` and
`reducedBeat`; `RadialGradient(inner:outer:radius:falloff:)`. The R03-G08-04 layouts (verified from
`PhasePrismSceneCompiler`): a chamber part merges its body box, then `arm` arm-mark spheres, then the hub sphere or
lock box, then the pointer capsule; a source part merges the emitter sphere, `harmonic` mark spheres, then the collar
band when the packet is adjustable; a light part merges one sphere per facet with n > 0, layers 1 … L outer, lanes
inner (every sphere of one detail row has 4s² + 1 vertices); the rings part one band per bead in packet then bead
order; the cages part four capsule bars per trap in trap order.

- Q: How does a light, ring, cage, chamber or source vertex tell the shader which piece it belongs to? → A: by the
  R03-G08-04 merge order and exact counts, in a coded copy through the shared `VertexCode` (run lengths taken from one
  piece built with the compiler's own call and detail row): light code f + 1 with f = (k − 1) · lanes + l for the
  sphere of facet (k, l) (scale 64; at most 48 facets; dark facets have no run), rings code r + 1 per ring (scale 32;
  at most 24), cages code t + 1 per trap's four bars (scale 16; at most 12), chamber code 0 body, 1 arm marks, 2 hub or
  lock, 3 pointer (scale 8), source code 0 emitter, 1 harmonic marks, 2 collar (scale 8). Totals that do not match are
  the edge case "part codes cannot be built". Rejected: codes from vertex positions (beads of neighbouring facets are
  close at coarse rows; the order is exact) and one part per bead (up to 144 more draw calls).
- Q: How do the exact facet intensities reach the shader? → A: per light draw a uniform array of 48 floats
  `u_intensity[f]` = n ÷ 4^k from the snapshot's light record (row-major, the record's own layout; 0 for a dark
  facet), indexed by the decoded facet code; numerators up to 4^8 = 65,536 and their quotient by a power of two are
  exact in 32-bit floats. The CPU twin reads the same record. Rejected: the intensity baked into uv.x (a second
  encoding beside the part code, and a light copy that changes when only the look changes) and recomputing the
  readout on the GPU (shaders only portray truth).
- Q: Which parts glow, and in which colours? → A: light beads emit their packet's colour (packet 0 cyan
  (0.25, 0.85, 1.0), 1 magenta (1.0, 0.35, 0.85), 2 amber (1.0, 0.70, 0.25)) times beadBase + beadSpan · √t times
  the shimmer gain, times `solvedGain` when solved; full rings emit gold (1.0, 0.80, 0.35) times `ringCore`, dim rings
  are dim gold capped at linear luminance 0.25; lit cages red (1.0, 0.20, 0.15) by `cageTint`, capped below the glow's
  soft start, dark cages lit silver metal; chamber bodies glass through `GlassShading` with the film of their dial
  (four look thicknesses), arm marks and hubs pale glass, locks and frame lit metal, the pointer soft white times
  `pointerCore`; sources' emitters their packet colour times `sourceCore`, marks and collar pale metal. Pointer,
  sources and unsolved beads stay below the soft start; only full rings and solved beads reach the glow. Rejected:
  glowing cages (a lit trap would bloom like a goal) and colour-only packet identity (packets already differ in depth).
- Q: At which settings are the lit stills drawn? → A: the five curriculum levels (pp-001, pp-021, pp-041, pp-061,
  pp-081) at their target settings (every ring full, no cage lit, solved), tier 0, beat 0, 256 × 256, stored per
  runtime under `docs/apps/phase-prism/stills-lit/<runtime>/`, each runtime's PNGs within 2/255 per channel of the
  other's; the dim-ring check uses the first of the five whose start setting leaves a ring dim, and the lit-cage check
  the first curriculum entry, in curriculum order, whose start setting lights a trap, both drawn but not stored (if no
  entry's start lights a trap, the cage check runs in the CPU twin only and the reason is recorded). Rejected: start
  settings for the stored stills (the solved blaze and full rings would not show) and byte equality across runtimes
  (the blur's float rounding is not guaranteed equal).
- Q: What, if anything, moves to VisualCore? → A: nothing expected: the coding, film, wave, gradient, glow, look
  encoding and lit drawing pieces are all shared already, and the facet glow rule (base + span · √t over exact
  intensities), the packet colours and the ring and cage states are Phase Prism's own. The copy check at plan
  confirms it against the round-three look files; a piece it finds that a second game would copy goes to VisualCore
  with tests, an API baseline update and the reference regression. Rejected: lifting the facet glow (no other game
  has facet intensities) and a Phase Prism copy of any shared piece (owner ruling 2026-12-03).

## Product meaning

The look is what makes Phase Prism recognisable: a dark crystal of glass chambers hangs in a violet night whose centre
glows faintly. Each coherent packet enters from its source as a coloured spark, and wherever it reaches a facet the
facet's bead of light shines exactly as strongly as the packet's intensity there: a full-intensity facet blazes, a
quarter-intensity facet glows softly, and a facet the packet misses stays dark. So the interference pattern the player
makes by turning the chambers' dials is drawn as light itself, layer by layer down the crystal. Each glass chamber
shimmers with a thin-film colour that follows its dial, so its phase can be read at a glance; locked chambers are lit
metal. A target bead's ring turns gold when its packet reaches it at full intensity and stays dim otherwise; a trap's
cage turns a warning red when any packet lights it. A slow shimmer runs down each packet's path from source to the
last layer, so the light reads as travelling waves, not lamps. When the crystal is solved, every packet's light blazes.
This feature lights the meshes of R03-G08-04, adds the facet glow, the packet colours, the chamber film, the ring and
cage states, the solved blaze, the shimmer, the backdrop and the glow, and keeps the picture safe (no flashing) and
affordable on every quality tier. The picture only portrays the truth: nothing in the shading changes what the rules
judge.

## User Scenarios & Testing *(mandatory)*

### User Story 1 - A lit crystal of interference light in a luminous night (Priority: P1)

The player sees each packet's facet beads as emissive light whose brightness follows the exact facet intensity, glass
chambers with a film shimmer, lit metal frame and locks, softly glowing sources, and behind them a radial backdrop that
is brightest under the crystal's centre and fades to black at the frame's corners.

**Why this priority**: this is the hero art and the game's identity.

**Independent Test**: draw the five curriculum stills (pp-001, pp-021, pp-041, pp-061, pp-081) at their target
settings through the GL path at tier 0 and measure each part class's masked pixels (`ProjectedCoverage`); compare GPU
shading with its CPU twin on a parity grid.

**Acceptance Scenarios**:

1. **Given** a compiled scene at tier 0 and the target setting, **When** it is drawn lit, **Then** the mean luminance
   order is full rings > light beads > sources > chambers > metal (frame, locks) > backdrop, and a part facing away
   from the key light is still visible (ambient), never pure black.
2. **Given** a grid of normals, view directions, intensities, part codes and beats, **When** the GPU shading and its
   CPU twin are evaluated for each part class and for the backdrop, **Then** they agree within 2/255 per 8-bit channel.
3. **Given** two facet beads of one packet with intensities t1 < t2 and the same normal, view and shimmer gain,
   **When** they are shaded, **Then** the bead at t2 is at least as bright as the bead at t1 (the facet glow is
   monotone in the intensity).

### User Story 2 - The beads show the exact interference pattern (Priority: P1)

Each bead's glow follows the exact facet intensity the core computes; each packet has its own colour; changing a dial
or a harmonic changes the glow where the intensities change.

**Why this priority**: "route coherent light packets through wave-splitting chambers" is the puzzle; the shading must
show the intensities the rules compute.

**Independent Test**: on the host, derive the glow gain of every lit facet of every packet for every curriculum level
at start and target settings and compare it with the gain of `readout(level, setting, packet:)`; animate the beat and
measure the shimmer's direction in the CPU twin.

**Acceptance Scenarios**:

1. **Given** a level and setting, **When** the glow gain of packet p at facet (k, l) is derived, **Then** it is the
   look's gain of the intensity n ÷ 4^k with n the snapshot's light record numerator there, which equals the core's
   `readout` numerator.
2. **Given** beats b and b + 1 below the period, **When** the shimmer gain is evaluated along a packet's path,
   **Then** its crest moves from the source row towards the last layer by the shared travelling-wave rule.
3. **Given** a lit tier-0 still, **When** the masked pixels of a full-intensity bead and of the dimmest lit bead of
   the same packet are averaged, **Then** the full bead's mean luminance is above the dimmest bead's.

### User Story 3 - Rings fill, cages warn, the crystal blazes when solved (Priority: P1)

A target bead's ring glows gold when its packet reaches it at full intensity and stays dim, below the glow threshold,
otherwise. A trap cage that any packet lights turns red, below the glow threshold; a dark cage is lit metal. When the
setting solves the level, every packet's light blazes.

**Why this priority**: the rings and cages are the goal and the hazard; the player must see which beads are full,
which traps are lit, and when the crystal is solved.

**Independent Test**: on the host, derive each ring's and each cage's state and the solved state from the snapshot's
records for start and target settings of every curriculum level; in the target-setting stills (solved) measure rings
and beads; in a start-setting still with a dim ring or a lit cage measure that part.

**Acceptance Scenarios**:

1. **Given** a level and setting, **When** the states are derived, **Then** ring r is full exactly when the snapshot's
   ring record r is `full`, cage t is lit exactly when cage record t is `lit`, and the crystal is solved exactly when
   the judgement text is "solved"; the derivation reads the snapshot's records only (built from the core).
2. **Given** a full ring, **When** it is shaded, **Then** it carries an emissive gold band that reaches the glow;
   **given** a dim ring, **Then** it has no emission and its whole linear colour is capped at luminance 0.25;
   **given** a lit cage, **Then** it is tinted red, emits nothing and stays below the glow's soft start.
3. **Given** a step that changes a ring's or a cage's state or the solved state, **When** the next frame is drawn,
   **Then** the new states reach the shader as uniforms (the states alone rebuild no ring or cage mesh).

### User Story 4 - Shimmering light and a breathing glow, safely (Priority: P1)

A slow shimmer runs down each packet's path; bright parts get a soft halo, yet the glow never washes out the frame and
never flashes. Reduce Motion stops the shimmer; Reduce Flashing halves the glow.

**Why this priority**: the moving light and the glow are the signature; photosensitive safety is not optional.

**Independent Test**: draw the stills with and without the glow and compare the band just outside the full rings' and
the full beads' silhouettes; animate the beat over one period and count flashes per region.

**Acceptance Scenarios**:

1. **Given** tier 0 and a solved setting, **When** the glow runs, **Then** the 4-px band outside the full rings' and
   full beads' silhouettes gains at least 0.02 mean linear luminance over the same frame without glow, and backdrop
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

**Why this priority**: the same app runs on every supported device; the visual regression (R03-G08-09) and the rules
depend on it.

**Independent Test**: a look digest pinned on the host and both simulators; one still per tier; the play fingerprint
before and after drawing; five lit PNGs per runtime with their SHA-256.

**Acceptance Scenarios**:

1. **Given** the look table, **When** tiers 0 … 3 are drawn, **Then** tier 0 has full shading, the shimmer, the
   chamber film and glow; tier 3 has no glow, no shimmer and no film (the facet glow, the packet colours, the ring and
   cage states, the solved blaze and the backdrop stay).
2. **Given** the shared governor at tier t, **When** frames run over budget or recover, **Then** the presenter's tier
   follows the governor's level (shared rule, unchanged), and the look table's digest equals the pinned value on the
   host and both simulators.
3. **Given** the five curriculum levels at their target settings, beat 0, tier 0, **When** the still test runs with
   the write switch, **Then** five lit PNGs per runtime are stored with their SHA-256 under
   `docs/apps/phase-prism/stills-lit/`, and the play state's fingerprint is unchanged by drawing.

### Edge Cases

- A level without traps: no cages part; nothing warns; the stills still glow from the beads and the full rings.
- A dark facet (numerator 0): the R03-G08-04 light part has no sphere there; nothing is drawn and nothing divides by
  the intensity.
- The dimmest reachable facet (intensity 1/64, research of R03-G08-04): its bead glows above the unlit backdrop by the
  look's base gain, never at zero or a non-finite gain.
- A facet of the last layer (k = 8, denominator 65,536): the intensity is formed as n ÷ 4^k in exact integer-to-float
  conversion; numerators up to 65,536 are exact in 32-bit floats.
- A fixed chamber (a lock instead of a hub): its body is glass with the film of its fixed dial; the lock is lit metal.
- Two packets meeting at one facet: each packet's bead is its own sphere at its own depth z_p (R03-G08-04), shaded in
  its own colour; nothing blends them in the rules.
- A ring whose packet reaches it at less than full intensity: dim, even if another packet lights the same facet fully.
- A setting at start where nothing is full: nothing blazes; the frame keeps its lit parts and backdrop.
- A normal of zero length must not produce NaN colour; the shared base terms guard it.
- A view-size change or context loss rebuilds programs, the GPU buffers of the coded mesh copies and glow targets (the
  coded copies themselves are CPU data and are kept); nothing partial is drawn.
- The glow targets exceed the effect memory quota at a very large view: the shared effect renderer refuses the graph,
  passes the scene through without glow and records the error; at the largest supported view (2,048 × 2,732 px) every
  tier's graph fits the default quota.
- A shader compile failure on a runtime: the drawing falls back to the flat `PhasePrismGeometryDrawing` of R03-G08-04
  and records the reason; nothing crashes.
- No curriculum entry's start setting lights a trap: the lit-cage check runs in the CPU twin only and the reason is
  recorded (clarification 4).
- The part codes cannot be built for a part (a vertex that no rule places): that part is drawn lit untinted, the reason
  is recorded, and every other part still draws lit.

## Requirements *(mandatory)*

### Functional Requirements

- **FR-R03G0805-001**: The parts MUST be lit with one directional key light, a hemisphere ambient term and a specular
  highlight, in linear light, in GLSL ES programs of the experience compiled through the shared shader path; the base
  terms MUST be the shared `LitShading`/`vc/lighting.glsl` (no game copy).
- **FR-R03G0805-002**: Each light part MUST be shaded as emissive beads: packet p's colour times a facet gain that is a
  monotone function of the exact facet intensity t = n ÷ 4^k, read per vertex through the facet's part code and the
  packet's intensity uniforms (clarifications 1 and 2); the gain MUST be raised by the look's solved gain when the
  judgement is "solved" and, unsolved, MUST keep every bead below the glow threshold.
- **FR-R03G0805-003**: The shimmer MUST be the shared `TravellingWave` gain along each packet's path (position = the
  facet row k divided by the level's layers), from an integer beat (frame index modulo the beat period) and never from
  wall-clock time, moving from the source row towards the last layer; Reduce Motion holds the beat at 0.
- **FR-R03G0805-004**: Ring states (full or dim), cage states (lit or dark) and the solved state MUST be derived from
  the snapshot's ring and cage records and its judgement text only, and MUST reach the shader as uniforms (no mesh
  rebuild on a state change alone); the vertices of ring r MUST carry the part code r + 1 and those of cage t the code
  t + 1, following from the R03-G08-04 merge order and counts through the shared per-vertex part code.
- **FR-R03G0805-005**: Full rings MUST add an emissive gold band whose peak luminance exceeds the glow threshold; dim
  rings MUST NOT emit and their whole linear colour is capped at luminance 0.25; lit cages MUST be tinted red, never
  emitting and staying below the glow's soft start; dark cages are lit metal.
- **FR-R03G0805-006**: Chamber bodies MUST be glass through the shared glass shading with the shared thin-film term
  whose film thickness follows the chamber's dial (one of four look values), so the four dials show four distinct film
  colours; arm marks and the adjustable hub MUST be lit pale glass, the lock and the frame lit metal, the pointer a
  soft emissive white below the glow's soft start; sources MUST glow in their packet's colour below the soft start,
  harmonic marks and collar lit pale metal; the chamber and source codes follow the R03-G08-04 merge order.
- **FR-R03G0805-007**: The frame MUST be drawn over the shared radial gradient backdrop (`RadialGradient`,
  `vc_radialGradient`) centred on the projection of the scene's bounds centre, brightest there with the inner colour
  of the level's palette (quartz, citrine, amethyst, sapphire, opal) and falling to its outer colour at the frame's
  corners, below 5 % luminance everywhere.
- **FR-R03G0805-008**: The shading MUST have a CPU twin evaluated from the same look settings; GPU and twin MUST agree
  within 2/255 per 8-bit channel on a parity grid for every part class and the backdrop on both simulator runtimes.
- **FR-R03G0805-009**: The frame MUST pass through the shared emissive pass configured from the tier's shared
  `GlowSetting`, with its Reduce Flashing rule (intensity halved, shared flash limit pass); no other post-processing is
  added.
- **FR-R03G0805-010**: A look table MUST define tiers 0 … 3 (shading switches, film, shimmer and glow parameters,
  backdrop); the facet glow, the packet colours, the states and the backdrop are the same on every tier; tier 3 has no
  glow, shimmer or film. The tier MUST come from the shared `FrameTimeGovernor` (unchanged), and the table MUST have a
  SHA-256 digest of a canonical encoding written with the shared `LookEncoding`, pinned in tests and equal on the host
  and both simulators.
- **FR-R03G0805-011**: Drawing MUST NOT change the play state (fingerprint unchanged) and MUST NOT feed back into the
  rules. GPU programs, coded mesh copies and glow targets MUST belong to the GL context that made them; they MUST be
  rebuilt after context loss or resize and released on a memory warning, with no leaked GPU objects, through the shared
  lit drawing and its lifecycle. A shader build failure MUST fall back to the flat drawing of R03-G08-04 and record the
  reason.
- **FR-R03G0805-012**: Invalid look settings (non-finite values, out-of-range glow, facet glow, shimmer, film or
  backdrop parameters, a tier outside 0 … 3, a beat period outside its range, a packet colour outside 0 … 1) MUST be
  refused with reason code `r3-g08.look`; five lit stills per runtime MUST be drawn off screen through the GL path and
  stored as PNG evidence with their SHA-256; the photosensitive check MUST use the shared flash counter; any piece the
  copy check at plan finds a second game would copy MUST go to VisualCore (proposal: none expected).

### Input schema (proposal)

`PrismLook` per tier: `tier` (0 … 3), the shared `LitLight` (key direction, intensity, sky and ground ambient,
specular power and intensity), `packetColours` (three linear colours, each channel 0 … 1, one per packet index 0 … 2),
the facet glow `beadBase` (0 … 1), `beadSpan` (0 … 2, the extra gain from intensity 0 to 1) and `solvedGain`
(1 … 4), `ringCore` (emissive gain 0 … 4), `cageTint` (0 … 1), `filmThickness` (four film thicknesses in nm,
100 … 800, one per dial), `filmIndex` (1.0 … 2.5), `filmShare` (0 … 1, 0 = no film), `sourceCore` and
`pointerCore` (0 … 1, kept below the soft start), `shimmerLength` (0.05 … 1, of the path), `shimmerAmplitude`
(0 … 0.5), `rhythmAmplitude` (0 … 0.3), `beatPeriod` (60 … 720 frames), the backdrop (the shared `RadialGradient`:
five palette `inner` colours and one `outer` linear colour, each channel 0 … 0.05, `radius` 0.1 … 2 of the frame's
half-diagonal, `falloff` 0.25 … 4), and the shared glow setting (nil for none, else threshold 0 … 16, knee 0 … 1,
intensity 0 … 1.5, radius 1 … 16, quality 0 or 1). Proposed tier values (tuned at implement and recorded in the
implementation log):

| Tier | Film share | Shimmer (length, amplitude) | Rhythm | Glow (threshold, knee, intensity, radius, quality) |
|---|---|---|---|---|
| 0 | 0.60 | 0.35, 0.25 | 0.10 | 0.55, 0.5, 1.0, 8, half |
| 1 | 0.60 | 0.35, 0.25 | 0.10 | 0.55, 0.5, 0.9, 6, half |
| 2 | 0.40 | 0.35, 0.15 | 0.08 | 0.55, 0.5, 0.8, 4, quarter |
| 3 | 0 (none) | none (0) | 0.08 | none |

Beat period 480 frames on every tier (8 s at 60 frames per second); packet colours cyan (0.25, 0.85, 1.0), magenta
(1.0, 0.35, 0.85) and amber (1.0, 0.70, 0.25); backdrop outer (0.002, 0.002, 0.006), radius 1, falloff 1.5 on every
tier; palette inner colours in the implementation log.

**Facet glow (proposal).** With t = n ÷ 4^k the packet's exact intensity at the facet, the bead's gain is
beadBase + beadSpan · √t (√t is the radius rule of R03-G08-04, so a brighter bead is also a larger one), times
`solvedGain` when the judgement is "solved"; the bead's emission is the packet colour times that gain times the
shimmer gain.

**Part codes (proposal).** Light part: code f + 1 for a vertex of the sphere of facet f = (k − 1) · lanes + l, in the
R03-G08-04 order of lit facets (scale 64; at most 48 facets); rings part: code r + 1 per ring in record order (scale 32;
at most 24 rings); cages part: code t + 1 for the four bars of trap t (scale 16; at most 12 cages); chamber part: code 0
body, 1 arm marks, 2 hub or lock, 3 pointer (scale 8); source part: code 0 emitter, 1 harmonic marks, 2 collar (scale
8). Run lengths are the exact vertex counts of one piece built with the compiler's own call and detail row; the decode
is the shared one.

### Key Entities

- **PrismLook / PrismLookTable**: the look settings of one tier (above); the four tiers and their digest.
- **PrismPartCodes**: the coding rules of the light, rings, cages, chamber and source parts (runs by merge order and
  exact vertex counts).
- **PrismStateUniforms**: per packet its facet intensities (at most 48, exact n ÷ 4^k), per ring its full flag, per cage
  its lit flag, per chamber its dial, the solved flag and the palette index (a drawing input from the curriculum
  entry, not a level field).
- **PrismShading (CPU twin)**: the colour of a part class from the shared base terms plus its tint, film, glow and
  emission rules, and the backdrop colour.
- **PhasePrismLitDrawing** (iOS): draws a scene snapshot lit, with part codes, state uniforms, beat and backdrop,
  through the glow.

## Success Criteria *(mandatory)*

### Measurable Outcomes

- **SC-R03G0805-001**: GPU shading equals its CPU twin within 2/255 per channel over a 64 × 64 parity grid for each
  part class and the backdrop on 2 of 2 simulator runtimes.
- **SC-R03G0805-002**: In 5 of 5 tier-0 stills (target settings) the mean luminance of the lit frame before the glow
  pass decreases in the order full rings, light beads, sources, chambers, metal, backdrop, and a packet's
  full-intensity bead is brighter than its dimmest lit bead wherever both exist.
- **SC-R03G0805-003**: The facet gain equals the look's gain of the core's intensity at 100 % of the lit facets over
  the 200 scenes of the curriculum (100 levels × start and target settings), and the part code of a vertex equals its
  facet, ring, cage or piece at 100 % of the coded vertices of those scenes.
- **SC-R03G0805-004**: Ring, cage and solved states equal the snapshot's records and judgement in 100 % of the 200
  curriculum scenes; every ring is full, no cage is lit and the judgement is "solved" at every target setting; dim
  rings stay at luminance ≤ 0.25 and lit cages below the glow's soft start in the CPU twin over the parity grid.
- **SC-R03G0805-005**: In 5 of 5 tier-0 stills the glow raises the mean linear luminance of the 4-px band outside the
  full rings' and full beads' (intensity 1) silhouettes by at least 0.02 over the same still without glow; backdrop
  pixels farther than 16 px from every part stay below 5 % luminance; at tier 3 the band is unchanged.
- **SC-R03G0805-006**: Over one beat period (480 frames at 128 × 128 px), no 8 × 8 region shows more than 3 flashes in
  any 60-frame window (WCAG 2.x general flash threshold, 3 per second) by the shared flash counter; with Reduce
  Flashing the glow intensity is half and the shared flash limit pass runs; with Reduce Motion two frames at different
  frame indices are byte-equal.
- **SC-R03G0805-007**: The look-table digest is equal on 3 of 3 platforms (host, iOS 27.2, iOS 26.5); at least 6
  invalid look settings are refused with `r3-g08.look`; a forced shader failure draws the flat fallback; 0 leaked GPU
  objects after release; 0 changes to the play fingerprint; the four dial film colours differ pairwise by at least
  0.05 in linear colour in the CPU twin.
- **SC-R03G0805-008**: 5 lit stills per runtime are stored with their SHA-256 and differ between the runtimes by at
  most 2/255 per channel; the lit frame's GPU cost is measured on devices only, never claimed from the simulator.

## Replay, invalid actions, UI and limits

- **Replay**: a replay gives the setting per step; each frame is recompiled and drawn with the same look and the beat
  of its frame index, so a replay looks the same; nothing depends on wall-clock time.
- **Invalid action**: refused by the rule kernel (R03-G08-01); the frame shows the unchanged state.
- **UI**: no controls; the quality tier comes from the governor (or a fixed tier in tests).
- **Limits**: glow intensity ≤ 1.5; beat period 60 … 720 frames; shimmer plus rhythm amplitude ≤ 0.8 of the bead
  gain; solved gain ≤ 4; at most 3 packets, 48 facets per packet (6 lanes × 8 layers), 24 rings, 12 cages and 24
  chambers; glow targets within the shared effect quota; four tiers; one part code per vertex of the coded copies (at
  most the scene's vertex budget of R03-G08-04).
- **Memory**: beside the R03-G08-04 meshes, at a 1,290 × 2,796 px view a frame holds the effect scene target (about
  14 MB), an owned colour and depth target (about 29 MB), the coded copies of the light, rings, cages, chamber and
  source meshes (under 2 MB for the rules maximum of 60,318 vertices at 32 bytes each) and, at tier 0, two half-size
  blur targets (about 14 MB). All are released on a memory warning.
- **Determinism**: the look, shading, facet glow, states, backdrop and governor use no time, randomness or noise; the
  beat is the only animation input.
- **Accessibility**: Reduce Flashing halves the glow and adds the flash limit; Reduce Motion holds the beat; packets
  stay distinguishable without colour (each at its own depth, R03-G08-04), ring state is shown by brightness as well as
  hue, dial state by the pointer's direction as well as the film colour. Touch, focus and spoken descriptions belong to
  R03-G08-06 and R03-G08-07.
- **Portability**: GLSL ES 3.0 through the shared expansion; no extension beyond those R03-F02 proved on both runtimes;
  at most 48 + 24 + 12 = 84 float array uniforms (84 vectors at worst packing) beyond the shared ones per draw,
  inside the ES 3.0 minimum of 224 fragment uniform vectors.
- **Originality and licensing**: shaders and look are written in code from the shared library; no asset, texture,
  font or third-party shader.
- **Paid content, privacy, no ads**: no network, purchase, tracking or advertising code.

## Counterexamples (real cases the look must catch)

1. Beads drawn in one flat brightness hide the interference: the player cannot see that a chamber sends half of a
   packet to the wrong lane. The facet glow follows the exact intensity n ÷ 4^k.
2. A ring that glows before its packet reaches it at full intensity lies to the player; ring emission is gated by the
   snapshot's `full` flag (numerator = 4^layer) and dim rings are capped below the glow's soft start; the light blazes
   only when the judgement is "solved".
3. A shimmer driven by wall-clock time makes a replay and a still differ run to run; the beat comes from the frame
   index and Reduce Motion stills must be byte-equal.

## Impossible states

A tier outside 0 … 3; a glow intensity above 1.5; a beat period outside 60 … 720; a glowing ring the core says is not
full; a dark cage the core says is lit; a blazing crystal while the judgement is not "solved"; a bead glow that does
not follow the core's intensity; a part code outside the counts of its part; a lit frame that changes the play
fingerprint; a look digest that differs between platforms; a GPU object kept after release.

## Rejection as a duplicate

This feature is rejected if it duplicates R03-F05 surface functions, the R02-F07 emissive pass or the flash limit, the
R03-G02-05 shared lighting or governor, the R03-G03-05 glow setting or lit part drawing, the R03-G04-05 look encoding
or travelling-wave gain, the R03-G05-05 radial gradient or flash counter, the R03-G06-05 part code or glass and
thin-film shading, or the R03-G06-06 lit drawing lifecycle, effect slot or still probes; or if it puts a piece a second
game would copy into the Phase Prism targets instead of VisualCore. A new shared piece goes to VisualCore with a CPU
twin where it has GLSL, `///` docs, tests, an API baseline update and the reference regression.

## Exit gates

Host tests of the look table, twin, facet glow, part codes and states; parity, stills, safety, fallback and leak tests
on iOS 27.2 and 26.5; CI command locally; docs check; script tests; converge clean; seal and record. If the copy check
moves a piece to VisualCore: its VisualCore tests, the public API baseline and the reference regression in two chunks.

## Proposed files (not yet built)

- `Packages/ExperiencesRound03/PhasePrism/Scene/PhasePrismLook.swift` — look settings, table, digest, refusals.
- `Packages/ExperiencesRound03/PhasePrism/Scene/PrismShading.swift` — the CPU twin of the part classes and the
  backdrop.
- `Packages/ExperiencesRound03/PhasePrism/Scene/PrismPartCodes.swift` — facet intensities, states and part codes.
- `Packages/ExperiencesRound03/PhasePrism/SceneTests/PhasePrismLookTests.swift` — host tests.
- `Packages/ExperiencesRound03/PhasePrism/Experience/PhasePrismShaders.swift` — the GLSL sources.
- `Packages/ExperiencesRound03/PhasePrism/Experience/PhasePrismLitDrawing.swift` — lit drawing, backdrop and glow.
- `Packages/ExperiencesRound03/PhasePrism/ExperienceTests/PhasePrismLookParityTests.swift` and
  `PhasePrismLitStillTests.swift` — simulator parity, stills, safety, fallback and leaks.
- `docs/apps/phase-prism/stills-lit/ios27/` and `.../ios26/` — five lit PNGs each.

## Assumptions

- Colour roles of R03-G08-04 stay for the flat fallback; the lit drawing replaces them with lit glass, metal, bead,
  ring, cage and source shading.
- The shared emissive pass and flash limit are sufficient; no new post-processing pass is needed. The backdrop is drawn
  in the scene pass, before the parts, not as post-processing.
- Frame budget for the governor: 16.7 ms (60 frames per second); device thresholds are confirmed in the device
  campaign.
- The beat's frame index comes from the presenter (R03-G08-06/07); this feature takes it as an input.
- The level's palette name comes from its curriculum entry; a level outside the curriculum uses quartz.
- Stills are simulator evidence only; device appearance and performance wait for the device campaign.
