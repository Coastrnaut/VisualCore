# Feature Specification: R03-G18-05 — Wavefront Weaver: GLSL lighting and post-processing visual signature

**Feature Branch**: `r03-g18-05-glsl-lighting-and-post-processing-v` (spec directory only; work on `main`)

**Created**: 2026-12-26

**Status**: Draft

**Ledger gate**: R03-G18-05 (migration ledger, game feature of experience R03-G18) · FR-R03G1805-###,
SC-R03G1805-###, T-R03G1805-###

**Input**: the archived R03-G18-05 `/speckit-specify` prompt (round3.md line 19585) with the canonical overrides of
the invocation. Product intent: "Place wave sources so peak interference draws a target contour." Feature contract:
"Implement original GLSL ES shader pipeline, real renderer hero scenes, safe bloom, adaptive visual quality." Hero
art: "expanding translucent wave shells converge into bright nodes; Analytic oscillators, Fourier curve meshes,
interference heightfields and emissive color." Math foundation: "u(t)=Σ A_i sin(ω_i t+φ_i) and 3D path sampling;
quantize ω_i ratios and phases." Solver basis: "bounded integer-frequency enumeration + adaptive swept-segment
collision." In this game (R03-G18-01, committed) source s at cell p with phase φ arrives at cell c with index
a = ((12 ÷ λ) · |p − c|₁ + φ) mod 12; the intensity is Σₛ table[aₛ] on the cosine table [8, 7, 4, 0, −4, −7, −8, −7,
−4, 0, 4, 7] (`WavefrontWeaverField.cosineTable`, WavefrontWeaverField.swift:173), so it lies in −8n … 8n for n
sources; a cell is a **bright node** exactly when every arrival is 0 (intensity 8n). A target is lit or dark, a
forbidden cell burning or quiet (`WeaveMarkState`, :76; letters l, d, b, q :87); the level is **woven** when every
target is lit and no forbidden cell burns (`physicalJudge` :224; `judge` :214 says `impossible` on a
`certifiedImpossible` level; texts `woven`, `impossible`, `unwoven:<missing>:<burning>`, `WeaveJudgement.canonicalText`
:138).

