# Feature Specification: R03-G01-05 — Harmonic Helix: GLSL lighting and post-processing visual signature

**Feature Branch**: `r03-g01-05-glsl-lighting-and-post-processing-v` (spec directory only; work on `main`)

**Created**: 2026-12-03

**Status**: Draft

**Ledger gate**: R03-G01-05 (migration ledger, game feature of experience R03-G01) · FR-R03G0105-###,
SC-R03G0105-###, T-R03G0105-###

**Input**: the archived R03-G01-05 `/speckit-specify` prompt (round3.md line 1480) with the canonical overrides of the
invocation. Feature contract: "Implement original GLSL ES shader pipeline, real renderer hero scenes, safe bloom,
adaptive visual quality." Hero art: "spinning luminous helices form a suspended braid; analytic oscillators, Fourier
curve meshes, interference heightfields and emissive color." Math basis: u(t) = Σ Aᵢ sin(ωᵢ t + φᵢ) and 3D path
sampling with quantized ratios and phases.

Canonical overrides:

- **Packaging (ADR-0009).** This feature adds sources to the existing `HarmonicHelixScene` and
  `HarmonicHelixExperience` targets of `Packages/ExperiencesRound03` (experience R03-G01 only). It adds no app target,
  bundle identifier, scheme or store listing, and the app does not link the experience before its integration gate
  X-R03-G01. The experience is premium; entitlement comes from the shared purchase controller, and nothing in this
  feature touches it.
- **No new renderer.** Everything is drawn through the existing OpenGL ES → ANGLE → Metal path with the shared
  adapters: the shader mesh drawing of VisualCoreRendering, the shared GLSL library (`vc/surface.glsl`,
  `vc/color.glsl`), and the shared emissive post-processing pass with its flash limit (VisualCoreEffects). A shared
  piece is changed only after a failing test and an ADR.
- **Device-only items:** frame time, thermal behaviour and the look on D1–D3 (after ImplementationLock-100).
  **Owner-only items:** none.
- **Prior completions (traceability, the last two):**
  - R03-G01-03 (pass 2026-12-03): the 100-level curriculum (bundled, pinned digest; each entry a level and a witness).
  - R03-G01-04 (pass 2026-12-03): `HarmonicHelixSceneCompiler` (closed spiral tubes, ring tori, volume capsules and
    start markers per tier, colour roles, a pinned scene digest), `HelixSceneFraming` (still camera) and the iOS
    `HarmonicHelixGeometryDrawing` (unlit, with depth, five GL stills per runtime).
- **Shared features reused (never forked):** R03-F05 `vc_rimEmission` and `vc_thinFilm` with their CPU twin
  `SurfaceShading`; R02-F07 emissive pass (bright extraction, blur, exposure, tone map) and `flashLimit`; the R02-F06
  variant machinery (`DefineSet`, `ShaderVariantSet`); `ShaderMeshRenderer`; `StillCapture`.

## Clarifications

### Session 2026-12-03

Resolved autonomously (owner rule: no routine questions), recommended option first; rejected alternatives recorded.

- Q: How does a spiral's emission reach the glow when the shared effect scene target holds 8-bit sRGB colour? → A:
  every part shader writes sRGB-encoded colour of at most 1.0 per channel; the glow comes from luminance alone. The
  shared prefilter keeps light above `threshold` with a soft knee from `threshold · (1 − knee)`; the look uses
  threshold 0.55 and knee 0.5 (soft start 0.275). Spirals mix their colour role towards white in an emissive core
  (gain `spiralCore`) so that their brightest fragments reach luminance ≥ 0.7; rings, volumes and markers are capped
  at luminance 0.25, below the soft start, so they never glow. Rejected: a half-float scene target (the shared
  `EffectScene` target is 8-bit; changing it needs an ADR and doubles memory); a separate glow-layer draw of the
  spirals (a second geometry pass per frame).
