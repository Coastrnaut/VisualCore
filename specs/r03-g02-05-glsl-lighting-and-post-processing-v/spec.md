# Feature Specification: R03-G02-05 — Ripple Clockwork: GLSL lighting and post-processing visual signature

**Feature Branch**: `r03-g02-05-glsl-lighting-and-post-processing-v` (spec directory only; work on `main`)

**Created**: 2026-12-03

**Status**: Draft

**Ledger gate**: R03-G02-05 (migration ledger, game feature of experience R03-G02) · FR-R03G0205-###,
SC-R03G0205-###, T-R03G0205-###

**Input**: the archived R03-G02-05 `/speckit-specify` prompt (round3.md line 2545) with the canonical overrides of the
invocation. Feature contract: "Implement original GLSL ES shader pipeline, real renderer hero scenes, safe bloom,
adaptive visual quality." Hero art: "nested spectral ripples cross floating gear rings; analytic oscillators, Fourier
curve meshes, interference heightfields and emissive color." Math basis: u(t) = Σ Aᵢ sin(ωᵢ t + φᵢ) and 3D path
sampling with quantized ratios and phases.

Canonical overrides:

- **Packaging (ADR-0009).** This feature adds sources to the existing `RippleClockworkScene` and
  `RippleClockworkExperience` targets of `Packages/ExperiencesRound03` (experience R03-G02 only). It adds no app
  target, bundle identifier, scheme or store listing; the app does not link the experience before its integration gate
  X-R03-G02. The experience is premium; entitlement comes from the shared purchase controller, untouched here.
- **No new renderer.** Everything is drawn through the existing OpenGL ES → ANGLE → Metal path with the shared
  adapters: the shader mesh drawing of VisualCoreRendering, the shared GLSL library (`vc/surface.glsl`,
  `vc/color.glsl`), and the shared emissive post-processing pass with its flash limit (VisualCoreEffects).
- **Maximal reuse (owner ruling, 2026-12-03).** Look logic that is not specific to Ripple Clockwork and that Harmonic
  Helix (R03-G01-05) already carries privately — the frame-time quality governor and the base lighting terms
  (hemisphere ambient, Lambert key light, Blinn–Phong specular with zero-vector guards, sRGB encode, luminance cap)
  with their CPU twin — is proposed as shared VisualCore API used by this game, not copied. Harmonic Helix is not
  rewritten (completed work stays completed).
- **Device-only items:** frame time, thermal behaviour and the look on D1–D3 (after ImplementationLock-100).
  **Owner-only items:** none.
- **Prior completions (traceability, the last two):**
  - R03-G02-03 (pass 2026-12-03): the 100-level curriculum (bundled, pinned digest; each entry a level and a target
    setting).
  - R03-G02-04 (pass 2026-12-03): `RippleClockworkSceneCompiler` (closed path tube over its minimal loop period, gear
    orbit rings, node spheres, volume capsules and a particle marker per tier, colour roles, a pinned scene digest),
    `ClockSceneFraming` (still camera) and the iOS `RippleClockworkGeometryDrawing` (unlit, with depth, five GL stills
    per runtime, identical bytes on iOS 27.2 and 26.5).
- **Shared features reused (never forked):** R03-F05 `vc_rimEmission` and `vc_thinFilm` with their CPU twin
  `SurfaceShading`; R02-F07 emissive pass (bright extraction, blur, exposure, tone map) and `flashLimit`; the R02-F06
  variant machinery; `ShaderMeshRenderer`; `StillCapture`; `MeshShapes.surface` for the ripple sheet.

## Clarifications

### Session 2026-12-03

Resolved autonomously (owner rule: no routine questions), recommended option first; rejected alternatives recorded.
Checked read-only against the shared API: `MeshShapes.surface(columns:rows:closedU:closedV:budget:_:)`,
`SurfaceShading` (VisualCoreShaderSource) beside `GLSL/vc/surface.glsl` (VisualCoreRendering), `QualityGovernor`
(VisualCoreDiagnostics, thermal and Low Power only), `PerceptualColor` (VisualCoreParameters), `ClockGear.phase` in
1/65,536 of a turn.

- Q: Is the ripple sheet displaced on the CPU or in the vertex shader? → A: on the CPU: a `MeshShapes.surface` grid
  rebuilt per tick from the formula, with heights and vertex colours, uploaded as one dynamic part; the GPU only lights
  it. Its heights are then exact on the host (SC-003 within 1e-9) and the parity grid covers its shading like any part.
  Rejected: vertex-shader displacement (a second, float-precision copy of the formula with its own GPU parity test,
  and normals that need derivatives).