**Source provenance**: the archived specify prompt of R03-G18-05 (`python3 scripts/planning_index.py prompt --feature
R03-G18-05 --stage specify`); the R03-G18 design in `docs/archive/planning/rounds/round3.md` §5.18.4 (lines 19229 …
19233: "a 3- or 4-stop analytical palette, thin edge emissive lighting, … soft bloom in GLES3-safe framebuffer
passes"; its pipeline line asks for "carefully sorted translucent geometry"); `docs/catalog/experience-catalog.json`
(R03-G18, family "Wave mathematics", premium; numeric risks "phase wrapping, singular derivative, aliased camera under
grazing views"; geometry "interference color and normal-based emission"); the committed Wavefront Weaver targets of
R03-G18-01 … 04 (all recorded pass); the recorded lit look of Color Vaults (R03-G16-05, pass 2026-12-26, the pattern
of this spec) and the clarified look of Photon Orchard (R03-G17-05, specify and clarify only, 2026-12-26); the shared
code of VisualCore and VisualCoreRendering read at HEAD `21366947c`. Counts below marked "(drafting model)" were
computed while drafting from the committed curriculum resource and the field's rule text; the plan writes this
gate's own model (§Model predictions) and re-derives every one of them.

Canonical overrides:

- **Packaging (ADR-0009, Auto-Creator.md §21).** This feature adds sources to the existing `WavefrontWeaverScene` and
  `WavefrontWeaverExperience` targets of `Packages/ExperiencesRound03` (Package.swift:229–256 at `21366947c`;
  experience R03-G18 only). It adds no app target, bundle identifier, XcodeGen scheme or per-game store listing, and
  no presenter, registration or `project.yml` link: Wavefront Weaver becomes a registered candidate at R03-G18-10 and
  is integrated at X-R03-G18. The experience is premium; entitlement comes from the shared purchase controller, and
  nothing here touches it. The source's price, "no IAP" and per-round device text is ignored. No advertising of any
  kind, no network, no tracking.
- **No new renderer.** Everything is drawn through the existing OpenGL ES → ANGLE → Metal path with the shared
  adapters: the keyed lit part drawing and its lifecycle in VisualCoreRendering, the shared GLSL library under
  `GLSL/vc/`, and the shared emissive pass with its flash limit inside the shared `EffectScene`. Nothing in
  `Vendor/angle` or `External/projectm-ios` is touched.
- **Maximal reuse (CLAUDE.md rule 13, owner ruling 2026-12-03).** Every lit piece the earlier looks lifted is used as
  it is (§Reuse), the R03-G16-05 lamp term included. The one capability this game needs that no shared piece offers,
  translucent classes in the shared lit part drawing (the shells), is proposed as a shared lift (open point 1);
  nothing game-specific moves.
- **Shaders only portray truth.** Gameplay truth is the CPU-deterministic core (R03-G18-01 … 03), serialised apart
  from render snapshots (R03-G18-04). The look reads the snapshot's records (sources, shells, marks, nodes, the field
  line of every cell's intensity, the judgement text) and the curriculum entry's palette and variety; it never
  computes an arrival, a node, a mark state or a verdict and never writes back.
- **Device-only items:** frame time, thermal behaviour, memory, translucency overdraw cost and the look on D1–D3,
  after ImplementationLock-100. **Owner-only items:** none.
- **Prior completions (traceability, the last two):**
  - R03-G18-03 (pass, commit `acc2894e1`): the stored 100-level curriculum `WavefrontWeaverCurriculum.json` (ww-001 …
    ww-100, five bands of 20, file SHA-256 `650dd09b…`, catalog digest `83abe769…`); each entry carries its level,
    its one weaving `target` state, the witness moves, a `palette` (shallows 26, aurora 22, lagoon 18, abyss 17,
    twilight 17; drafting model) and three `variety` values (`WeaveCurriculumEntry.palette`
    WavefrontWeaverCurriculum.swift:538, `.variety` :540; `WavefrontWeaverCompiler.varietySpec`
    WavefrontWeaverCompiler.swift:1172–1183: scope "r03-g18", palettes shallows, lagoon, twilight, abyss, aurora;
    nodeGlow 0.8 … 1.2 "bright-node emission", shellOpacity 0.85 … 1.15 "wave-shell transparency", wavePace 0.9 … 1.1
    "wave animation pace"). No curriculum entry is `certifiedImpossible`.
  - R03-G18-04 (pass 2026-12-26, record commit `aa90e49d6`; scene `8fdb4372d`, experience `340d4c9bf`):
    `WavefrontWeaverSceneCompiler` (WavefrontWeaverSceneCompiler.swift:20; `cellCentre` :36, `compile` :45, `camera`
    :59, the internal `crestShell` :105 and `shellsMesh` :218) and `WavefrontSceneCache` (:547) build a
    `WavefrontSceneSnapshot` (WavefrontWeaverScene.swift:201) whose parts are, in order (`WavefrontPartKind` :14),
    ground 0 (the bed), rocks 0 (when the level has rocks; one bevelled block per rock), marks 0 (per target a round
    ring, then per forbidden cell a square frame, on the cell's floor), source k (body: a ball when the source moves, a
    block when anchored; the closed oscillator tube whose crest points along the phase; the hand, a ball when the dial
    turns, a block when locked), shells k (per crest radius, per octant facet a 0.03-thick slab, in radius then octant
    order) and nodes 0 (one bead 0.38 above every node cell). Its records (`WavefrontSourceRecord` :50,
    `WavefrontShellRecord` :84 with `radii` and `facets`, `targets`, `forbidden`, `nodes` :221, `intensities` :223,
    `judgement` :225) are read from the field. `WavefrontSceneDetail.table` (:154) has four detail rows, one per tier.
    The iOS `WavefrontWeaverGeometryDrawing` (WavefrontWeaverGeometryDrawing.swift:53) draws six flat colour roles
    (`color(_:)` :109) through the shared `PartMeshDrawing`; ten GL stills (ww-001, ww-021, ww-041, ww-061, ww-081 per
    runtime) are stored under `docs/apps/wavefront-weaver/stills/<runtime>/` with `SHA256SUMS`. Its clarify Q14 gave
    the interference heightfield's portrayal to this gate (interference colour on the shells; no heightfield mesh).
  - Parallel, not a dependency: R03-G17-05 (Photon Orchard's look, clarified, not built) proposes the shared lift
    `LitShading.levelled` / `vc_litLevelled` in `vc/level.glsl`. This look does not need it (open point 5); if it is
    installed before this gate's plan, the plan's copy check re-reads it.

## Reuse (shared pieces, never forked)

Read at HEAD `21366947c`; all are used as they are:

| Piece | Where | Use here |
|---|---|---|
| `LitLight`, `LitShading.base`, `specular`, `luminance`, `capLuminance`, `fitted`, `encode`; `vc/lighting.glsl`, `vc/fit.glsl` | VisualCoreShaderSource/LitShading.swift:32, :97, :113, :126, :156, :170, :187 | key, ambient, specular, caps, fit, sRGB |
| `LitShading.lamp`; `vc/lamp.glsl` `vc_litLamp` (R03-G16-05 lift) | LitShading+Lamp.swift:24 | node beads, rings, oscillators, hands, warn |
| `GlassShading.tint`, `colour`; `vc/glass.glsl` | GlassShading.swift:55, :65 | shell glass with its thin edge rim (no film), ball bodies |
| `SurfaceShading.rimEmission` | SurfaceShading.swift (inside `GlassShading.colour`) | the shells' thin edge emission |
| `HueWheel.z12`, `linear(wrapping:)`; `vc/hue.glsl` `vc_hueWheel` | VisualCoreParameters/HueWheel.swift:24, :107 | the four source hues (integer steps) |
| `TravellingWave.gain`; `vc/wave.glsl` | VisualCoreParameters/TravellingWave.swift:30 | the outward shell pulse and the oscillator chase |
| `RadialGradient`, `color(at:)`; `vc/radial.glsl`; `RadialBackdropFrame` | RadialGradient.swift:39, :76; RadialBackdropFrame.swift:12 | the palette backdrop |
| `VertexCode.coded`, `uncoded`, `code(uvx:scale:)`, `VertexCodeRun`; `vc/code.glsl` | VisualCoreScenes/VertexCode.swift:71, :47, :113, :25 | source piece codes (body, oscillator, hand) and shell radius codes |
| `GlowSetting`, `graph(reduceFlashing:)`; `EffectScene.glowWrapped` | VisualCoreEffectsGraph/GlowSetting.swift:28, :119; VisualCoreEffects/EffectSceneGlow.swift:20 | the safe bloom and the flash limit |
| `LookEncoding`, `LookConstant`, `FieldRangeCheck`, `UniformArrayPadding` | VisualCoreMath/LookEncoding.swift:14; LookConstant.swift:10; FieldRangeCheck.swift:9; VisualCoreShaderSource/UniformArrayPadding.swift:8 | look digest, refusals, uniform arrays |
| `FrameTimeGovernor` | VisualCoreDiagnostics/FrameTimeGovernor.swift:30 | adaptive quality tier |
| `LitPartDrawing`, `LitProgramSource`, `LitProgramUniforms`, `LitDrawingLifecycle`, `LitPartRenderScene`, `GlowLitScene`, `CodedPartCache`, `ShaderProgram.setIfPresent(_:vec4Floats:)` | VisualCoreRendering: LitPartDrawing.swift:96, :34; LitProgramUniforms.swift:22; LitDrawingLifecycle.swift:28; LitPartRenderScene.swift:81; VisualCoreEffects/GlowLitScene.swift:16; CodedPartCache.swift:20; ShaderProgram.swift:189 | the lit drawing, its lifecycle, fallback, coded-copy cache and uniform arrays |
| `StillProbe`, `ParityRun`, `ProjectedCoverage`, `CoverageLayers.glowBand`, `FlashCounter` | StillProbe.swift:23; ParityRun.swift:57; VisualCoreScenes/ProjectedCoverage.swift:21; CoverageLayers.swift:104; VisualCoreTestSupport/FlashCounter.swift:8, :64 | stills, parity, masks, flashes |
| `LatticeLayout.cellCentre` (R03-G18-04 lift) | VisualCoreScenes/LatticeLayout.swift | the forward layout whose inverse finds a fragment's cell (clarification 2) |

Not used: `vc/glassfilm.glsl` and the thin film (Color Vaults, Photon Orchard and Polar Waveglass shimmer with films;
Wavefront Weaver's glass is clear with a rim, one of its distinguishing marks), `HueGlyphClue` (no hue clue is
needed: no rule here depends on a hue).

## Clarifications

### Session 2026-12-26 (specify; decisions recorded autonomously)

Resolved autonomously (owner rule: no routine questions), recommended option first; rejected alternatives recorded.
Camera, gesture, persistence and level-catalog questions belong to R03-G18-06 … 08 and R03-G18-03 and are not
applicable here. The five decisions that change shared code or the look's identity are listed again in §Open points
for clarify with their alternatives.

- Q1: How does a fragment know which piece of a source, or which shell radius, it belongs to? → A: by a coded copy of
  two part kinds through the shared `VertexCode` (scale 16, uv.x), with runs from the R03-G18-04 merge order and the
  shared builders' exact vertex counts: source k code 0 for the body (4g² + 1 vertices for a ball, 6(2b + 2)² − 4 for
  a block), 1 for the oscillator ((N + 1)(n + 1), N samples, n sides) and 2 for the hand (as the body's shapes at
  their sizes); shells k code i for the i-th drawn radius (the sum over its facets of 6 · points, from the internal
  `crestShell` in radius then octant order; at most 6 radii). Ground, rocks, marks and nodes parts are uncoded: their
  fragments find their state by cell (Q2). Totals that do not match the part's vertex count are the edge case "part
  codes cannot be built". Rejected: one part per piece or radius (up to 4 · 3 + 4 · 6 more draw calls) and codes for
  marks and nodes (a node part holds up to 32 beads, past the scale 16, and the cell lookup already gives the state).
- Q2: How do the states reach the shader? → A: as per-draw uniforms read from the snapshot's records only. Per source
  draw `u_source` (hue step, phase φ, anchored, locked; the source's world centre); per shells draw `u_shell` (the
  source's hue step, the drawn radius count, the source's world centre); for the whole scene `u_lattice` (size s_x,
  s_y, s_z, source count n), `u_field[16]` (64 values: every cell's intensity ÷ 8n from the records' field line, in
  cells order, x fastest, padded by `UniformArrayPadding`), `u_marks[16]` (64 values: 0 no mark, 1 lit target, 2 dark
  target, 3 quiet forbidden, 4 burning forbidden, from the marks records) and `u_woven` (judgement text "woven").
  A fragment's cell is the inverse of the shared layout: lattice (x + (s_x − 1) ÷ 2, (s_y − 1) ÷ 2 − z, y − 0.70)
  from world (x, y, z), rounded half up and clamped to the lattice (`LatticeLayout.cellCentre` with lift 0.70,
  `WavefrontWeaverSceneCompiler.layerLift`); every object shape lies within 0.40 across and 0.46 up or down of its
  cell centre (R03-G18-04 FR-002), so marks, rocks, beads and sources always find their own cell, and a shell
  fragment finds the cell it passes through. A state change is a uniform only: a move or turn rebuilds no mesh the
  R03-G18-04 cache would keep. Rejected: arrivals or intensities computed in GLSL (shaders only portray truth) and the
  inverse layout lifted now (one consumer; the plan's copy check lifts it beside `LatticeLayout.cellCentre` if another
  look or scene inverts the layout).
- Q3: Which parts glow, and in which colours? → A: only the truth that matters glows: every node bead, and, only
  when the level is woven, the target rings (the contour ignites). A node bead is a pearl lamp at nodeCore · nodeGlow
  that reaches the glow; a bead on a burning forbidden cell is the fault and is tinted warning red, capped at 0.25,
  never emitting. A lit target ring is a pearl lamp capped at 0.25 while unwoven and uncapped (ringCore) when woven; a
  dark ring is a dim pearl lamp capped at 0.07 (below a lit ring, above the bed); a quiet frame is lit steel (0.07);
  a burning frame warning red (0.25, never emitting). Shells are clear glass with a thin edge rim, translucent,
  coloured by a 3-stop analytical palette of the interference value v = I ÷ 8n of the cell the fragment passes
  through (trough indigo at v = −1, still water at 0, pale crest at 1), tinted towards the source's hue by
  shellHueShare, capped at 0.25 and never emitting; their opacity rises with v (alphaFloor at a trough, full at a
  crest) and is scaled by the entry's shellOpacity. Oscillators are lamps of their source's hue capped at 0.25 with a
  bright spot that circles the ring (the chase, Q4); a ball body is frosted glass tinted towards its source's hue
  (capped 0.20), a block body lit steel tinted 0.2 towards it (0.07); a turnable hand a frosted lamp (0.25), a locked
  hand lit steel (0.07); the bed and rocks are dark (0.07). Rejected: glowing shells (four sources' crossing shells
  would bloom into one blur and hide the nodes), a uniform crest colour on every shell (counterexample 2), brightness
  by |intensity| (counterexample 3) and glowing warnings (a burning cell would bloom like a node, counterexample 1).
- Q4: What moves, and how? → A: two beat-driven terms from the shared `TravellingWave`, both from an integer beat
  (frame index modulo the beat period), never wall-clock time, both held at beat 0 by Reduce Motion: (a) the
  **outward pulse**: a shell's emission is multiplied by the gain at position (i + 0.5) ÷ R (i its radius code, R
  the drawn radius count) with length pulseLength · wavePace, so a soft brightening runs outward from the source
  through its shells, one after another (the "expanding" shells; the geometry stays where the truth puts it); (b)
  the **oscillator chase**: the ring's emission is multiplied by the gain at position θ ÷ 2π − φ ÷ 12 (θ the
  fragment's angle about the source centre, measured as the mesh's θ: (sin θ, −cos θ) in world x and z), so at beat 0
  every ring's bright spot points along its phase, and sources of equal phase stay in step (the analytic oscillator
  u(t) = sin(ωt + φ) made visible). Node beads breathe only by the shared rhythm term. Rejected: moving the shell
  geometry (the shells are the crest surfaces of the truth at the reference tick, R03-G18-04 clarification 3), a
  pulse driven by wall-clock time (stills and replays would differ run to run).