- Q: Which tone map and exposure does the composite use? → A: tone map 0 (clamp) and exposure 0, because the input
  is already at most 1.0 and the colour roles must keep their hues; Reduce Flashing halves `intensity` only. Rejected:
  ACES (shifts the cyan and magenta roles' hues by more than 15°) and Reinhard (dims the whole frame).
- Q: Where do the governor's frame times come from, and is its tier kept between sessions? → A: from the frame
  interval the presenter already receives (`FrameInfo.delta`), fed to the pure governor; the tier is not persisted:
  each session starts at the tier the presenter picks for the device class (catalog quality level), and tests feed
  synthetic traces. Rejected: GPU timer queries (not available on every runtime, R03-F02) and persisting the tier
  (a slow first session would degrade every later one).
- Q: How is GPU/CPU shading parity measured? → A: as in R03-F05: a full-screen test program evaluates the same GLSL
  shading function over a 64 × 64 grid of normal angle × view angle for each part class, read back and compared with
  the CPU twin per 8-bit channel (tolerance 2/255). Stills are checked separately for luminance order, hue and glow
  band. Rejected: comparing whole stills with a CPU rasteriser (rasterisation and blur rounding would dominate the
  error).
- Q: Must the lit stills be byte-identical across iOS 27.2 and 26.5? → A: no; each runtime's PNGs and SHA-256 are
  stored, and the test requires every pixel to differ by at most 2/255 per channel between the runtimes' images of the
  same level (checked by the lead from the stored PNGs). The look-table digest must be equal everywhere. Rejected:
  byte equality (the blur's float rounding is not guaranteed equal across runtimes; R03-G01-04's unlit stills
  happened to be).

## Product meaning

The look is what makes Harmonic Helix recognisable: dark space, one to three spirals that glow like lit filaments with
a soft halo, pale iridescent rings that catch the light as the spirals pass through them, and dull red forbidden
volumes that read as danger without glowing. This feature lights the meshes of R03-G01-04, adds the glow, and keeps
the picture safe (no flashing) and affordable on every quality tier. The picture only portrays the truth: nothing in
the shading changes what the rules judge.

## User Scenarios & Testing *(mandatory)*

### User Story 1 - Lit, luminous spirals (Priority: P1)

The player sees each spiral as a lit, glowing filament in its colour role, with a brighter rim, against a dark
background; rings look pale and iridescent; volumes look matte dark red.

**Why this priority**: this is the hero art and the game's identity.

**Independent Test**: draw the five curriculum stills (hh-001, hh-021, hh-041, hh-061, hh-081) through the GL path at
tier 0 and measure the colours of each part class against a CPU reference of the same shading.

**Acceptance Scenarios**:

1. **Given** a compiled scene at tier 0, **When** it is drawn lit, **Then** each spiral's mean hue is within 15° of its
   colour role's hue (SC-002) and the mean luminance order is spiral > ring > volume > background.
2. **Given** a grid of normals and view directions, **When** the GPU shading and its CPU twin are evaluated, **Then**
   they agree within 2/255 per 8-bit channel.
3. **Given** the scene's lights, **When** a part faces away from the key light, **Then** it is still visible (ambient
   term) and never pure black.

### User Story 2 - Safe glow (Priority: P1)

Bright parts get a soft halo, but the glow never washes out the frame and never flashes.

**Why this priority**: bloom is the signature, and photosensitive safety is not optional.

**Independent Test**: draw the stills with and without the glow and compare pixels outside the spiral silhouettes;
animate the spin over a short tick range and measure the frame-to-frame luminance change.

**Acceptance Scenarios**:

1. **Given** tier 0, **When** the glow runs, **Then** the 4-px band outside the spirals' silhouettes gains at least 0.02
   mean linear luminance over the same frame without glow, and the background farther than 16 px from every part stays
   below 5 % luminance.
2. **Given** the spin animation, **When** 60 consecutive ticks are drawn, **Then** no 8 × 8 pixel region flashes more
   than 3 times (a flash: opposing luminance changes of at least 0.1 each, darker state below 0.8).
3. **Given** the player's Reduce Flashing preference (shared), **When** it is on, **Then** the glow intensity is
   halved and the shared flash limit pass runs.

### User Story 3 - Adaptive quality (Priority: P1)

On every quality tier the game keeps the same identity at a lower cost; when frames run slow it steps down a tier and
steps back up when they recover, without flicker.

**Why this priority**: the same app runs on every supported device; a slow frame must cost quality, not playability.

**Independent Test**: feed a CPU quality governor synthetic frame times and check its tier sequence; draw one still per
tier and check the look settings of each tier.

**Acceptance Scenarios**:

1. **Given** the look table, **When** tiers 0 … 3 are drawn, **Then** tier 0 has full shading and glow, tier 3 has no
   glow and no iridescence, and the colour roles are the same on every tier.
2. **Given** 30 frames over budget, **When** the governor runs, **Then** it steps down exactly one tier; **given** 120
   frames under 70 % of budget, **Then** it steps up one tier; it never moves more than one tier per 30 frames.
3. **Given** frame times that alternate above and below budget, **When** the governor runs, **Then** the tier does
   not change (hysteresis).

### User Story 4 - Same picture everywhere, separate from the truth (Priority: P1)

The same inputs give the same look settings everywhere, and drawing never changes the game state.

**Why this priority**: the visual regression and the rules depend on it.

**Independent Test**: a look digest over the tier's settings pinned on the host; stills hashed on iOS 27.2 and 26.5;
the play fingerprint before and after drawing.

**Acceptance Scenarios**:

1. **Given** tiers 0 … 3, **When** the look table is encoded, **Then** its digest equals the pinned value on host and
   both simulators.
2. **Given** a level being drawn, **When** frames are drawn, **Then** the play state's fingerprint is unchanged.

### User Story 5 - Real hero stills (Priority: P2)

The project keeps real screenshots of the lit, glowing scene as evidence, drawn by the GL renderer, not mock-ups.

**Why this priority**: evidence for the visual signature and the later visual regression (R03-G01-09).

**Independent Test**: the still test writes five PNGs per runtime with their SHA-256.

**Acceptance Scenarios**:

1. **Given** the five curriculum levels at their witness setting, tick 0, tier 0, **When** the still test runs with
   the write switch, **Then** five lit PNGs per runtime are stored with their SHA-256 under
   `docs/apps/harmonic-helix/stills-lit/`.

### Edge Cases

- A degenerate spiral drawn as a sphere (R03-G01-04) has well-defined normals and is lit like any spiral.
- A normal of zero length (never produced by the compiler) must not produce NaN colour; the shader guards it.
- A view-size change or context loss rebuilds programs and glow targets; nothing partial is drawn.
- The glow targets exceed the effect memory quota at a very large view: the shared effect renderer refuses the
  graph, passes the scene through without glow and records the error (`EffectScene.lastError`); at the largest
  supported view (2,048 × 2,732 px) every tier's graph fits the default quota (T-008).
- A shader compile failure on a runtime: the drawing falls back to the unlit drawing of R03-G01-04 and reports it;
  nothing crashes.
- Reduce Motion holds the spin tick (caller, R03-G01-07); a held tick still draws the full look.

## Requirements *(mandatory)*

### Functional Requirements

- **FR-R03G0105-001**: The parts MUST be lit with one directional key light, a hemisphere ambient term and a specular
  highlight, in linear light, in a GLSL ES program of the experience compiled through the shared shader path.
- **FR-R03G0105-002**: Spirals MUST add an emissive rim from the shared `vc_rimEmission` and an emissive core so that
  their peak linear value exceeds the glow threshold; rings MUST add the shared `vc_thinFilm` iridescence; volumes and
  markers MUST NOT emit.
- **FR-R03G0105-003**: The shading MUST have a CPU twin evaluated from the same look settings; GPU and twin MUST agree
  within 2/255 per 8-bit channel on a parity grid on both simulator runtimes.
- **FR-R03G0105-004**: The frame MUST pass through the shared emissive pass (threshold, knee, intensity, radius,
  quality, exposure, tone map) configured from the tier's look settings; no other post-processing is added.
- **FR-R03G0105-005**: Glow safety: the glow intensity MUST be at most 1.5, the knee's soft start MUST be above the
  luminance cap of rings, volumes and markers (0.25) and the background (0), and with Reduce Flashing the intensity
  is halved and the shared flash limit pass runs.
- **FR-R03G0105-006**: A look table MUST define tiers 0 … 3 (shading switches, glow parameters); colour roles are the
  same on every tier; tier 3 has no glow and no iridescence.
- **FR-R03G0105-007**: A quality governor MUST be a pure function of a frame-time history (the presenter's frame
  interval; not persisted): down one tier after 30
  consecutive frames over budget, up one tier after 120 consecutive frames under 70 % of budget, at most one change
  per 30 frames, within 0 … 3.