- Q: Which wavelengths and phases does the ripple formula use, and how fine must the grid be? → A: wave i (effective
  gear i, 0-based) has wavelength λᵢ = 0.8 R ÷ (1 + 0.25 i) and temporal rate mᵢ ÷ 512 per tick with phase φᵢ ÷
  65,536 turns (the kernel's phase unit); the sheet spans 2.6 R, so the shortest wave (i = 7, λ ≈ 0.29 R) fits about 9
  times. Tier grids are 64, 48, 40 and 32 cells per side, so every tier has at least 3.5 cells per shortest
  wavelength. Rejected: wavelength R ÷ mᵢ (up to 21 waves across, aliasing at coarse tiers) and grids below 32.
- Q: Where do the shared pieces live? → A: following the existing `SurfaceShading` ↔ `vc/surface.glsl` pattern: the
  base lighting CPU twin in VisualCoreShaderSource, its GLSL as a new shared file `vc/lighting.glsl` in
  VisualCoreRendering, and the frame-time governor in VisualCoreDiagnostics beside `QualityGovernor` (which decides
  from thermal state and Low Power Mode and stays unchanged). Rejected: extending `QualityGovernor` (changes a shipped
  type's behaviour) and keeping game copies (owner ruling).
- Q: How bright are the emitters relative to each other? → A: the sRGB-encoded peak luminance targets are particle
  ≥ 0.9, path ≥ 0.7 and node 0.6 … 0.7 (all above the knee's soft start 0.275, so all glow), with gear rings, volumes
  and the ripple sheet capped at 0.25; core gains are tuned in the look table to meet them and the CPU twin checks
  them on the parity grid. Rejected: nodes without emission (targets must read as goals) and nodes as bright as the
  path (the path is the hero).
- Q: Must the lit stills be byte-identical across iOS 27.2 and 26.5? → A: no; each runtime's PNGs and SHA-256 are
  stored, and every pixel may differ by at most 2/255 per channel between the runtimes' images of the same level
  (the blur's float rounding is not guaranteed equal; Harmonic Helix's lit stills used the same rule). The look-table
  digest must be equal everywhere. Rejected: byte equality.

## Product meaning

The look is what makes Ripple Clockwork recognisable: a dark space in which the particle's path glows like a lit
filament, gold gear rings shimmer with thin-film colour as they float, target nodes glow softly green, forbidden
volumes read as dull red danger, and beneath the clockwork a sheet of spectral ripples — the interference of the gears'
own oscillations — rolls in step with the tick. This feature lights the meshes of R03-G02-04, adds the ripple sheet
and the glow, and keeps the picture safe (no flashing) and affordable on every quality tier. The picture only portrays
the truth: nothing in the shading changes what the rules judge.

## User Scenarios & Testing *(mandatory)*

### User Story 1 - Lit, luminous clockwork (Priority: P1)

The player sees the path as a glowing cyan filament with a brighter rim, the particle as a white-hot point, gear rings
as pale iridescent gold, nodes as softly glowing green spheres and volumes as matte dark red, against a dark
background.

**Why this priority**: this is the hero art and the game's identity.

**Independent Test**: draw the five curriculum stills (rc-001, rc-021, rc-041, rc-061, rc-081) through the GL path at
tier 0 and measure the colours of each part class; compare GPU shading with its CPU twin on a parity grid.

**Acceptance Scenarios**:

1. **Given** a compiled scene at tier 0, **When** it is drawn lit, **Then** the path's mean hue is within 15° of its
   colour role's hue and the mean luminance order is particle > path > node > gear ring > volume > background.
2. **Given** a grid of normals and view directions, **When** the GPU shading and its CPU twin are evaluated for each
   part class, **Then** they agree within 2/255 per 8-bit channel.
3. **Given** the scene's lights, **When** a part faces away from the key light, **Then** it is still visible (ambient
   term) and never pure black.

### User Story 2 - Spectral ripple sheet (Priority: P1)

Below the clockwork a sheet ripples with the interference of the gears' oscillations; its crests move with the tick
and its colour runs through a blue–violet spectrum with height.

**Why this priority**: the "nested spectral ripples" are the second half of the hero art and show the wave mathematics
the puzzle is about.

**Independent Test**: evaluate the ripple height on the host at known points and ticks against the formula; draw the
sheet in the stills and check that it is visible, below the clockwork, and never glows.

**Acceptance Scenarios**:

1. **Given** a level, setting and tick, **When** the ripple sheet is built, **Then** every vertex height equals the
   ripple formula (input schema) within 1e-9 world units, and the sheet lies wholly below the lowest point of the path.
2. **Given** ticks t and t + 512, **When** the sheet is built, **Then** the two sheets are equal (the ripple has the
   cycle's period).
3. **Given** a lit still, **When** the sheet's pixels are measured, **Then** their luminance stays at most 0.25, so the
   sheet never triggers the glow.

### User Story 3 - Safe glow (Priority: P1)

Bright parts (path, particle, nodes) get a soft halo, but the glow never washes out the frame and never flashes.

**Why this priority**: bloom is the signature, and photosensitive safety is not optional.

**Independent Test**: draw the stills with and without the glow and compare pixels just outside the path silhouette;
animate the tick over a short range and measure frame-to-frame luminance changes.

**Acceptance Scenarios**:

1. **Given** tier 0, **When** the glow runs, **Then** the 4-px band outside the path silhouette gains at least 0.02
   mean linear luminance over the same frame without glow, and background pixels farther than 16 px from every part
   and outside the ripple sheet stay below 5 % luminance.
2. **Given** the tick animation, **When** 60 consecutive ticks are drawn, **Then** no 8 × 8 pixel region flashes more
   than 3 times (a flash: opposing luminance changes of at least 0.1 each, darker state below 0.8).
3. **Given** the player's Reduce Flashing preference (shared), **When** it is on, **Then** the glow intensity is halved
   and the shared flash limit pass runs.

### User Story 4 - Adaptive quality (Priority: P1)

On every quality tier the game keeps the same identity at a lower cost; when frames run slow it steps down a tier and
steps back up when they recover, without flicker.

**Why this priority**: the same app runs on every supported device; a slow frame must cost quality, not playability.

**Independent Test**: feed the shared frame-time governor synthetic frame times and check its tier sequence; draw one
still per tier and check each tier's look settings.

**Acceptance Scenarios**:

1. **Given** the look table, **When** tiers 0 … 3 are drawn, **Then** tier 0 has full shading, ripple sheet and glow;
   tier 3 has no glow, no iridescence and the coarsest ripple sheet; the colour roles are the same on every tier.
2. **Given** 30 frames over budget, **When** the governor runs, **Then** it steps down exactly one tier; **given** 120
   frames under 70 % of budget, **Then** it steps up one tier; it never moves more than one tier per 30 frames.
3. **Given** frame times that alternate above and below budget, **When** the governor runs, **Then** the tier does
   not change (hysteresis).

### User Story 5 - Same picture everywhere, separate from the truth; real hero stills (Priority: P2)

The same inputs give the same look settings everywhere, drawing never changes the game state, and the project keeps
real screenshots of the lit scene drawn by the GL renderer, not mock-ups.

**Why this priority**: the visual regression (R03-G02-09) and the rules depend on it.

**Independent Test**: a look digest pinned on the host and both simulators; the play fingerprint before and after
drawing; five lit PNGs per runtime with their SHA-256.

**Acceptance Scenarios**:

1. **Given** tiers 0 … 3, **When** the look table is encoded, **Then** its digest equals the pinned value on the host
   and both simulators.
2. **Given** a level being drawn, **When** frames are drawn, **Then** the play state's fingerprint is unchanged.
3. **Given** the five curriculum levels at their target setting, tick 0, tier 0, **When** the still test runs with the
   write switch, **Then** five lit PNGs per runtime are stored with their SHA-256 under
   `docs/apps/ripple-clockwork/stills-lit/`.

### Edge Cases

- A degenerate path drawn as a sphere (R03-G02-04) has well-defined normals and is lit like the path.
- A normal of zero length must not produce NaN colour; the shading guards it (shared base terms).
- A level with one gear: the ripple sheet is a single circular wave; with eight gears the sum stays within the
  amplitude bound (each term is divided by the gear count).
- A view-size change or context loss rebuilds programs, the ripple sheet buffer and glow targets; nothing partial is
  drawn.
- The glow targets exceed the effect memory quota at a very large view: the shared effect renderer refuses the graph,
  passes the scene through without glow and records the error; at the largest supported view (2,048 × 2,732 px) every
  tier's graph fits the default quota.
- A shader compile failure on a runtime: the drawing falls back to the unlit drawing of R03-G02-04 (without the ripple
  sheet) and reports it; nothing crashes.
- Reduce Motion holds the tick (caller, R03-G02-07); a held tick still draws the full look with a still sheet.
- The ripple sheet cannot be built (a non-finite reach or a mesh refusal): the sheet is left out, the reason is
  recorded, and every other part still draws lit.

## Requirements *(mandatory)*

### Functional Requirements

- **FR-R03G0205-001**: The parts MUST be lit with one directional key light, a hemisphere ambient term and a specular
  highlight, in linear light, in a GLSL ES program of the experience compiled through the shared shader path; the base
  terms MUST come from a shared VisualCore lighting function with a shared CPU twin (owner ruling), not a game copy.
- **FR-R03G0205-002**: The path and the particle MUST add an emissive rim (shared `vc_rimEmission`) and an emissive
  core so that their peak luminance exceeds the glow threshold; nodes MUST add a weaker emissive core that also reaches
  the glow; gear rings MUST add the shared `vc_thinFilm` iridescence; volumes MUST NOT emit; rings, volumes and the
  ripple sheet MUST be capped at luminance 0.25.
- **FR-R03G0205-003**: A ripple sheet MUST be drawn below the clockwork: a square grid surface whose heights follow the
  ripple formula of the level's effective gears at the setting and tick (input schema), coloured by height along a
  blue–violet spectrum, with a tier-dependent grid resolution.
- **FR-R03G0205-004**: The shading MUST have a CPU twin evaluated from the same look settings; GPU and twin MUST agree
  within 2/255 per 8-bit channel on a parity grid for every part class on both simulator runtimes.
- **FR-R03G0205-005**: The frame MUST pass through the shared emissive pass configured from the tier's look settings;
  no other post-processing is added.
- **FR-R03G0205-006**: Glow safety: the glow intensity MUST be at most 1.5; the knee's soft start MUST be above the
  luminance cap of rings, volumes and the ripple sheet (0.25) and the background (0); with Reduce Flashing the
  intensity is halved and the shared flash limit pass runs.
- **FR-R03G0205-007**: A look table MUST define tiers 0 … 3 (shading switches, ripple grid, glow parameters); colour
  roles are the same on every tier; tier 3 has no glow and no iridescence.
- **FR-R03G0205-008**: The quality tier MUST come from a shared frame-time governor (a pure function of the presenter's
  frame intervals; not persisted): down one tier after 30 consecutive frames over budget, up one after 120 consecutive
  frames under 70 % of budget, at most one change per 30 frames, within 0 … 3.
- **FR-R03G0205-009**: The look table MUST have a SHA-256 digest of a canonical encoding, pinned in tests and equal on
  the host and both simulators.
- **FR-R03G0205-010**: Drawing MUST NOT change the play state (fingerprint unchanged) and MUST NOT feed back into the
  rules; the ripple sheet reads the level, setting and tick only.
- **FR-R03G0205-011**: GPU programs, the ripple sheet buffer and glow targets MUST belong to the GL context that made
  them; they MUST be rebuilt after context loss or resize and released on a memory warning, with no leaked GPU
  objects. A shader build failure MUST fall back to the unlit drawing of R03-G02-04 and record the reason.
- **FR-R03G0205-012**: Invalid look settings (non-finite values, out-of-range glow or ripple parameters, a tier outside
  0 … 3) MUST be refused with reason code `r3-g02.look`; five lit stills per runtime MUST be drawn off screen through
  the GL path and stored as PNG evidence with their SHA-256.

### Input schema (proposal)

`ClockLook` per tier: `tier` (0 … 3), `keyLight` (unit direction), `keyIntensity` (0 … 4), `ambientSky` and
`ambientGround` (linear RGB 0 … 1), `specularPower` (1 … 128), `specularIntensity` (0 … 1), `rimPower` (0.5 … 16) and
`rimIntensity` (0 … 4) (shared ranges), `pathCore`, `particleCore`, `nodeCore` (emissive gains 0 … 4), `iridescence`
(on/off), `filmThicknessNm` (100 … 1,000), `filmIndex` (1.2 … 2.0), `rippleGrid` (32 … 96 cells per side),
`rippleAmplitude` (0 … 0.1, fraction of the reach R), `glow` (nil for no glow, else threshold 0 … 16, knee 0 … 1,
intensity 0 … 1.5, radius 1 … 16, quality 0 or 1, exposure −4 … 4, tone map 0 … 2). Proposed tier values:

| Tier | Specular | Iridescence | Ripple grid | Glow (threshold, knee, intensity, radius, quality) |
|---|---|---|---|---|
| 0 | on | on | 64 | 0.55, 0.5, 1.0, 8, half |
| 1 | on | on | 48 | 0.55, 0.5, 0.9, 6, half |
| 2 | on | on | 40 | 0.55, 0.5, 0.8, 4, quarter |
| 3 | on | off | 32 | none |

Exposure 0 and tone map 0 on every tier with glow (input already ≤ 1.0 per channel; colour roles keep their hues).

**Ripple formula (clarification 2).** With g effective gears of ratio mᵢ and phase φᵢ (1/65,536 of a turn), reach
R, λᵢ = 0.8 R ÷ (1 + 0.25 i) and ρ the distance from the sheet's centre in the plane: h(ρ, t) = (rippleAmplitude · R
÷ g) · Σᵢ sin(2π (ρ ÷ λᵢ − mᵢ t ÷ 512 + φᵢ ÷ 65,536)). The sheet spans ±1.3 R in x and y, centred on the scene's
bounds centre (`ClockSceneFraming.bounds`), at z = (lowest z of the path part's vertices) − 0.25 R − rippleAmplitude ·
R, so its crests stay below the path; R is `RippleClockworkSceneCompiler.reach`. Its vertex
colour at normalised height s = h ÷ (rippleAmplitude · R) ∈ [−1, 1] runs from deep blue (s = −1) to violet (s = 1),
interpolated in OKLab (shared `PerceptualColor`), with the lit result capped at luminance 0.25.

### Key Entities

- **ClockLook / ClockLookTable**: the look settings of one tier (above); the four tiers and their digest.
- **Shared frame-time governor** (VisualCore, proposal): tier, budget, run counters; the pure stepping rule of
  FR-R03G0205-008, usable by every experience.
- **Shared lit shading** (VisualCore, proposal): the base terms and their CPU twin, usable by every experience.
- **ClockShading (CPU twin)**: the colour of a Ripple part class from the shared base terms plus its emission rules.
- **ClockRippleSheet**: the ripple heights and colours of a level at a setting, tick and tier.
- **RippleClockworkLitDrawing** (iOS): draws a scene snapshot lit, with the ripple sheet, through the glow.

## Success Criteria *(mandatory)*

### Measurable Outcomes

- **SC-R03G0205-001**: GPU shading equals its CPU twin within 2/255 per channel over a 64 × 64 parity grid for each part
  class on 2 of 2 simulator runtimes.
- **SC-R03G0205-002**: In 5 of 5 tier-0 stills the mean luminance decreases in the order particle, path, node, gear
  ring, volume, background, and the path's mean hue (HSV hue of the mean sRGB-encoded colour of its masked pixels) is
  within 15° of its colour role's hue.
- **SC-R03G0205-003**: Ripple heights equal the formula within 1e-9 world units at 100 % of the sampled vertices of
  the five still levels at 3 ticks each; sheets at t and t + 512 are equal; the sheet lies below the path in 100 % of
  the 800 scenes of the curriculum sweep (100 levels × start and target × 4 tiers).
- **SC-R03G0205-004**: In 5 of 5 tier-0 stills the glow raises the mean linear luminance of the 4-px band outside the
  path silhouette by at least 0.02 over the same still without glow; background pixels farther than 16 px from every
  part stay below 5 % luminance; at tier 3 the band is unchanged.
- **SC-R03G0205-005**: Over 60 animated ticks, no 8 × 8 region shows more than 3 flashes (WCAG 2.x general flash
  threshold); with Reduce Flashing the glow intensity is half and the shared flash limit pass runs.
- **SC-R03G0205-006**: The shared governor gives the expected tier sequence on 6 synthetic frame-time traces (steady
  slow, steady fast, recovery, alternating, spike, floor and ceiling).
- **SC-R03G0205-007**: The look-table digest is equal on 3 of 3 platforms (host, iOS 27.2, iOS 26.5); at least 5
  invalid look settings are refused with `r3-g02.look`; a forced shader failure draws the unlit fallback; 0 leaked GPU
  objects after release; 0 changes to the play fingerprint.
- **SC-R03G0205-008**: 5 lit stills per runtime are stored with their SHA-256 and differ between the runtimes by at
  most 2/255 per channel; the lit frame's GPU cost is measured on devices only, never claimed from the simulator.

## Replay, invalid actions, UI and limits

- **Replay**: a replay gives (setting, tick) per step; each frame is recompiled and drawn with the same look, so a
  replay looks the same; the look and the ripple do not depend on wall-clock time.
- **Invalid action**: refused by the rule kernel (R03-G02-01); the frame shows the unchanged state.
- **UI**: no controls; the quality tier comes from the governor (or a fixed tier in tests).
- **Limits**: glow intensity ≤ 1.5; ripple grid 32 … 96 cells per side (at most 9,409 vertices), at least 3.5
  cells per shortest wavelength; glow targets within the shared
  effect quota; four tiers.
- **Memory**: beside the R03-G02-04 meshes, at a 1,290 × 2,796 px view a frame holds the effect scene target (about
  14 MB), an owned colour and depth target (about 29 MB), the ripple sheet (at tier 0 about 4,225 vertices, under
  0.3 MB) and, at tier 0, two half-size blur targets (about 14 MB). All are released on a memory warning.
- **Determinism**: the look, shading, ripple and governor use no time, randomness or noise; the tick is the only
  animation input.
- **Accessibility**: Reduce Flashing halves the glow and adds the flash limit; colour roles keep their hues on every
  tier; shapes stay distinguishable without colour (tube, torus, sphere, capsule, sheet).
- **Portability**: GLSL ES 3.0 through the shared expansion; no extension beyond those R03-F02 proved on both runtimes.
- **Originality and licensing**: shaders and look are written in code from the shared library; no asset, texture,
  font or third-party shader.
- **Paid content, privacy, no ads**: no network, purchase, tracking or advertising code.

## Counterexamples (real cases the look must catch)

1. A ripple amplitude not divided by the gear count lets an eight-gear sum rise eight times higher and cut through the
   path; the formula divides by g and the sweep checks the sheet stays below the path.
2. A glow threshold below the ripple sheet's crest luminance makes the whole floor bloom (washout); the sheet is capped
   below the knee's soft start.
3. Normalising a zero vector in the fragment shader gives NaN, which the blur spreads into a black blot; the shared base
   terms guard it.

## Impossible states

A tier outside 0 … 3; a glow intensity above 1.5; a ripple sheet that rises above the path; a lit frame that changes
the play fingerprint; a look digest that differs between platforms; a GPU object kept after release.

## Rejection as a duplicate

This feature is rejected if it duplicates R03-F05 surface functions, the R02-F07 emissive pass or the flash limit, or
if it copies Harmonic Helix's governor or base lighting into the Ripple targets instead of using shared VisualCore
versions; a new shared term goes to VisualCore with a CPU twin, `///` docs, tests, an API baseline update and the
reference regression.

## Exit gates

Host tests of the look table, twin, ripple sheet and shared governor; VisualCore tests and the public API baseline;
parity, stills, safety, fallback and leak tests on iOS 27.2 and 26.5; CI command locally; the reference regression in
two chunks (VisualCore changes); docs check; script tests; converge clean; seal and record.

## Proposed files (not yet built)

- VisualCore (shared, clarification 3): a frame-time governor in VisualCoreDiagnostics, the base lighting CPU twin in
  VisualCoreShaderSource and `GLSL/vc/lighting.glsl` in VisualCoreRendering, with tests and README entries.
- `Packages/ExperiencesRound03/RippleClockwork/Scene/RippleClockworkLook.swift` — look settings, table, digest,
  refusals.
- `Packages/ExperiencesRound03/RippleClockwork/Scene/ClockShading.swift` — the CPU twin of the Ripple part classes.
- `Packages/ExperiencesRound03/RippleClockwork/Scene/ClockRippleSheet.swift` — ripple heights, colours and mesh.
- `Packages/ExperiencesRound03/RippleClockwork/SceneTests/RippleClockworkLookTests.swift` — host tests.
- `Packages/ExperiencesRound03/RippleClockwork/Experience/RippleClockworkShaders.swift` — the GLSL sources.
- `Packages/ExperiencesRound03/RippleClockwork/Experience/RippleClockworkLitDrawing.swift` — lit drawing and glow.
- `Packages/ExperiencesRound03/RippleClockwork/ExperienceTests/RippleClockworkLookParityTests.swift` and
  `RippleClockworkLitStillTests.swift` — simulator parity, stills, safety, fallback and leaks.

## Assumptions

- Colour roles are those of R03-G02-04 (clarification 4); the clear colour stays black; the ripple sheet's spectrum is
  new to this feature.
- The shared emissive pass and flash limit are sufficient; no new post-processing pass is needed.
- Frame budget for the governor: 16.7 ms (60 frames per second); device thresholds are confirmed in the device
  campaign.
- Stills are simulator evidence only; device appearance and performance wait for the device campaign.