- Q5: At which settings are the lit stills drawn? → A: the five curriculum levels of R03-G18-04's stills (ww-001,
  ww-021, ww-041, ww-061, ww-081) at their stored target states (every one woven, drafting model), tier 0, beat 0,
  256 × 256, stored per runtime under `docs/apps/wavefront-weaver/stills-lit/<runtime>/` with `SHA256SUMS`, each
  runtime's PNGs within 2/255 per channel of the other's; the dark-ring, burning-frame, fault-bead and unwoven-ring
  classes are checked on start states that show them: ww-058 start (every target lit, forbidden cell 1 burning,
  judgement `unwoven::1`) and ww-002 start (one target lit, two dark), drawn but not stored. Rejected: start states for
  the stored stills (the woven contour would not show) and byte equality across runtimes (the blur's rounding is not
  guaranteed equal). The stills come from the GL renderer on the two simulator runtimes; the host (macOS) has no GL
  drawing (`WavefrontWeaverExperience` links VisualCoreRendering on iOS only, Package.swift:243–249) and proves the
  twin, codes, states and digest.

## Product meaning

The look is what makes Wavefront Weaver recognisable: a small glass lattice floats in deep water-coloured night, and
the waves are the puzzle made visible. Every source wears a ring of light in its own hue whose bright spot circles
in time with its phase, so two sources in step visibly turn together. From each source thin translucent shells of
clear glass spread along the lattice's taxicab metric; a soft brightening runs outward through them, shell after
shell. Where a shell passes a cell, its colour tells how the waves meet there: deep indigo and nearly clear where they
cancel, still water where they half agree, pale and denser where they build. Where every source's crest meets, a
pearl bead shines through every shell: a bright node. Floor rings mark the target contour, dim until a node lights
them; square frames mark forbidden cells and turn warning red, without glowing, when a node burns there. When the
contour is woven, its rings ignite. This feature lights the meshes of R03-G18-04, adds translucency, the interference
colour of the field on the shells, the node glow, the mark states, the outward pulse and the oscillator chase, the
woven blaze, the backdrop and the glow, and keeps the picture safe (no flashing) and affordable on every quality tier.
The picture only portrays the truth: nothing in the shading changes what the rules judge.

## User Scenarios & Testing *(mandatory)*

### User Story 1 - Translucent shells over a glass lattice in deep water night (Priority: P1)

The player sees clear translucent shells spreading from each source, the sources' coloured rings, pearl node beads
that shine through every shell, floor rings and frames, dark rocks on a dark bed, and behind them a palette backdrop
brightest under the lattice that fades to black at the corners.

**Why this priority**: this is the hero art and the game's identity.

**Independent Test**: draw the five curriculum stills at their target states through the GL path at tier 0 and
measure each class's masked pixels (`ProjectedCoverage`); compare GPU shading with its CPU twin on a parity grid; draw
a bead behind a shell and a shell over the bed and compare the composite with the twin's blend.

**Acceptance Scenarios**:

1. **Given** a compiled scene at tier 0, a target state and pulse, chase and rhythm amplitudes 0, **When** it is
   drawn lit, **Then** node beads and woven rings are each brighter in mean luminance than shells, shells brighter
   than the bed, and every part brighter than the backdrop, over masks of at least 4 pixels; a part facing away from
   the key light is still visible (ambient), never pure black.
2. **Given** a grid of normals, view directions, interference values, hue steps, codes, mark states, angles and
   beats, **When** the GPU shading and its CPU twin are evaluated for each class and for the backdrop, **Then** they
   agree within 2/255 per 8-bit channel, alpha included.
3. **Given** a node bead behind a shell, **When** the frame is drawn, **Then** the bead's pixels equal the bead drawn
   without the shell (beads are drawn after the translucent pass and are never veiled), and a shell over the bed gives
   the premultiplied blend src + dst · (1 − α) of the twin within 2/255.

### User Story 2 - The interference field is readable on the shells (Priority: P1)

Each shell shows, cell by cell, how the waves of every source meet there: dark and clear at a trough, pale and dense
at a crest; only where every source's crest meets is there a bead.

**Why this priority**: "place wave sources so peak interference draws a target contour" is the puzzle; the player
must see where the waves build and where they cancel, not only where the shells are.

**Independent Test**: on the host, derive every cell's interference value and mark code from the records for the
start and target states of every curriculum level and compare with the field; in the twin, check the ramp's order.

**Acceptance Scenarios**:

1. **Given** a snapshot of n sources, **When** the field uniform is derived, **Then** cell c's value is exactly the
   records' intensity of c divided by 8n, in −1 … 1, and it is 1 exactly on the cells the records list as nodes.
2. **Given** two shell fragments of one source with the same normal and view in cells of values v1 < v2, **When**
   they are shaded, **Then** the one at v2 is at least as bright and at least as opaque (the ramp and the opacity are
   non-decreasing in v).
3. **Given** a move or turn, **When** the next frame is drawn, **Then** the new field, marks, source and woven values
   reach the shader as uniforms; the source and shells meshes are the R03-G18-04 cache's for that state.

### User Story 3 - Nodes, marks and the woven contour show the verdict (Priority: P1)

Node beads glow; a bead on a forbidden cell and its frame warn in red without glowing; lit target rings glow softly,
dark ones stay dim; a woven contour ignites.

**Why this priority**: the nodes on the targets are the goal and the marks its proof; the player must see which
targets are reached, which forbidden cell burns and when the contour is woven.

**Independent Test**: on the host, derive bead, ring, frame and woven states for the start and target states of
every curriculum level; in the target stills measure beads and rings; in the ww-058 and ww-002 start checks measure
the warn, dim and unwoven classes.

**Acceptance Scenarios**:

1. **Given** the records, **When** the mark and bead states are derived, **Then** a ring is lit or dark exactly when
   its target record is l or d, a frame quiet or burning exactly when its record is q or b, a bead is the fault class
   exactly when its cell is a burning forbidden cell, and the woven flag is exactly the judgement text "woven"; the
   derivation reads the snapshot's records only.
2. **Given** a level that is not woven, **When** it is drawn, **Then** no ring reaches the glow threshold, whatever
   its state; **given** a woven level, **Then** every ring (all lit) does.
3. **Given** a node bead at nodeGlow 0.8 or a woven ring, **When** it is shaded face-on in the CPU twin, **Then** its
   linear luminance reaches the glow threshold; **given** a fault bead, a burning or quiet frame, a dark or unwoven
   ring, a shell, an oscillator, a hand, a body, a rock or the bed, **Then** it stays at or below 0.25, below the soft
   start.

### User Story 4 - An outward pulse, a circling oscillator and a breathing glow, safely (Priority: P1)

A soft brightening runs outward through each source's shells; each ring's bright spot circles in time with its
phase; the beads get a soft halo, yet the glow never washes out the lattice and never flashes. Reduce Motion stops
the pulse and the chase; Reduce Flashing halves the glow.

**Why this priority**: the moving waves and the glow are the signature; photosensitive safety is not optional.

**Independent Test**: draw the stills with and without the glow and compare the band just outside the emitting
silhouettes; animate one beat period and count flashes per region; compare the chase spot's angle with the phase.

**Acceptance Scenarios**:

1. **Given** tier 0 and a woven state, **When** the glow runs, **Then** the 4-px band outside the beads' and the
   rings' silhouettes gains at least 0.02 mean linear luminance over the same frame without glow, and backdrop pixels
   farther than 16 px from every part stay below 5 % luminance.
2. **Given** the beat animation, **When** one full beat period is drawn, **Then** no 8 × 8 region flashes more than 3
   times in any 60-frame window (shared flash counter: two opposing changes of at least 0.1 whose darker state is
   below 0.8); **given** beat 0, **Then** every oscillator's chase gain is largest at θ = 2π φ ÷ 12.
3. **Given** Reduce Motion, **When** frames are drawn, **Then** the beat is held at 0 and two frames at different
   frame indices are byte-equal; **given** Reduce Flashing, **Then** the glow intensity is halved and the shared flash
   limit pass runs.

### User Story 5 - Adaptive quality, same picture everywhere, real hero stills (Priority: P2)

On every quality tier the game keeps its identity at a lower cost; the shared governor steps the tier with the frame
time. The same inputs give the same look everywhere, drawing never changes the game state, and the project keeps real
screenshots of the lit scene drawn by the GL renderer, not mock-ups.

**Why this priority**: the same app runs on every supported device; the visual regression (R03-G18-09) and the rules
depend on it.

**Independent Test**: a look digest pinned on the host and both simulators; one still per tier; the play fingerprint
before and after drawing; five lit PNGs per runtime with their SHA-256.

**Acceptance Scenarios**:

1. **Given** the look table, **When** tiers 0 … 3 are drawn, **Then** tier 0 has full shading, translucency, pulse,
   chase and glow; tier 3 has no glow, no pulse and no chase (translucency, the interference colour, the hues, the
   bead, ring and frame states, the woven blaze and the backdrop stay), and look tier t draws the scene compiled at
   tier t (`WavefrontSceneDetail.table`, four rows).
2. **Given** the shared governor, **When** frames run over budget or recover, **Then** the drawn tier follows its
   level (shared rule, unchanged), and the look table's digest equals the pinned value on 3 platforms.