- **FR-R03G0105-008**: The look table MUST have a SHA-256 digest of a canonical encoding, pinned in tests and equal on
  host and both simulators.
- **FR-R03G0105-009**: Drawing MUST NOT change the play state (fingerprint unchanged) and MUST NOT feed back into the
  rules.
- **FR-R03G0105-010**: GPU programs and glow targets MUST belong to the GL context that made them; they MUST be
  rebuilt after context loss or resize and released on a memory warning, with no leaked GPU objects.
- **FR-R03G0105-011**: A shader build failure MUST fall back to the unlit drawing of R03-G01-04 and record the reason;
  invalid look settings (non-finite values, out-of-range glow parameters, a tier outside 0 … 3) MUST be refused with
  reason code `r3-g01.look`.
- **FR-R03G0105-012**: Five lit stills per runtime MUST be drawn off screen through the GL path and stored as PNG
  evidence with their SHA-256.

### Input schema (proposal)

`HelixLook` per tier: `tier` (0 … 3), `keyLight` (unit direction), `keyIntensity` (0 … 4), `ambientSky` and
`ambientGround` (linear RGB 0 … 1), `specularPower` (1 … 128), `specularIntensity` (0 … 1), `rimPower` (0.5 … 16) and
`rimIntensity` (0 … 4) (the shared ranges), `spiralCore` (emissive gain 0 … 4), `iridescence` (on/off),
`filmThicknessNm` (100 … 1,000), `filmIndex` (1.2 … 2.0), `glow` (nil for no glow, else threshold 0 … 16, knee 0 … 1,
intensity 0 … `glowCap`, radius 1 … 16, quality 0 or 1, exposure −4 … 4, tone map 0 … 2). `glowCap` = 1.5. Tier values
(clarification 1, 2):

| Tier | Specular | Iridescence | Glow (threshold, knee, intensity, radius, quality) |
|---|---|---|---|
| 0 | on | on | 0.55, 0.5, 1.0, 8, half |
| 1 | on | on | 0.55, 0.5, 0.9, 6, half |
| 2 | on | on | 0.55, 0.5, 0.8, 4, quarter |
| 3 | on | off | none |

Exposure 0 and tone map 0 on every tier with glow.

### Key Entities

- **HelixLook**: the look settings of one tier (above). **HelixLookTable**: the four tiers and their digest.
- **HelixQualityGovernor**: tier, budget, frame-time history counters; pure stepping rule.
- **HelixShading (CPU twin)**: the colour of a part class for a normal, view direction and look.
- **HarmonicHelixLitDrawing** (iOS): draws a scene snapshot lit, through the glow, owning its GPU objects.

## Success Criteria *(mandatory)*

### Measurable Outcomes

- **SC-R03G0105-001**: GPU shading equals its CPU twin within 2/255 per channel over a 64 × 64 parity grid for each
  part class on 2 of 2 simulator runtimes.
- **SC-R03G0105-002**: In 5 of 5 tier-0 stills the mean luminance order is spiral > ring > volume > background, and
  every spiral's mean hue (HSV hue of the mean sRGB-encoded colour of its masked pixels) is within 15° of its colour
  role's hue.
- **SC-R03G0105-003**: In 5 of 5 tier-0 stills, drawn for this measure at the phone width (1,290 × 1,290 px), the glow
  raises the mean linear luminance of the 4-px band outside spiral silhouettes by at least 0.02 over the same still
  without glow, and the
  background farther than 16 px from every part stays below 5 % luminance; at tier 3 the band is unchanged.
- **SC-R03G0105-004**: Over 60 animated ticks (one second at 60 frames per second), no 8 × 8 region shows more than 3
  flashes (opposing changes of at least 0.1 linear luminance each, darker state below 0.8; WCAG 2.x general flash
  threshold); with Reduce Flashing the glow intensity is half and the shared flash limit pass runs.
- **SC-R03G0105-005**: The governor gives the expected tier sequence on 6 synthetic frame-time traces (steady slow,
  steady fast, recovery, alternating, spike, floor and ceiling).
- **SC-R03G0105-006**: The look-table digest is equal on 3 of 3 platforms (host, iOS 27.2, iOS 26.5).
- **SC-R03G0105-007**: At least 5 invalid look settings are refused with `r3-g01.look`; a forced shader failure draws
  the unlit fallback; 0 leaked GPU objects after release; 0 changes to the play fingerprint.