3. **Given** the five still levels at their target states, beat 0, tier 0, **When** the still test runs with the
   write switch, **Then** five lit PNGs per runtime are stored with `SHA256SUMS` under
   `docs/apps/wavefront-weaver/stills-lit/`, and `WavefrontWeaverPlay.fingerprint` (WavefrontWeaverPlay.swift:202) is
   unchanged by drawing.

### Edge Cases

- A state without a node (53 of the 100 starts, R03-G18-04; drafting model agrees): no nodes part; the frame glows
  from nothing until a node appears; nothing divides by an empty array.
- A start with no shell at all (8 of the 100 starts, R03-G18-04): no shells part; no translucent pass is drawn.
- A single-source level (51 of 100): v = 1 on every crest cell of its source, so every crest cell is a node and has a
  bead; the ramp needs no second source.
- A shell with fractional crest radii (55 source readings over the witness settings, R03-G18-04 counterexample 1): it
  passes between cell centres; each fragment takes the value of the cell it passes through, which is never 1 for that
  source's crest there (no node); the shell is drawn faint and clear, as the field says.
- A trough cell (every arrival 6, intensity −8n; 66 readings over the witness settings, R03-G18-04): v = −1, the
  darkest and clearest shell colour, never a bead (counterexample 3).
- A shell fragment within the 0.0087 that a slab reaches past a lattice wall (R03-G18-04 bounds): the lookup clamps
  it to the wall cell; a fragment exactly on a cell boundary takes either neighbour, both of the shell's own values.
- A node on a rock or source cell (42 and 21 readings over the witness settings, R03-G18-04): the bead is drawn there
  like any other, through the shells.
- A node on a forbidden cell (ww-058 start, the only one among the 200 curriculum start and target states, drafting
  model): the fault bead and the burning frame, warning red without glow; the level is not woven.
- Four sources (rules maximum; no curriculum level has more than 3, drafting model): the fourth hue (step 1) is used
  only by fixtures such as `r03-g18-cube`.
- A `certifiedImpossible` level (fixture `r03-g18-cube`, not in the curriculum): the judgement is `impossible`, so no
  ring ignites; every other state is the physical one.
- A normal of zero length must not produce NaN colour; the shared base terms guard it. A fragment at the source's own
  centre (θ undefined) cannot occur on the oscillator (radius 0.30 from the centre); the twin defines θ = 0 there.
- A view-size change or context loss rebuilds programs, the GPU buffers of the coded copies and glow targets (the
  coded copies themselves are CPU data and are kept); nothing partial is drawn.
- The glow targets exceed the effect memory quota at a very large view: the shared effect renderer refuses the graph,
  passes the scene through without glow and records the error; at the largest supported view (2,048 × 2,732 px)
  every tier's graph fits the default quota (as in R03-G16-05).
- A shader compile failure on a runtime: the drawing falls back to the flat `WavefrontWeaverGeometryDrawing` of
  R03-G18-04 and records the reason; nothing crashes.
- The part codes cannot be built for a part: that part is drawn lit with `VertexCode.uncoded` (code 0 everywhere) and
  its count uniform set to 0, so every vertex takes the part's non-emitting case (source: the body class; shells:
  radius 0 at pulse gain 1); no false glow appears; the reason is recorded; every other part still draws lit.
- A level outside the curriculum: palette shallows and variety 1, 1, 1.
- A curriculum entry whose variety value lies outside its range (none in the stored curriculum: nodeGlow 0.805 …
  1.200, shellOpacity 0.863 … 1.147, wavePace 0.902 … 1.096, drafting model): the drawing uses the neutral variety
  1, 1, 1 and the throwing `WeaveVariety` initialiser names the refusal (`r3-g18.look`, "variety.<name>").

## Requirements *(mandatory)*

### Functional Requirements

- **FR-R03G1805-001**: The parts MUST be lit with one directional key light, a hemisphere ambient term and a specular
  highlight, in linear light, in GLSL ES programs of the experience compiled through the shared shader path; the base
  terms MUST be the shared `LitShading`/`vc/lighting.glsl`, the lamps the shared `LitShading.lamp`/`vc/lamp.glsl`, the
  glass the shared `GlassShading`/`vc/glass.glsl` and the source hues the shared `HueWheel.z12`/`vc_hueWheel` at
  integer steps (no game copy).
- **FR-R03G1805-002**: Shells MUST be drawn translucent with premultiplied alpha after every opaque class except the
  node beads, with depth test on and depth writes off, back faces culled, shells parts ordered far to near by their
  source's distance from the camera (ties by source index), through the shared lit part drawing (the lift of open
  point 1); node beads MUST be drawn after the shells and never be veiled by them. Every existing caller of the
  shared drawing MUST draw bit for bit as before.
- **FR-R03G1805-003**: A shell fragment MUST take the interference value v = I(c) ÷ 8n of the cell c it passes through
  (clarification 2) and be clear glass with a thin edge rim whose tint is the 3-stop ramp ramp(v) (trough at −1,
  still at 0, crest at 1) mixed towards its source's hue by shellHueShare, capped at 0.25; its opacity MUST be
  shellAlpha · shellOpacity · (alphaFloor + (1 − alphaFloor) · (v + 1) ÷ 2), capped at 1; its emission MUST carry the
  outward pulse of clarification 4.
- **FR-R03G1805-004**: A node bead MUST be an uncapped pearl lamp at nodeCore · nodeGlow that reaches the glow
  threshold face-on, except on a burning forbidden cell, where it MUST be the warn class capped at 0.25; a lit target
  ring MUST be a pearl lamp capped at 0.25 while the judgement is not "woven" and uncapped at ringCore (reaching the
  glow) when it is; a dark ring a dim pearl lamp capped at 0.07; a quiet frame lit steel capped at 0.07; a burning
  frame the warn class capped at 0.25, never emitting.
- **FR-R03G1805-005**: An oscillator MUST be a lamp of its source's hue capped at 0.25 whose core is oscCore times the
  shared `TravellingWave` gain at position θ ÷ 2π − φ ÷ 12 (the chase); a ball body MUST be frosted glass tinted
  towards the hue (capped 0.20), a block body lit steel tinted 0.2 towards it (0.07); a turnable hand a frosted lamp
  (0.25), a locked hand lit steel (0.07); the bed and rocks dark (0.07). Source k's hue MUST be `HueWheel.z12` step 6,
  9, 3 or 1 for k = 0 … 3.
- **FR-R03G1805-006**: Every animated term MUST come from an integer beat (frame index modulo the beat period), never
  from wall-clock time: the outward pulse with length pulseLength · wavePace, the chase, and the shared rhythm on the
  beads; Reduce Motion MUST hold the beat at 0.
- **FR-R03G1805-007**: Field, mark, source, shell and woven values MUST be derived from the snapshot's records and
  judgement text only and MUST reach the shader as uniforms (clarification 2); the source and shells parts MUST carry
  the codes of clarification 1 through the shared `VertexCode` (scale 16); the frame MUST be drawn over the shared
  radial backdrop (`RadialGradient`, `RadialBackdropFrame`) centred on the projection of the scene's bounds centre, in
  the level's palette (shallows, lagoon, twilight, abyss, aurora) and below 5 % luminance everywhere.
- **FR-R03G1805-008**: The shading MUST have a CPU twin evaluated from the same look settings (colour and opacity);
  GPU and twin MUST agree within 2/255 per 8-bit channel on a parity grid for every class and the backdrop on both
  simulator runtimes, and the translucent composite MUST equal the twin's premultiplied blend within 2/255.
- **FR-R03G1805-009**: The frame MUST pass through the shared emissive pass configured from the tier's shared
  `GlowSetting` with its Reduce Flashing rule (intensity halved, shared flash-limit pass); no other post-processing is
  added. A look table MUST define tiers 0 … 3 (pulse, chase, rhythm and glow per tier; light, palette, translucency,
  hues, states, caps and backdrops the same on every tier; tier 3 without glow, pulse or chase) whose levels equal the
  presenter's quality levels (`qualityTiers`, declared at R03-G18-06/07) and the four scene detail rows; the tier MUST
  come from the shared `FrameTimeGovernor` (unchanged), and the table MUST have a SHA-256 digest of its canonical
  encoding written with the shared `LookEncoding`, pinned in tests and equal on the host and both simulators.
- **FR-R03G1805-010**: Drawing MUST NOT change the play state (fingerprint unchanged) and MUST NOT feed back into the
  rules. Programs, coded copies and glow targets MUST belong to the GL context that made them, be rebuilt after a
  context loss or resize and released on a memory warning, with no leaked GPU objects, through the shared lit drawing
  and lifecycle; a shader build failure MUST fall back to the flat drawing of R03-G18-04 and record the reason.
- **FR-R03G1805-011**: Invalid look settings (non-finite values; a field outside its range; alphaFloor above 1; a
  shell opacity above 1 at the largest shellOpacity; pulse plus rhythm or chase plus rhythm amplitude above 0.8; a
  beat period outside 60 … 720; a backdrop channel above 0.05; a glow soft start not above 0.25; a tier outside 0 … 3;
  a variety value outside its curriculum range; part codes that cannot be built) MUST be refused with reason code
  `r3-g18.look`, the first failure named.
- **FR-R03G1805-012**: Five lit stills per runtime MUST be drawn off screen through the GL path and stored as PNG
  evidence with `SHA256SUMS` (the final render: backdrop, parts, translucent shells and the tier-0 shared emissive
  pass); the class order of SC-002 is measured on a second draw of the same frame before the glow pass; the
  photosensitive check MUST use the shared flash counter; the still and parity tests MUST use the shared
  `StillProbe`, `ParityRun` and `ProjectedCoverage`. Any piece a second game would copy MUST go to VisualCore with a
  CPU twin where it has GLSL, `///` docs, tests, an API baseline update and the reference regression (proposal: the
  translucent classes of the shared lit part drawing, open point 1).

### Input schema (proposal)

`WeaveLook` per tier: `tier` (0 … 3); the shared `LitLight`; `shellAlpha` (0 … 0.6), `alphaFloor` (0 … 1),
`shellHueShare` (0 … 1), `shellGlow` (0 … 1, the shell emission before its cap), `shellRim` (0 … 2, the rim
intensity), `nodeCore`, `ringCore` (0 … 2), `ringDim` (0 … 1), `oscCore`, `handCore` (0 … 1), `bodyTint` (0 … 1),
`warnTint` (0 … 1), `pulseLength` (0.05 … 1 of the drawn radii), `pulseAmplitude`, `chaseAmplitude` (0 … 0.5),
`rhythmAmplitude` (0 … 0.3), `beatPeriod` (60 … 720 frames), five backdrops (the shared `RadialGradient`, each
channel ≤ 0.05, the same outer colour, radius and falloff), the shared glow setting (nil or threshold 0 … 16, knee
0 … 1, intensity 0 … 1.5, radius 1 … 16, quality 0 or 1). Drawing inputs, not look fields: the palette name and the
three variety values of the curriculum entry (nodeGlow, shellOpacity, wavePace). Constants of the twin (one owner,
read by the GLSL): steel (0.78, 0.80, 0.85), frosted (0.90, 0.92, 0.95), red (1.0, 0.20, 0.15), pearl (0.98, 0.94,
0.82), seabed (0.06, 0.08, 0.10), stone (0.30, 0.29, 0.28), ramp stops trough (0.10, 0.12, 0.35), still (0.30, 0.62,
0.72), crest (0.70, 0.92, 0.98), source hue steps (6, 9, 3, 1), albedo 0.30, lamp albedo 0.15, cap 0.25, metal cap
0.07, glass cap 0.20, rim power 2.5, glow threshold 0.55.

Proposed values (tuned at implement and recorded in research): the shared light of the earlier looks (key (0.35,
−0.45, 0.82) normalised, intensity 0.9, sky (0.10, 0.11, 0.14), ground (0.03, 0.03, 0.04), specular 48 / 0.35);
shellAlpha 0.30, alphaFloor 0.35, shellHueShare 0.30, shellGlow 0.15, shellRim 0.35, nodeCore 0.75, ringCore 0.65,
ringDim 0.30, oscCore 0.20, handCore 0.50, bodyTint 0.5, warnTint 0.8, pulseLength 0.5, beat period 240 frames (4 s
at 60 frames per second); backdrop inners shallows (0.010, 0.030, 0.034), lagoon (0.006, 0.026, 0.030), twilight
(0.020, 0.012, 0.034), abyss (0.004, 0.008, 0.024), aurora (0.008, 0.030, 0.022), outer (0.002, 0.003, 0.006),
radius 1, falloff 1.5.

| Tier | Pulse amplitude | Chase amplitude | Rhythm | Glow (threshold, knee, intensity, radius, quality) |
|---|---|---|---|---|
| 0 | 0.25 | 0.30 | 0.10 | 0.55, 0.5, 1.0, 8, half |
| 1 | 0.25 | 0.30 | 0.10 | 0.55, 0.5, 0.9, 6, half |
| 2 | 0.15 | 0.20 | 0.08 | 0.55, 0.5, 0.8, 4, quarter |
| 3 | 0 (none) | 0 (none) | 0.08 | none |

With the variety applied: shell opacity at most 0.30 · 1.147 = 0.344 at a crest and at least 0.30 · 0.863 · 0.35 =
0.091 at a trough; pulse length 0.45 … 0.55 (wavePace); bead core 0.60 … 0.90 before the lamp albedo term (nodeGlow);
the glow intensity is not scaled (no variety names it), so it stays at most 1.0 ≤ 1.5. The table has the shape Color
Vaults recorded (R03-G16-05) with the film column replaced by the chase; the values are this game's and the digest
its own.

**Classes (proposal).** With base = `LitShading.base`, spec = `LitShading.specular` as a grey, h_k the source hue,
lamp(c, a, k) = `LitShading.lamp`, glass(t) = `GlassShading.colour`(tint t, albedo 0.30, rim 2.5 / shellRim, film
strength 0, edge power 1), warn = `GlassShading.tint(white: steel, colour: red, share: warnTint)`, w = (v + 1) ÷ 2 and
ramp(v) the piecewise-linear mix trough → still → crest:

- bed: capLuminance(seabed · albedo · base + spec, 0.07); rock: capLuminance(stone · albedo · base + spec, 0.07);
- ringLit: capLuminance(lamp(pearl, 0.30, ringDim), 0.25); ringBlaze (woven): lamp(pearl, 0.30, ringCore), uncapped;
  ringDark: capLuminance(lamp(pearl, 0.30, ringDim), 0.07); frameQuiet: capLuminance(steel · albedo · base + spec,
  0.07); frameBurning: capLuminance(lamp(warn, 0.30, ringDim), 0.25);
- bodyBall: capLuminance(glass(tint(frosted, h_k, bodyTint)), 0.20); bodyBlock: capLuminance(tint(steel, h_k, 0.2) ·
  albedo · base + spec, 0.07); oscillator: capLuminance(lamp(h_k, 0.15, oscCore · g_chase), 0.25); handTurn:
  capLuminance(lamp(frosted, 0.30, handCore), 0.25); handLocked: capLuminance(steel · albedo · base + spec, 0.07);
- shell: colour capLuminance(glass(mix(ramp(v), h_k, shellHueShare)) + ramp(v) · shellGlow · w · g_pulse(i), 0.25),
  opacity min(1, shellAlpha · shellOpacity · (alphaFloor + (1 − alphaFloor) · w)), written premultiplied;
- nodeBead: lamp(pearl, 0.15, nodeCore · nodeGlow · g_rhythm), uncapped; nodeFault: capLuminance(lamp(warn, 0.30,
  ringDim), 0.25);
- backdrop: the palette's `RadialGradient.color(at: q)`;

every class is then `LitShading.fitted` and `LitShading.encode` (shells before the premultiplication).

**Canonical encoding (proposal).** Line "ww-look 1"; the constants line (`LookEncoding.constantsLine` of steel,
frosted, red, pearl, seabed, stone, the three ramp stops, the four hue steps, albedo, lamp albedo, cap, metal cap,
glass cap, rim power, glow threshold); then per tier: tier, `LitLight.encodingFields`, shellAlpha, alphaFloor,
shellHueShare, shellGlow, shellRim, nodeCore, ringCore, ringDim, oscCore, handCore, bodyTint, warnTint, pulseLength,
pulseAmplitude, chaseAmplitude, rhythmAmplitude, beatPeriod, the five backdrops' `encodingFields` in palette order
(shallows, lagoon, twilight, abyss, aurora, `WavefrontWeaverCompiler.varietySpec` order), `GlowSetting.encodingFields`.

### Nonfunctional guardrails

- Determinism: the look, twin, codes, cell lookup, states, backdrop, draw order and governor use no time, randomness
  or noise; the beat is the only animation input; equal inputs give equal pixels on one runtime and within 2/255
  across runtimes. The far-to-near order of the shells parts is computed on the CPU from the camera and the source
  centres, ties by source index.
- Cost: the twin and state derivation are O(parts + cells) per snapshot (at most 64 cells); coded copies O(part
  vertices) per changed part, kept by the shared `CodedPartCache`; a move or turn recodes at most the stepped source's
  part and its shells part; field, marks and woven values are uniforms. Translucent overdraw is bounded by the shells'
  extent (at most 4 shells parts of at most 612 vertices, R03-G18-04); its device cost is measured in the device
  campaign only.
- Portability: GLSL ES 3.0 through the shared expansion (`#version 300 es` written by `ShaderLibrary`), no extension
  beyond those R03-F02 proved on both runtimes; premultiplied blending is core GLES 3.0; at most about 48 uniform
  vectors per program (shells: 16 field vectors, the shell, lattice and look vectors; model at plan), inside the
  ES 3.0 minimum of 224 fragment uniform vectors, counted as R03-G16-05 counted them (`ShaderProgram.uniforms`, array
  size times matrix columns, without `u_mvp`) and printed as `PROBE uniform-vectors <program> <count>`.
- Memory: beside the R03-G18-04 meshes, at a 1,290 × 2,796 px view a frame holds the effect scene target (about
  14 MB), an owned colour and depth target (about 29 MB), at tier 0 two half-size blur targets (about 14 MB) and the
  coded copies (at the rules maximum 4 source parts of at most 1,035 vertices and 4 shells parts of at most 612 at
  row 0, R03-G18-04 amendment A1 and clarification 3: 6,588 × 32 bytes = 210,816 bytes); all released on a memory
  warning.