- **SC-R03G0105-008**: 5 lit stills per runtime are stored with their SHA-256 and differ between the runtimes by at
  most 2/255 per channel; the lit frame's GPU cost is measured on
  devices only (device campaign), never claimed from the simulator.

## Replay, invalid actions, UI and limits

- **Replay**: a replay gives (setting, tick) per step; each frame is recompiled and drawn with the same look, so a
  replay looks the same; the look does not depend on wall-clock time.
- **Invalid action**: refused by the rule kernel (R03-G01-01); the frame shows the unchanged state.
- **UI**: no controls; the quality tier is chosen by the governor (or a fixed tier in tests).
- **Limits**: glow intensity ≤ 1.5; glow targets within the shared effect quota (256 MiB); four tiers.
- **Memory**: beside the R03-G01-04 meshes, at a 1,290 × 2,796 px view a frame holds the effect scene target (about
  14 MB), an owned colour and depth target (about 29 MB) and, at tier 0, two half-size blur targets (about 14 MB);
  tier 2 uses quarter-size blur targets (about 3.6 MB) and tier 3 none. All are released on a memory warning.
- **Determinism**: the look, the shading and the governor use no time, randomness or noise; the spin tick is the only
  animation input.
- **Accessibility**: Reduce Flashing halves the glow and adds the flash limit; colour roles keep their hues on every
  tier, and the shapes stay distinguishable without colour (tube, torus, capsule).
- **Portability**: GLSL ES 3.0 through the shared expansion; no extension beyond those R03-F02 proved on both runtimes.
- **Originality and licensing**: the shaders and look are written for this game from the shared library; no asset,
  texture, font or third-party shader is added.
- **Paid content, privacy, no ads**: no network, purchase, tracking or advertising code.

## Counterexamples (real cases the look must catch)

1. A glow threshold below the background's linear value lights the whole frame (washout); the threshold is bounded
   above the background.
2. Tone mapping applied twice (once in the part shader, once in the pass) dims the frame; only the pass tone maps.
3. Normalising a zero vector in the fragment shader gives NaN, which the blur spreads into a black blot; the shader
   guards it.

## Impossible states

A tier outside 0 … 3; a glow intensity above the cap; a lit frame that changes the play fingerprint; a look digest
that differs between platforms; a GPU object kept after release.

## Rejection as a duplicate

This feature is rejected if it duplicates R03-F05 surface functions, the R02-F07 emissive pass or the flash limit:
it calls them; a new shared shading term goes to VisualCoreRendering only with a CPU twin, tests and an API baseline
update.

## Exit gates

Host tests of the look table, twin and governor; parity, stills and leak tests on iOS 27.2 and 26.5; CI command
locally; the reference regression in two chunks if VisualCore changes; docs check; script tests; converge clean; seal
and record.

## Proposed files (not yet built)

- `Packages/ExperiencesRound03/HarmonicHelix/Scene/HarmonicHelixLook.swift` — look settings, table, digest, refusals.
- `Packages/ExperiencesRound03/HarmonicHelix/Scene/HelixShading.swift` — the CPU twin.
- `Packages/ExperiencesRound03/HarmonicHelix/Scene/HelixQualityGovernor.swift` — the governor.
- `Packages/ExperiencesRound03/HarmonicHelix/SceneTests/HarmonicHelixLookTests.swift` — host tests.
- `Packages/ExperiencesRound03/HarmonicHelix/Experience/HarmonicHelixShaders.swift` — the GLSL sources.
- `Packages/ExperiencesRound03/HarmonicHelix/Experience/HarmonicHelixLitDrawing.swift` — lit drawing and glow.
- `Packages/ExperiencesRound03/HarmonicHelix/ExperienceTests/HarmonicHelixLookParityTests.swift` and
  `HarmonicHelixLitStillTests.swift` — simulator parity, stills, safety, fallback and leaks.

## Assumptions

- Colour roles are those of R03-G01-04 clarification 3; the clear colour stays black.
- The shared emissive pass and flash limit are sufficient; no new post-processing pass is needed.
- Frame budget for the governor: 16.7 ms (60 frames per second); device thresholds are confirmed in the device
  campaign.
- Stills are simulator evidence only; device appearance and performance wait for the device campaign.