- Test time: the new host suites spend at most 30 s of test time; Wavefront Weaver runs in CI group c
  (`.github/workflows/ci.yml:316` at `21366947c`; last mirror 374.9 s, `R03-G18-04.ci-mirror-c`), re-measured at
  implement: above 432 s (80 % of 540 s) the record notes a warning, past 459 s (85 %) the group's heaviest game moves
  to the next free group rather than a test being shortened. No soak or long replay run; flash, pulse and chase checks
  are one beat period (240 frames) at 128 × 128.

### Key Entities

- **WeaveLook / WeaveLookTable**: the look of one tier (above); the four tiers and their digest.
- **WeavePalette / WeaveVariety**: the five backdrop palettes by curriculum name; the entry's three checked variety
  values (neutral 1, 1, 1 outside the curriculum).
- **WeavePartCodes**: the coding rules of the source and shells parts (runs by merge order and exact vertex counts).
- **WeaveStateUniforms**: the field, marks, lattice, per-source, per-shell and woven values of one snapshot, and the
  far-to-near order of its shells parts.
- **WeaveShading (CPU twin)**: the colour and opacity of each class from the shared terms, the cell lookup, the ramp
  and the backdrop colour.
- **WavefrontWeaverLitDrawing** (iOS): draws a snapshot lit, with codes, states, beat and backdrop, opaque classes,
  the translucent shells and the beads, through the glow, and falls back to `WavefrontWeaverGeometryDrawing`.
- **Lift (proposal)**: translucent classes of the shared `LitPartDrawing` (open point 1).

## Success Criteria *(mandatory)*

### Measurable Outcomes

- **SC-R03G1805-001**: GPU shading equals its CPU twin within 2/255 per channel (alpha included) over a 64 × 64
  parity grid for each of the 15 surface classes (bed, rock, ringLit, ringBlaze, ringDark, frameQuiet, frameBurning,
  bodyBall, bodyBlock, oscillator, handTurn, handLocked, shell, nodeBead, nodeFault) and the backdrop in each of the 5
  palettes (20 grids) on 2 of 2 simulator runtimes; the shell composite over a known background equals the twin's
  premultiplied blend within 2/255.
- **SC-R03G1805-002**: In 5 of 5 tier-0 target stills, drawn with pulse, chase and rhythm amplitudes 0 and measured
  before the glow pass over masks of at least 4 px, node beads and woven rings are each above shells, shells above the
  bed, and every measured part above the backdrop; a bead's pixels equal those of the same frame drawn without the
  shells; classes whose masks are smaller are printed as skipped.
- **SC-R03G1805-003**: Over the 200 curriculum scenes (100 levels × start and target), 100 % of coded vertices decode
  to their source piece or shell radius; 100 % of the 64-value field uniforms equal the records' intensities ÷ 8n and
  are 1 exactly on the records' nodes (129 nodes at the starts, 316 at the targets; drafting model); the cell lookup
  returns its own cell for 100 % of the centres of every curriculum lattice, and for the sampled points of every
  mark, rock, bead and source piece.
- **SC-R03G1805-004**: Ring, frame, bead and woven states equal the records and judgement in 100 % of the 200 scenes
  (start: 21 lit and 228 dark targets, 1 burning of 77 forbidden cells, 0 woven; target: 249 lit, 0 burning, 100
  woven; drafting model); in the CPU twin over the parity grid every capped class stays at or below its cap and every
  glowing class reaches 0.55 at its stated condition (a bead at nodeGlow 0.8, a woven ring), each below linear
  luminance 1 without specular.
- **SC-R03G1805-005**: In 5 of 5 tier-0 target stills the glow raises the mean linear luminance of the 4-px band
  outside the beads' and rings' silhouettes by at least 0.02; backdrop pixels farther than 16 px from every part stay
  below 5 % luminance; at tier 3 (no glow graph) the band's mean changes by less than 0.005.
- **SC-R03G1805-006**: Over one beat period (240 frames at 128 × 128 px) no 8 × 8 region shows more than 3 flashes in
  any 60-frame window (WCAG 2.x general flash threshold) by the shared flash counter; at beat 0 every oscillator's
  chase peak lies at θ = 2π φ ÷ 12 within one tube sample; with Reduce Flashing the glow intensity is half and the
  flash-limit pass runs; with Reduce Motion two frames at different frame indices are byte-equal.
- **SC-R03G1805-007**: The look-table digest is equal on 3 of 3 platforms (host, iOS 27.2, iOS 26.5); at least 10
  invalid looks are refused with `r3-g18.look`, each naming its field; a forced shader failure draws the flat
  fallback; 0 leaked GPU objects after release; 0 changes to the play fingerprint; the 3 counterexamples are each
  caught as stated.
- **SC-R03G1805-008**: 5 lit stills per runtime are stored with `SHA256SUMS` and differ between the runtimes by at
  most 2/255 per channel; the ww-058 and ww-002 start checks show the fault, burning, unwoven-ring and dark-ring
  classes they hold; the lift passes its tests, changes the API baseline by exactly the lines its contract names, the
  seven-step reference regression passes in two chunks, and every existing caller's pinned look digests, parity grids
  and stored lit still `SHA256SUMS` named at plan (at least Color Vaults') are unchanged; CI group c's mirror stays
  within 459 s; the lit frame's GPU cost is measured on devices only, never claimed from a simulator.

## Model predictions

Drafting computations (2026-12-26, not kept): the field's rule text (the cosine table, the travel index, the node
rule) was evaluated over the committed curriculum resource (file SHA-256 `650dd09b…`); it reproduces R03-G18-04's
published counts that it can (53 starts without a node; ww-001's target nodes `2,0,0;1,1,0;0,2,0`; ww-081's target
nodes `1,1,0;0,1,1`). The plan writes this gate's own model (`g1805`), which must reproduce R03-G18-04's records
digest `bc5fd415…` and Color Vaults' pinned look digest `5c9ae0cc…0b30` (the shared lighting) before predicting, and
prints a prediction digest. Values (proposal unless cited):

- States over the 200 scenes (start / target): targets lit 21 / 249, dark 228 / 0; forbidden cells 77 / 77, burning
  1 / 0 (ww-058 start only); nodes 129 / 316, of which off every mark 107 / 67; scenes without a node 53 / 0; woven 0
  / 100. Sources 169 per setting (51, 29 and 20 levels with 1, 2 and 3 sources; 0 with 4). First starts showing a
  class: dark ring ww-001, mixed lit and dark rings ww-002, burning frame and fault bead ww-058.
- Shells: over the 200 scenes, multi-source crest-cell readings (a cell on the crest of at least one of two or more
  sources) number 1,001, of which 857 are not nodes; a uniform crest colour would paint all 1,001 alike
  (counterexample 2). Trough cells (v = −1) 5 / 33 (any source count).
- Shared terms (from the R03-G16-05 model, no specular): base luminance 0.030722 (facing −z) … 1.002944 (facing the
  key). Pearl luminance 0.93984; a node bead at lamp albedo 0.15 and nodeCore 0.75 lies at 0.571770 (nodeGlow 0.805,
  the curriculum's least, darkest normal) … 0.987098 (nodeGlow 1.200, brightest normal), below 1; a woven ring at
  0.619558 … 0.893678. Glow soft start 0.55 · (1 − 0.5) = 0.275 above the largest cap 0.25. Source hue luminance
  (`HueWheel.z12`, R03-G16-05 model): step 6 0.392589, 9 0.355232, 3 0.385089, 1 0.359231 (spread 10.5 %, open point
  5).
- Stills (target states, all woven, palette and variety from the curriculum): ww-001 lagoon (3 × 3 × 1, 1 source,
  anchored block with a turning hand, 3 nodes, 2 targets); ww-021 shallows (4 × 3 × 1, 1 source, ball with a locked
  hand, 4 nodes, 2 targets, 1 rock); ww-041 twilight (4 × 4 × 1, 1 source, 2 nodes, 1 target, 1 quiet frame); ww-061
  shallows (4 × 3 × 2, 1 source, 5 nodes, 3 targets, 1 frame, 2 rocks); ww-081 aurora (4 × 4 × 2, 3 sources: two
  anchored blocks with turning hands and a ball with a locked hand, 2 nodes, 2 targets, 3 quiet frames, 3 rocks). No
  still uses the abyss palette; its backdrop is proven by the parity grid. Start checks: ww-058 (4 × 4 × 1, 1 source,
  6 nodes: the 3 targets lit and forbidden cell (0, 0, 0) burning; judgement `unwoven::1`) and ww-002 (1 source, 3
  nodes, target (2, 1, 0) lit, the other 2 dark).
- Codes (rules maximum, row 0, R03-G18-04 pieces): a source part ≤ 380 + 275 + 380 = 1,035 vertices in 3 runs; a
  shells part ≤ 612 vertices in ≤ 6 runs; largest code 5.
- Look table digest: unknown until the table is tuned; pinned by the RECORD rule after two agreeing host runs.

## Lessons applied up front

- **Declare quality tiers.** The look table's four tiers must equal the presenter's quality levels: Wavefront
  Weaver's `qualityTiers` declaration (made when the presenter is written, R03-G18-06/07) lists exactly the levels
  this table defines, and look tier t uses scene detail row t, or the X follow-through app test fails (memory lesson
  "Declare quality tiers at P05").
- **Probes print every promised field.** `PROBE ww-look-digest <hex>`; per still `PROBE lit-still <id> <runtime>
  sha256=<hex>` and `PROBE lit-order <id> <class> <mean> <pixels>` (or `skipped`); `PROBE glow-band <id> <gain>`;
  `PROBE bead-level <nodeGlow> <luminance>`; `PROBE flash <max>`; `PROBE chase <source> <peak-angle>`;
  `PROBE codes <scenes> <vertices> <mismatches>`; `PROBE field <scenes> <cells> <mismatches>`; `PROBE lookup
  <points> <mismatches>`; `PROBE classes <setting> <class> <count>` for every class of §Model predictions; the probe
  suite never fails, the tests assert.
- **Reasons that cannot fire are listed, each with its owning test:** `WeaveLookError.codes` on any curriculum scene
  (totals match by the model; the codes sweep test); `VertexCode` "scale", "code" and "total" (scale 16 > code 5;
  same test); `GlowSetting` "softStart" and "intensity" for the standard table (0.275 > 0.25; 1.0 ≤ 1.5; the table
  test); `RadialGradient` refusals for the five palettes (channels ≤ 0.05; the table test); `LitLight` refusal for the
  standard light (the table test); `WeaveVariety` refusal for every stored entry (ranges of R03-G18-03; the variety
  sweep test); the shell opacity cap (0.344 ≤ 1; the table test); the effect quota at 2,048 × 2,732 px (the drawing's
  quota test); the fit to white for a bead (luminance ≤ 0.987098 without specular; the twin bound test). Each is
  asserted, not assumed.
- **Run-check argvs are argument lists only:** no `bash -c`, `python3 -c` or pipes; environment switches
  (`TEST_RUNNER_VC_WRITE_STILLS`) live in the shell environment; every argv path is relative.
- **Stills from the GL renderer** on iOS 27.2 and 26.5 simulators (chosen by runtime, `sim-27.2`, `sim-26.5`), built
  once and run in parallel; the host proves the twin, codes, lookup, states and digest.
- **Order between emitting classes** is measured with pulse, chase and rhythm amplitudes 0, over masks of at least
  4 px, and every class compared stays below linear luminance 1 (the shared fit turns more into white).
- **API baseline with the source.** The lift, its baseline lines (today's count re-read at plan from
  `docs/api/visualcore-public-api.txt`) and the existing callers' unchanged proofs are committed together; the plan's
  contract predicts Wavefront Weaver's public declaration count after implement (292 today, R03-G18-04 reconcile R1).
- **No slow literals.** Class and field tables in tests are built with loops, not nested closure literals (CI
  type-check lesson); `type-check-scan` runs before the push.
- **Short tests.** No soak, endurance or long replay; one beat period at 128 × 128 for flashes; durations printed,
  never asserted on CI.
- **Sim tests outside `~/Documents`.** Simulator package tests run from a `git archive` export outside the
  repository's folder when the open() stall recurs (memory lesson of 2026-12-26); the evidence names the commit.

## Replay, invalid actions, UI and limits

- **Replay**: a replay (R03-G18-02 `WavefrontWeaverReplay.verify`, WavefrontWeaverReplay.swift:82) gives the state per
  step; each frame is compiled by the R03-G18-04 cache and drawn with the same look and the beat of its frame index,
  so a replay looks the same on every run; nothing depends on wall-clock time. Evidence: the five still witnesses
  replayed to their target stills' digests; the other 95 levels bounded by arithmetic (the look is a pure function of
  records, look and beat).
- **Invalid action**: refused by the rule kernel (`WavefrontWeaverPlay`, `ActionRejected` WavefrontWeaverPlay.swift:57,
  R03-G18-01); the frame shows the unchanged state and no uniform changes. An invalid look is refused with
  `r3-g18.look` before any GL call.
- **UI**: no controls in this feature; the quality tier comes from the governor (or a fixed tier in tests); Reduce
  Motion and Reduce Flashing are read from the presenter (R03-G18-06/07) and taken here as inputs.
- **Limits**: glow intensity ≤ 1.5; beat period 60 … 720 frames; pulse plus rhythm and chase plus rhythm amplitude
  ≤ 0.8; shell opacity ≤ 1; at most 64 cells, 4 sources, 4 shells parts of 6 radii, 3 source codes and 6 shell codes
  per part; glow targets within the shared effect quota; four tiers.
- **Accessibility**: Reduce Flashing halves the glow and adds the flash limit; Reduce Motion holds the beat; nodes are
  shown by a bead (shape) and glow, not only colour; lit and dark targets differ in brightness and by the bead above;
  burning and quiet frames differ in brightness and by the bead (a burning cell always has one); movable and anchored
  sources, turnable and locked dials keep their shapes (R03-G18-04); the trough-to-crest ramp changes lightness and
  opacity, not only hue. The warning red (linear (0.956, 0.320, 0.290)) is never the only signal and no source hue is
  near it (steps 6, 9, 3 and 1 are teal, violet, green and orange; hue 0 and 11 are not used). Touch, focus and
  spoken descriptions belong to R03-G18-06 and R03-G18-07; all system accessibility audits wait for device testing.
- **Originality and licensing**: shaders and look are written in code over the shared library; no asset, texture,
  font or third-party shader; no generated or purchased art.
- **Paid content, privacy, no ads**: no network, purchase, tracking or advertising code.

## GL-still acceptance (code-only procedural art)

- Stills: ww-001, ww-021, ww-041, ww-061 and ww-081 at their target states, tier 0, beat 0, drawn off screen at
  256 × 256 through the shared lit drawing with `WavefrontWeaverSceneCompiler.camera` (the shared sphere framing of
  R03-G18-04), the level's palette backdrop, the translucent shells and the tier-0 glow. Evidence: `PROBE lit-still
  <id> <runtime> sha256=<hex>`; with `TEST_RUNNER_VC_WRITE_STILLS` exported as the runtime folder the test writes the
  PNGs, committed under `docs/apps/wavefront-weaver/stills-lit/{ios27,ios26}/` with `SHA256SUMS` (10 PNGs). The flat
  stills of R03-G18-04 under `stills/` stay unchanged.
- Coverage and order use the shared `ProjectedCoverage` of the same meshes and camera; the glow band uses
  `CoverageLayers.glowBand`. These are real GL frames from iOS 27.2 and 26.5 simulators, not mock-ups; simulator
  frames are never device evidence.

## Counterexamples (real cases the look must catch)

1. **A gold bead for every node.** At ww-058's start (one source at (1, 1, 0), phase 10) all three targets are nodes,
   yet forbidden cell 1 at (0, 0, 0) is a node too, so the judgement is `unwoven::1` (drafting model). A look that
   lights every node bead alike, or ignites the rings once every target is lit, would tell the player the contour is
   woven. The bead there is the fault class and the frame burns red, both capped at 0.25 without glow; the rings stay
   unwoven (FR-R03G1805-004).
2. **A uniform crest colour on the shells.** At ww-081's target (three sources) the sources' crests pass 5, 7 and 8
   cells, of intensities 16 … 24, but only 2 cells are nodes (intensity 24); over the 200 curriculum scenes 857 of
   1,001 multi-source crest-cell readings are not nodes (drafting model). Shells painted one crest colour would show
   20 equally bright crossings and hide which ones meet every source. The shell takes the interference value of the
   cell it passes through (FR-R03G1805-003), so only nodes reach the crest end of the ramp, and only nodes carry beads.
3. **Brightness by |intensity|, or by wall-clock time.** At ww-082's witness state `1,1,1p10;3,3,2p0;0,3,0p2` cell
   (2, 3, 0) has every arrival 6, intensity −24 (R03-G18-04 counterexample 3); a look that maps |intensity| to
   brightness would light this trough like a node. The ramp is signed: v = −1 is the darkest, clearest shell colour.
   A pulse or chase driven by wall-clock time would make the stills and a replay differ run to run, so the beat comes
   from the frame index and Reduce Motion stills are byte-equal.

## Impossible states

A tier outside 0 … 3; a glow intensity above 1.5; a beat period outside 60 … 720; a shell opacity above 1; a glowing
bead on a cell the records do not list as a node; a glowing bead on a burning forbidden cell; a glowing ring while
the judgement is not "woven"; a glowing frame or shell; a field value that differs from the records' intensity ÷ 8n;
a field value of 1 on a cell that is not a node; a bead veiled by a shell; an oscillator whose chase peak at beat 0
is off its phase; a code outside 0 … 5 or past its part's runs; a lit frame that changes the play fingerprint; a look
digest that differs between platforms; an existing caller of the shared drawing whose pixels change; a GPU object
kept after release.

## Rejection as a duplicate

This feature is rejected if it duplicates R03-F05 surface functions, the R02-F07 emissive pass or flash limit, the
R03-G02-05 lighting or governor, the R03-G03-05 hue wheel, glow setting or lit part drawing, the R03-G04-05 look
encoding or travelling wave, the R03-G05-05 radial gradient, flash counter or light encoding, the R03-G06-05 part
code and glass, the R03-G06-06 lit drawing lifecycle, effect slot or still probes, the R03-G16-05 lamp term or
vector-array setters, the R03-G18-04 lattice layout, scene compiler, cache or flat drawing; if it adds a private
translucent pass, blend or draw-order table beside the shared lit part drawing instead of the lift (open point 1);
if it puts a piece a second game would copy into the Wavefront Weaver targets instead of VisualCore; if it reuses
another game's look types (`VaultLook`, `VaultShading`, `VaultPartCodes` or Photon Orchard's) or copies their code; or
if its look restates another game's look under a new name. It is also rejected if Wavefront Weaver already has a lit
look (it does not: `WavefrontWeaver/Scene` holds `WavefrontWeaverScene.swift` and `WavefrontWeaverSceneCompiler.swift`,
`WavefrontWeaver/Experience` holds `WavefrontWeaverGeometryDrawing.swift` only, checked 2026-12-26 at `21366947c`).
Identity: Color Vaults shows nested hexagonal glass rooms with hue pools and gate wheels; Photon Orchard a glass
orchard of lanterns, film-shimmering prisms, crystals and hue-sweeping beams; Wavefront Weaver shows clear,
film-free translucent taxicab shells coloured by a signed interference ramp, phase-chasing oscillator rings and pearl
node beads that shine through every shell, over water-coloured palettes; its hues identify sources only and carry no
rule. A new shared piece goes to VisualCore with a CPU twin where it has GLSL, `///` docs, tests, an API baseline
update and the reference regression.

## Exit gates

- Specify, clarify, plan, checklist, tasks, analyze, implement and converge run with their skills; converge repeats
  until nothing is appended.
- Run-checks (exact argvs in the plan, each through `python3 scripts/migration_ledger.py run-check --gate R03-G18-05
  --name <name> -- <argv>`, relative paths, no shell): `probe` (run lengths, field and lookup counts and tuned
  constants), `host-look` and `host-look-a2` (two agreeing host runs before the digest is pinned), `host-look-pin`
  (with the pin), `host-look-all` (look and scene suites together; the five R03-G18-04 scene pins unchanged), `sim-27`
  and `sim-26` (parity, composite, stills, safety, fallback and leak tests on iOS 27.2 and 26.5, built once),
  `stills-27`, `stills-26`, `stills-compare` and `stills-compare-sums` (`SHA256SUMS` per runtime, cross-runtime
  2/255), `ci-mirror-c` (within 459 s, a warning above 432 s), `documented-decls`, `type-check-scan`, `docs`,
  `baseline`, `script-tests-a`, `script-tests-b`, `script-tests-c`, `catalog` last; for the lift `host-rendering`
  (the translucent-class tests of VisualCoreRendering on both simulators), `api`, `documented-api`, `cv-unchanged`
  (Color Vaults' look tests with its pinned digest `5c9ae0cc…`), `cv-stills-unchanged` (its ten lit stills redrawn
  equal to the stored `SHA256SUMS`), the same pair for every other existing caller the plan names, `reference-1` and
  `reference-2`.
- Evidence types: exact command exit (every check through `migration_ledger.py run-check`), source hash (the commit
  each check ran on, the pinned look digest), independent replay proof (the g1805 model's prediction digest and its
  values re-measured by the probe), simulator xcresult and the GL stills (PNG with SHA-256, iOS 27.2 and 26.5). Signed
  device samples belong to the device campaign after ImplementationLock-100; no figure here is a device measurement.
- The gate is sealed and recorded; README.md and `docs/automatedtesting.md` updated with the record.

## Proposed files (not yet built)

- `Packages/ExperiencesRound03/WavefrontWeaver/Scene/WavefrontWeaverLook.swift`: look, palettes, variety, table,
  digest, refusals.
- `Packages/ExperiencesRound03/WavefrontWeaver/Scene/WeaveShading.swift`: the CPU twin of the classes, the ramp, the
  cell lookup and the backdrop.
- `Packages/ExperiencesRound03/WavefrontWeaver/Scene/WeavePartCodes.swift`: codes, state uniforms and the shells'
  draw order.
- `Packages/ExperiencesRound03/WavefrontWeaver/SceneTests/WavefrontWeaverLookTests.swift` and
  `WavefrontWeaverLookProbeTests.swift`: host tests and the non-failing probe.
- `Packages/ExperiencesRound03/WavefrontWeaver/Experience/WavefrontWeaverShaders.swift`: the GLSL sources.
- `Packages/ExperiencesRound03/WavefrontWeaver/Experience/WavefrontWeaverLitDrawing.swift`: lit drawing, translucent
  pass order, backdrop, glow and fallback.
- `Packages/ExperiencesRound03/WavefrontWeaver/ExperienceTests/WavefrontWeaverLookParityTests.swift` and
  `WavefrontWeaverLitStillTests.swift`: parity, composite, stills, safety, fallback and leaks.
- `docs/apps/wavefront-weaver/stills-lit/ios27/` and `.../ios26/`: five lit PNGs and `SHA256SUMS` each.
- The lift (open point 1): an edit of `Packages/VisualCoreRendering/Sources/VisualCoreRendering/LitPartDrawing.swift`
  (a set of translucent classes, empty by default) and a new
  `Packages/VisualCoreRendering/Tests/VisualCoreRenderingTests/LitPartTranslucentTests.swift`; edits to
  `docs/api/visualcore-public-api.txt` and `Packages/VisualCoreRendering/README.md`.
- Edits: `Packages/ExperiencesRound03/Package.swift` (WavefrontWeaverScene gains VisualCoreShaderSource,
  VisualCoreEffectsGraph, VisualCoreParameters and VisualCoreDiagnostics; its tests VisualCoreTestSupport; the
  Experience target VisualCoreEffects, iOS only, as Color Vaults' targets); README.md and `docs/automatedtesting.md`.

## Assumptions

- The flat colour roles of R03-G18-04 stay for the fallback; the lit drawing replaces them with the classes above.
- The shared emissive pass and flash limit are sufficient; the backdrop is drawn in the scene pass before the parts,
  not as post-processing.
- Premultiplied blending into the shared drawing's owned RGBA8 target composes as src + dst · (1 − α) on both
  simulator runtimes (core GLES 3.0); a fixed far-to-near order of whole shells parts, not per triangle, is enough
  for shells of opacity at most 0.344 (the design's "carefully sorted translucent geometry").
- The oscillator's angle θ is taken from the fragment's world position about the source centre, which matches the
  mesh's parameter θ of R03-G18-04 (c + 0.30 (sin θ, ·, −cos θ)) exactly in x and z.
- Frame budget of the governor: 16.7 ms (60 frames per second); device thresholds are set in the device campaign.
- The beat's frame index, Reduce Motion and Reduce Flashing come from the presenter (R03-G18-06/07).
- Oscillator tubes (about 1.5 … 1.9 px) and hands in a 256-px still (R03-G18-04 GL-still acceptance) are proven by
  the twin and parity grid, not by still masks.
- Stills are simulator evidence only; device appearance and performance wait for the device campaign.

## Open points for clarify

Each has a recommended answer (used throughout this draft) and alternatives; no clarification marker is left.

1. **How are the shells made translucent?** Recommended: lift translucent classes into the shared `LitPartDrawing`
   (a set of class numbers drawn with premultiplied alpha, depth test on, depth writes off, back faces culled, in the
   caller's order; empty by default, so every existing caller draws bit for bit as before, proved by the existing
   callers' pinned digests and stored lit stills); the hero art ("translucent wave shells"), the design's pipeline
   ("carefully sorted translucent geometry") and the curriculum's own variety field shellOpacity ask for it, and any
   later look with glass or smoke would copy it. Alternatives: (a) opaque glass shells, no lift (the shells would hide
   the beads and sources behind them, 857 crossings over the curriculum); (b) a private translucent pass in the game
   (a copy of the lit table's target, blit and lifecycle; rule 13).
2. **Where does the interference colour come from?** Recommended: per cell, from the records' field line (64 values),
   looked up by the fragment's cell; the truth is per cell and a value of 1 means a node exactly. Alternatives: (a)
   a continuous analytic field Σ cos(2π(k · d + φ) ÷ 12) evaluated in GLSL at the fragment (smooth, but it computes a
   quantity the rules do not own and shows values between cells that no cell has); (b) a bed heightfield map of the
   field (a 2-D map cannot show 3-layer lattices; R03-G18-04 clarify Q14 declined a heightfield mesh).
3. **Are node beads drawn after the shells?** Recommended: yes, opaque after the translucent pass, so a node shines
   through every shell (the hero's "converge into bright nodes"); depth against opaque parts still applies.
   Alternative: depth-correct veiling (a bead behind a shell dims by up to 34 % and may fall below the glow threshold
   0.55, so a node's glow would depend on the camera).
4. **What ignites when the level is woven?** Recommended: the target rings (pearl lamps reaching the glow), so the
   target contour itself lights up; beads keep their glow. Alternatives: (a) beads gain a woven factor (they already
   lie at 0.572 … 0.987 and would fit to white); (b) the shells brighten (they are capped below the glow on purpose).
5. **Are the source hues levelled with the R03-G17-05 lift?** Recommended: no; raw `HueWheel.z12` steps 6, 9, 3 and 1,
   whose luminances differ by at most 10.5 % (0.355232 … 0.392589), tint only capped, non-emitting classes (shells,
   oscillators, ball bodies), so no source outshines another enough to matter, and this gate does not wait on an
   unbuilt lift. Alternative: use `LitShading.levelled` / `vc_litLevelled` once R03-G17-05 installs it (equal
   luminance; this gate's implement would then be ordered after that install, and the digest would include the
   levelled colours).
