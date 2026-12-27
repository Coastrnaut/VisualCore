# Feature Specification: R03-G17-05 — Photon Orchard: GLSL lighting and post-processing visual signature

**Feature Branch**: `r03-g17-05-glsl-lighting-and-post-processing-v` (spec directory only; work on `main`)

**Created**: 2026-12-26

**Status**: Implemented; the ledger holds the record

**Ledger gate**: R03-G17-05 (migration ledger, game feature of experience R03-G17) · FR-R03G1705-###,
SC-R03G1705-###, T-R03G1705-###

**Input**: the archived R03-G17-05 `/speckit-specify` prompt (round3.md line 18520) with the canonical overrides of
the invocation. Product intent: "Route colored beams to activate fruit in a 3D glass orchard." Feature contract:
"Implement original GLSL ES shader pipeline, real renderer hero scenes, safe bloom, adaptive visual quality." Hero
art: "floating crystalline fruits flare above dark foliage; GLSL hue transforms, procedural glass polygons, spline
light tubes and glow." Math foundation: discrete hue index h in Z_12, edge transfer h_next = (h + δ) mod 12, secondary
glyph code. In this game (R03-G17-01, committed) a beam leaves its emitter with the emitter's hue and steps along the
lattice; a prism adds its shift δ to the hue (`HueStep.adding`) and sends the beam along the prism's direction at the
setting (`PhotonOrchardField.trace`, PhotonOrchardField.swift:253); a beam ends at a fruit, a leaf, an emitter, the
lattice boundary (`out`) or in a `loop` (`BeamEnd`, :81–91). A fruit is dark when no beam arrives, ripe when beams
arrive and all carry its target hue, bruised otherwise (`FruitState`, :140); a setting solves when every fruit is ripe
and no beam is lost (`physicalJudge`, :299; `judge`, :290). The secondary glyph is `HueStep.glyph` (HueRing.swift:123).

**Source provenance**: the archived specify prompt of R03-G17-05 (`python3 scripts/planning_index.py prompt --feature
R03-G17-05 --stage specify`); the R03-G17 design in `docs/archive/planning/rounds/round3.md` §17 (renderer recipe
"GLSL color wheel, translucent solids and emissive edge tubes"); `docs/catalog/experience-catalog.json` (R03-G17,
family "Chromatic logic", premium; numeric risks "accessibility, near-similar hues, fake additive mixing rules");
the committed Photon Orchard targets of R03-G17-01 … 04 (all recorded pass); the recorded lit look of Color Vaults
(R03-G16-05, pass 2026-12-26, the latest recorded -05 and the pattern of this spec) and the earlier lit looks it
cites (Polar Waveglass R03-G09-05, Phase Prism R03-G08-05, Gradient Locksmith R03-G06-05, Color Alchemy Spires
R03-G05-05); the shared code of VisualCore and VisualCoreRendering read at HEAD `c2a675fc2`. Counts below marked
"(model)" were computed while drafting with the committed independent models of R03-G17-04 (rules, chains) and
R03-G16-05 (shared lighting terms) over the stored curriculum; the plan writes this gate's own model (§Model
predictions) and re-derives every one of them.

Canonical overrides:

- **Packaging (ADR-0009, Auto-Creator.md §21).** This feature adds sources to the existing `PhotonOrchardScene` and
  `PhotonOrchardExperience` targets of `Packages/ExperiencesRound03` (Package.swift:268–295 at `c2a675fc2`; experience
  R03-G17 only). It adds no app target, bundle identifier, XcodeGen scheme or per-game store listing, and no
  presenter, registration or `project.yml` link: Photon Orchard becomes a registered candidate at R03-G17-10 and is
  integrated at X-R03-G17. The experience is premium; entitlement comes from the shared purchase controller, and
  nothing here touches it. No advertising of any kind, no network, no tracking.
- **No new renderer.** Everything is drawn through the existing OpenGL ES → ANGLE → Metal path with the shared
  adapters: the keyed lit part drawing and its lifecycle in VisualCoreRendering, the shared GLSL library under
  `GLSL/vc/`, and the shared emissive pass with its flash limit inside the shared `EffectScene`. Nothing in
  `Vendor/angle` or `External/projectm-ios` is touched.
- **Maximal reuse (CLAUDE.md rule 13, owner ruling 2026-12-03).** Every lit piece the earlier looks lifted is used as
  it is (§Reuse), the R03-G16-05 lamp term included. One piece that this game would otherwise copy from Color Vaults,
  the hue colour levelled to a chosen luminance (Color Vaults' pool, `VaultShading.pool`, VaultShading.swift:97–101),
  is proposed as a shared lift (clarify Q1); nothing game-specific moves.
- **Shaders only portray truth.** Gameplay truth is the CPU-deterministic core (R03-G17-01 … 03), serialised apart
  from render snapshots (R03-G17-04). The look reads the snapshot's records, the level it was compiled from and the
  curriculum entry's palette and variety; it never traces a beam, adds a shift or judges a fruit of its own and never
  writes back.
- **Device-only items:** frame time, thermal behaviour, memory and the look on D1–D3, after ImplementationLock-100.
  **Owner-only items:** none.
- **Prior completions (traceability, the last two):**
  - R03-G17-03 (pass, commit `524cdbbf7`): the stored 100-level curriculum `PhotonOrchardCurriculum.json` (po-001 …
    po-100, five bands of 20, catalog digest `135b76fe…`, file SHA-256 `219456cc…`); each entry carries its level, its
    one solving `target` setting, the witness turns, a `palette` (aurora 26, dawn 23, verdant 20, prism 17, dusk 14)
    and three `variety` values (`PhotonCurriculumEntry.palette` PhotonOrchardCurriculum.swift:489, `.variety` :491;
    `PhotonOrchardCompiler.varietySpec` PhotonOrchardCompiler.swift:1305–1317: scope "r03-g17", palettes dawn,
    verdant, prism, dusk, aurora; fruitGlow 0.8 … 1.2 "ripe-fruit emission", glassSheen 0.85 … 1.15 "prism glass
    highlight", beamPulse 0.9 … 1.1 "beam animation pace"). No curriculum entry is `certifiedImpossible`.
  - R03-G17-04 (pass, record commit `23d393089`): `PhotonOrchardSceneCompiler` (PhotonOrchardSceneCompiler.swift:64;
    `cellCentre` :147, `axisVector` :155, `compile` :174, `camera` :193, `drawnChain` :249, `tubePoints` :356,
    `chainPoints` :387) and its per-level cache build a `PhotonSceneSnapshot` (PhotonOrchardScene.swift:261) whose
    parts are, in order, ground 0, foliage 0 (when the level has leaves), emitters 0 (per emitter a bevelled-cube
    lantern, its hue badge and its marks), prism k (the triangular glass body, then its pointer: a sphere when the
    prism turns, a bevelled cube when pinned), fruits 0 (per fruit a faceted crystal, its target badge and marks),
    beam e (one capped spline tube along the drawn chain, `Mesh.tube` with uv.y the arc-length fraction) and flares 0
    (one crown per reached fruit, full when ripe, broken when bruised). Its records (`PhotonBeamRecord` :66 with
    `cells`, `end`, `finalHue`, `bends`; `PhotonPrismRecord` :99 with `direction`, `shift`, `pinned`, `entries`;
    `PhotonFruitRecord` :134 with `target`, `state`, `arrivals`; the judgement text) are read from the field. The
    iOS `PhotonOrchardGeometryDrawing` (PhotonOrchardGeometryDrawing.swift:49) draws seven flat colour roles (:105)
    through the shared `PartMeshDrawing`; ten GL stills (po-001, po-021, po-041, po-061, po-081 per runtime) are stored
    under `docs/apps/photon-orchard/stills/<runtime>/`. Its clarify deferred two colour-free cues to this gate (the
    end of a lost beam and the prism's shift; clarify Q3 and Q4).
  - Parallel, not a dependency: R03-G18-04 (pending, another session) forwards Photon Orchard's `cellCentre` and
    ground slab to the shared `LatticeLayout` bit for bit (commit `c2a675fc2`, five scene pins equal). This gate reads
    the scene compiler read-only; a later change to it before this gate's implement is re-read at plan.

## Reuse (shared pieces, never forked)

Read at HEAD `c2a675fc2`; all are used as they are:

| Piece | Where | Use here |
|---|---|---|
| `LitLight`, `LitShading.base`, `specular`, `luminance`, `capLuminance`, `fitted`, `encode`; `vc/lighting.glsl`, `vc/fit.glsl` | VisualCoreShaderSource/LitShading.swift:32, :97, :113, :126, :156, :170, :187 | key, ambient, specular, caps, fit, sRGB |
| `LitShading.lamp`; `vc/lamp.glsl` `vc_litLamp` (R03-G16-05 lift) | LitShading+Lamp.swift:24 | every lamp class (badges, pointers, crystals, crowns, beams, warn) |
| `GlassShading.tint`, `colour`; `vc/glass.glsl`, `vc/glassfilm.glsl` | GlassShading.swift:55, :65 | prism bodies (thin film), lanterns, smoked crystals |
| `SurfaceShading.rimEmission`, `thinFilm` | SurfaceShading.swift:47, :70 | glass rim and film inside `GlassShading` |
| `HueWheel.z12`, `linear(step:)`, `linear(wrapping:)`; `vc/hue.glsl` `vc_hueWheel` | VisualCoreParameters/HueWheel.swift:24, :86, :107 | every hue colour, integer and fractional (the GLSL hue transform) |
| `TravellingWave.gain`; `vc/wave.glsl` | TravellingWave.swift:30 | the beam pulse and breathing |
| `RadialGradient`, `color(at:)`; `vc/radial.glsl`; `RadialBackdropFrame` | RadialGradient.swift:39, :76; RadialBackdropFrame.swift:12 | the palette backdrop |
| `VertexCode.coded`, `uncoded`, `cappedTube`; `vc/code.glsl` | VisualCoreScenes/VertexCode.swift:71, :47, :137 | per-vertex emitter, fruit, pointer and crown codes; beam arc fraction at the caps |
| `GlowSetting`, `graph(reduceFlashing:)`; `EffectScene.glowWrapped` | GlowSetting.swift:28, :119; EffectSceneGlow.swift:20 | the safe bloom and the flash limit |
| `LookEncoding`, `LookConstant`, `FieldRangeCheck`, `UniformArrayPadding` | LookEncoding.swift:14; LookConstant.swift:10; FieldRangeCheck.swift:9; UniformArrayPadding.swift:8 | look digest, refusals, uniform arrays |
| `FrameTimeGovernor` | VisualCoreDiagnostics/FrameTimeGovernor.swift:30 | adaptive quality tier |
| `LitPartDrawing`, `LitProgramSource` (`table` :35, `lookup` :55 of LitProgramTable.swift), `LitProgramUniforms`, `LitDrawingLifecycle`, `LitPartRenderScene`, `GlowLitScene`, `CodedPartCache`, `ShaderProgram.setIfPresent(_:vec4Floats:)` | VisualCoreRendering: LitPartDrawing.swift:96, :34; LitProgramUniforms.swift:22; LitDrawingLifecycle.swift:28; LitPartRenderScene.swift:81; VisualCoreEffects/GlowLitScene.swift:16; CodedPartCache.swift:20; ShaderProgram.swift:189 | the lit drawing, its lifecycle, fallback, coded-copy cache and uniform arrays |
| `StillProbe`, `ParityRun`, `ProjectedCoverage` (`ratios`, `meanColour`, `glowBand`), `FlashCounter` | StillProbe.swift:23; ParityRun.swift:57; ProjectedCoverage.swift:21, :136; MeshSelection.swift:42; CoverageLayers.swift:104; VisualCoreTestSupport/FlashCounter.swift:8 | stills, parity, masks, flashes |
| `HueGlyphClue`; `vc/hueclue.glsl` | VisualCoreParameters/HueGlyphClue.swift:11 | not used here: the colour-free glyph clue of a prism's shift belongs to R03-G17-07 (clarify Q4) |

## Clarifications

### Session 2026-12-26 (specify; decisions recorded autonomously)

Resolved autonomously (owner rule: no routine questions), recommended option first; rejected alternatives recorded.
Camera, gesture, persistence and level-catalog questions belong to R03-G17-06 … 08 and R03-G17-03 and are not
applicable here. Questions whose answer was a proposal at specify are settled in §Clarifications, session
2026-12-26 (clarify).

- Q1: How does a fragment know which lantern, crystal, pointer or crown it belongs to? → A: by a coded copy of each
  merged part through the shared `VertexCode` (scale 16, uv.x), with runs from the R03-G17-04 merge order and the
  shared builders' exact vertex counts: emitters part code 2e for emitter e's lantern (6(2b + 2)² − 4 vertices) and
  2e + 1 for its badge and marks (6 · outline points + marks · (4s² + 1)); fruits part code 2i for fruit i's crystal
  (37 vertices on every row) and 2i + 1 for its badge and marks; prism k code 0 for the body (18 vertices) and 1 for
  the pointer (4s² + 1 for a sphere, 6(2b + 2)² − 4 for a cube); flares code j for the j-th reached fruit's crown
  (6 · 6 · (2a + 2) vertices). Ground, foliage and beam parts carry no code (one class each; a beam's states are its
  own per-draw uniforms, and only its caps are re-marked, FR-006). Largest code 11 (6 fruits), below the scale 16.
  Totals that do not match the part's vertex count are the edge case "part codes cannot be built". Rejected: one part
  per lantern, crystal or crown (up to 16 more draw calls) and codes from positions (badges and marks of one object sit
  inside its cell's cube).
- Q2: How do the states reach the shader? → A: as per-draw uniforms read from the snapshot's records and the level
  only: emitters `u_emitters[4]` (hue); fruits `u_fruits[6]` (target hue, state ripe 0 / dark 1 / bruised 2);
  prism `u_prism` (entries > 0, pinned, shift, the body's cell centre and height for the film); flares
  `u_crowns[6]` (the reached fruit's target hue and ripe or bruised); beam `u_knots[8]` (per drawn bend b: the arc
  fractions s_in and s_out of the elbow's first and last ring, read from the tube mesh's uv.y, the hue entering the
  bend and the bent prism's shift δ), `u_beam` (the emitter's hue, the bend count, the arc fraction where the last
  leg starts, and arrives 1 when the record's end is a fruit, 0 otherwise); `u_solved` (judgement text "solved"). A
  state change is a uniform only: a turn rebuilds no mesh the R03-G17-04 cache would keep. Rejected: tracing or
  shifting in GLSL (shaders only portray truth).
- Q3: How does a beam show the hue transform? → A: its colour is the wheel colour of a step that is constant along
  straight legs and sweeps forward by δ across each elbow: on leg 0 the emitter's hue h_0; across bend b, between
  s_in(b) and s_out(b), h_b + δ_b · t with t = (s − s_in) ÷ (s_out − s_in); after it h_(b+1) = h_b + δ_b (clarify Q2).
  The hue is held as an unreduced step (h_0 + Σ δ), so `vc_hueWheel` reduces it once; on the CPU the integer
  step (h_0 + Σ δ) mod 12 of a leg equals the field's hue after the same prisms. Rejected: one hue for the whole tube
  (the record's final hue paints every leg wrongly, counterexample 2), a linear sweep over the whole tube (light
  would change hue in straight legs where no prism acts, counterexample 3) and a linear RGB blend (it leaves the
  wheel and greys mid-elbow).
- Q4: Which parts glow, and in which colours? → A: every beam, every ripe crystal and, only when the orchard is
  solved, the crowns. A ripe crystal is a lamp of its target hue levelled to one luminance whatever the hue (the
  `levelled` term, clarify Q1) and scaled by fruitGlow, uncapped; a dark crystal is smoked glass of its target hue
  (capped 0.07); a bruised crystal and a broken crown are tinted warning red, capped 0.25, never emitting. A full
  crown is a levelled lamp of its fruit's hue capped at 0.25 while unsolved and uncapped when solved (the orchard
  blazes). Lanterns are frosted glass tinted towards their hue (capped 0.20); badges are lamps of their hue capped at
  0.25 (their glyph shape and marks carry the hue without colour); prism bodies are clear translucent glass (opacity
  prismAlpha 0.50, plan O9) with a thin film scaled by glassSheen, capped 0.20 while a beam enters them and 0.12 when
  none does, so the elbow shows through; a turnable pointer is a soft frosted lamp (capped 0.25), a pinned one lit steel
  (capped 0.07); ground and foliage are dark (capped 0.07). A lost beam (end leaf, emitter, out or loop) fades along its
  last leg to tailLevel of its core and is capped at 0.25 from the leg's midpoint on (clarify Q3). Rejected: glowing
  warnings (a bruised fruit would bloom like a ripe one), raw hue colours for crystals and crowns (the twelve hues
  differ in luminance, so equal fruits would blaze unequally) and colour-only states (states also differ in brightness,
  in crown shape and, for pointers, in shape).
- Q5: At which settings are the lit stills drawn? → A: the five curriculum levels of R03-G17-04's stills (po-001,
  po-021, po-041, po-061, po-081) at their stored target settings (every one solved, model), tier 0, beat 0,
  256 × 256, stored under `docs/apps/photon-orchard/stills-lit/ios27/` with `SHA256SUMS` in this gate; X-R03-G17 adds
  the `ios26/` folder, its PNGs within 2/255 per channel of these (plan O4, ruled 2026-12-26); the bruised,
  broken-crown, dark-crystal, lost-tail and pinned-pointer classes are checked on start settings that show them: po-047
  start (a bruised fruit, a dark fruit, a beam that leaves the lattice, a pinned prism) and po-025 start (a beam that
  reverses at a prism back to its emitter, a dark fruit), drawn but not stored. Rejected: start settings for the stored
  stills (the solved blaze would not show) and byte equality across runtimes (the blur's rounding is not guaranteed
  equal). The stills come from the GL renderer on the iOS 27.2 simulator (iOS 26.5 at X-R03-G17); the host (macOS) has
  no GL drawing (`PhotonOrchardExperience` links VisualCoreRendering on iOS only, Package.swift:282–288) and proves the
  twin, codes, states and digest.

### Session 2026-12-26 (clarify)

Resolved by the lead under the owner's standing delegation with the recommended option of each specify open point;
rejected alternatives recorded.

- Q1: Lift the levelled hue? → A: yes, `LitShading.levelled(_ colour:, luminance:)` = colour ÷ Y(colour) · luminance
  (zero for a colour of zero luminance), GLSL twin `vc_litLevelled` in a new `vc/level.glsl` (a new file, so no existing
  expanded source changes), API baseline +1 line; Color Vaults' `VaultShading.pool` adopts it in its CPU twin bit for
  bit (the same operation order, `h / y * k`) with its pinned look digest and parity unchanged, and its GLSL only if its
  ten lit stills stay byte-equal (the five iOS 27 ones checked here, the five iOS 26 ones at X-R03-G17). Rejected: a
  Photon Orchard copy (rule 13: the second game writing it) or raw hues (unequal blaze between hues).
- Q2: Where does a beam change hue? → A: a forward sweep by δ across each elbow, constant on legs (clarification 3).
  Rejected: a hard step at the elbow's midpoint (no visible transform), a sweep over the whole tube (counterexample 3).
- Q3: How does a lost beam end? → A: its last drawn leg fades to tailLevel 0.25 of its core, capped at 0.25 from the
  leg's midpoint (a brightness cue that needs no colour or new mesh). Rejected: an end-cap shape per end kind (a new
  part kind and mesh bound, declined at R03-G17-04 clarify), or no cue (a reversal reads as an arrival).
- Q4: Does the prism show its shift without colour here? → A: no; this gate shows the shift as the hue sweep inside the
  prism, and the colour-free glyph clue of δ on the prism glass (shared `HueGlyphClue`, `vc/hueclue.glsl`) belongs to
  R03-G17-07, as Color Alchemy Spires' clues came at R03-G05-07. Rejected: etch the clue now (adds the clue uniforms and
  a parity class to this gate).
- Q5: Which settings show the non-target classes? → A: the po-047 and po-025 start checks, drawn and measured but not
  stored (as Color Vaults' cv-001 and cv-081 start checks). Rejected: store them as two more stills per runtime (more
  simulator time for no new requirement).

## Product meaning

The look is what makes Photon Orchard recognisable: a small glass orchard floats over a dark bed under a deep night
sky, and light is the puzzle made visible. Lanterns of frosted glass, each tinted to its hue, send glowing light
tubes through the lattice; inside every triangular glass prism the tube bends in a smooth elbow, and across that
elbow its colour turns along the wheel by the prism's shift, so the light enters in one hue and leaves in the next, and
the player sees it turn through the translucent glass. A slow pulse runs along every beam from its lantern. Crystalline
fruits hang in their cells: a fruit reached only by its own hue flares in that hue, a fruit reached by a wrong hue turns
a dull warning red with a broken crown, and a fruit no light reaches stays smoked and dark. A beam that is lost (blocked
by a leaf, bounced back, out of the lattice or caught in a loop) dims along its last leg instead of arriving. When every
fruit is ripe the crowns ignite and the orchard blazes. Prism glass shimmers with thin-film bands; pinned prisms carry a
steel cube, turnable ones a soft glowing sphere. This feature lights the meshes of R03-G17-04, adds the hue sweep, pulse
and lost-beam fade of the beams, the fruit and crown states, the solved blaze, the backdrop and the glow, and keeps the
picture safe (no flashing) and affordable on every quality tier. The picture only portrays the truth: nothing in the
shading changes what the rules judge.

## User Scenarios & Testing *(mandatory)*

### User Story 1 - Crystalline fruits and glass prisms over dark foliage in a deep night (Priority: P1)

The player sees ripe crystals flare in their hue, prisms as clear glass with thin-film shimmer, lanterns as frosted
glass in their hue, dark leaf tufts and a dark bed, and behind them a palette backdrop brightest under the orchard
that fades to black at the corners.

**Why this priority**: this is the hero art and the game's identity.

**Independent Test**: draw the five curriculum stills at their target settings through the GL path at tier 0 and
measure each class's masked pixels (`ProjectedCoverage`); compare GPU shading with its CPU twin on a parity grid.

**Acceptance Scenarios**:

1. **Given** a compiled scene at tier 0, a target setting and pulse and rhythm amplitudes 0, **When** it is drawn lit,
   **Then** ripe crystals, crowns and beams are each brighter in mean luminance than prism bodies, prism bodies brighter
   than the ground, entered ones also brighter than the foliage, and every part except the ground brighter than the
   backdrop (the bed is a dark silhouette, its mean printed and above 0), over masks of at least 4 pixels; a part facing
   away from the key light is still visible (ambient), never pure black.
2. **Given** a grid of normals, view directions, hues (integer and fractional steps), film heights, codes, states
   and beats, **When** the GPU shading and its CPU twin are evaluated for each class and for the backdrop, **Then**
   they agree within 2/255 per 8-bit channel.
3. **Given** a ripe crystal of any of the 12 hues at the same fruitGlow, **When** its emissive term (the levelled hue
   times fruitCore · fruitGlow) is evaluated, **Then** its luminance is fruitCore · fruitGlow for every hue within
   1e-9, so equal fruits blaze equally whatever their hue.

### User Story 2 - Beams show the hue transform inside every prism (Priority: P1)

Each beam keeps its hue along straight legs and turns along the wheel by the prism's shift across each elbow; a slow
pulse runs from the lantern to the end.

**Why this priority**: "GLSL hue transforms" is the hero art, and h_next = (h + δ) mod 12 is the game's rule; the
player must see which hue leaves each prism. The elbow lies inside the prism body, so the body is translucent (plan O9,
ruled): the player reads the arriving hue, the turn and the leaving hue through the glass (research D15).

**Independent Test**: on the host, derive every beam's knot table from the records for start and target settings
of every curriculum level, and compare each leg's integer step with the field's hue after the same prisms.

**Acceptance Scenarios**:

1. **Given** a beam record with bends b_0 … b_(p−1), **When** its knots are derived, **Then** leg 0 has the
   emitter's hue h_0, leg j + 1 has the unreduced step h_0 + δ_(b_0) + … + δ_(b_j), and (that step) mod 12 equals
   the hue the field gives after the same prism entries; a beam that ends at a fruit ends at its record's final hue
   exactly.
2. **Given** a bend b with arc fractions s_in < s_out, **When** the beam colour is derived at s in that interval,
   **Then** it is `HueWheel.z12.linear(step: h_b + δ_b · (s − s_in) ÷ (s_out − s_in))`, equal at s_in to leg b's
   colour and at s_out to leg b + 1's within 1e-9 per linear channel; a shift δ = 0 leaves the colour constant.
3. **Given** a turn that changes a prism's direction, **When** the next frame is drawn, **Then** the new beam knots
   and prism, fruit and crown states reach the shader as uniforms; the prism and beam meshes are the R03-G17-04
   cache's for that setting.
4. **Given** a tier-0 target still before the glow pass, **When** it is drawn with and without its beams, **Then** at
   least 90 % of the elbow pixels that no opaque part but the ground covers are at least twice as luminous with the beam
   as without it and differ from it by at least 0.10 in OKLab, although they lie behind prism glass.
5. **Given** a prism body over any background, **When** the frame is blended, **Then** the pixel equals the twin's
   `encode(body) · α + background · (1 − α)` within 2/255 per channel, two bodies in a row included, and its linear
   luminance is at most the larger of the body's and the background's.

### User Story 3 - Fruits, crowns and lost beams show the verdict (Priority: P1)

Ripe crystals glow; a bruised crystal and its broken crown warn in red without glowing; dark crystals stay smoked; a
lost beam dims along its last leg; a solved orchard's crowns blaze.

**Why this priority**: the fruits are the goal and their states the proof; the player must see which light arrives
in which hue, which is wrong and when the orchard is solved.

**Independent Test**: on the host, derive fruit, crown, beam-end and solved states for start and target settings
of every curriculum level; in the target stills measure crystals, crowns and beams; in the po-047 and po-025 start
checks measure the warn, dark and tail classes.

**Acceptance Scenarios**:

1. **Given** a fruit record, **When** its state is derived, **Then** the crystal class is ripe, dark or warn exactly
   when the record's state is ripe, dark or bruised, the crown class (when the flares part holds one) is full or warn
   exactly when ripe or bruised, and the solved flag is exactly the judgement text "solved"; the derivation reads the
   snapshot's records only.
2. **Given** a beam record whose end is not a fruit, **When** it is shaded, **Then** its core falls linearly along
   its last drawn leg from 1 to tailLevel and the class is capped at 0.25 from the leg's midpoint on; a beam whose end
   is a fruit keeps its full core to the end.
3. **Given** a ripe crystal at fruitGlow 0.8, a beam at pulse gain 1 or a solved full crown, **When** it is shaded
   face-on in the CPU twin, **Then** its linear luminance reaches the glow threshold; **given** a bruised crystal, a
   broken crown, an unsolved full crown, a badge, a pointer, a lantern, a prism body, the ground, the foliage or a lost
   beam's tail end, **Then** it stays at or below 0.25, below the soft start.

### User Story 4 - A travelling pulse and a breathing glow, safely (Priority: P1)

The pulse runs along every beam; bright parts get a soft halo, yet the glow never washes out the orchard and never
flashes. Reduce Motion stops the pulse; Reduce Flashing halves the glow.

**Why this priority**: the moving light and the glow are the signature; photosensitive safety is not optional.

**Independent Test**: draw the stills with and without the glow and compare the band just outside the emitting
silhouettes; animate one beat period and count flashes per region.

**Acceptance Scenarios**:

1. **Given** tier 0 and a solved setting, **When** the glow runs, **Then** the 4-px band outside the ripe crystals',
   crowns' and beams' silhouettes gains at least 0.02 mean linear luminance over the same frame without glow, and
   backdrop pixels farther than 16 px from every part stay below 5 % luminance.
2. **Given** the beat animation, **When** one full beat period is drawn, **Then** no 8 × 8 region flashes more than 3
   times in any 60-frame window (shared flash counter: two opposing changes of at least 0.1 whose darker state is
   below 0.8).
3. **Given** Reduce Motion, **When** frames are drawn, **Then** the beat is held at 0 and two frames at different
   frame indices are byte-equal; **given** Reduce Flashing, **Then** the glow intensity is halved and the shared
   flash limit pass runs.

### User Story 5 - Adaptive quality, same picture everywhere, real hero stills (Priority: P2)

On every quality tier the game keeps its identity at a lower cost; the shared governor steps the tier with the frame
time. The same inputs give the same look everywhere, drawing never changes the game state, and the project keeps real
screenshots of the lit scene drawn by the GL renderer, not mock-ups.

**Why this priority**: the same app runs on every supported device; the visual regression (R03-G17-09) and the rules
depend on it.

**Independent Test**: a look digest pinned on the host and iOS 27.2; one still per tier; the play fingerprint before
and after drawing; five lit PNGs with their SHA-256.

**Acceptance Scenarios**:

1. **Given** the look table, **When** tiers 0 … 3 are drawn, **Then** tier 0 has full shading, film, pulse and glow;
   tier 3 has no glow, no pulse and no film (hues, the beam sweep, fruit, crown, pointer and tail states, the solved
   blaze and the backdrop stay).
2. **Given** the shared governor, **When** frames run over budget or recover, **Then** the drawn tier follows its
   level (shared rule, unchanged), and the look table's digest equals the pinned value on the host and
   iOS 27.2 (iOS 26.5 at X-R03-G17).
3. **Given** the five still levels at their target settings, beat 0, tier 0, **When** the still test runs with the
   write switch, **Then** five lit PNGs are stored with `SHA256SUMS` under
   `docs/apps/photon-orchard/stills-lit/ios27/`, and `PhotonOrchardPlay.fingerprint` (PhotonOrchardPlay.swift:192) is
   unchanged by drawing.

### Edge Cases

- A start where no fruit is reached (89 of the 100 starts, R03-G17-04): no flares part; the frame glows only from
  beams and ripe crystals.
- A beam that leaves at once (an emitter on the boundary facing out): a 2-point tube; its single leg is the last leg,
  so the whole tube fades (lost).
- A beam that reverses at a prism back to its emitter with no drawn bend (18 start readings, model; po-025 first
  among the counterexamples): the tube keeps the emitter's hue and fades towards the reversing prism's face; the
  hue the prism gives the returning light is in the record, not painted (counterexample 2).
- A beam in a loop (9 start readings, model; po-026 first): the drawn chain stops at its first repeated leg; its last
  drawn leg fades; nothing is drawn twice.
- A bend with shift δ = 0 (68 of the 438 drawn elbows over the 200 curriculum scenes, model): the colour is
  constant across the elbow.
- A shift δ = 11: the elbow sweeps eleven steps forward through the wheel, never one step back (the rule adds δ).
- Two beams through one prism, or one beam entering a prism twice: the body's state is "entered" (entries > 0) and
  carries no beam hue (each beam's tube shows its own hue).
- A pinned prism (155 in the curriculum): a steel cube pointer, never a glowing sphere.
- Prism in front of prism: the bodies are drawn far to near by the distance of their cell centres from the eye (ties by
  prism index), so the nearer glass tints the farther one; an elbow behind two bodies keeps a quarter of its encoded
  contrast. At most two bodies overlap in the seven checked scenes (model).
- A pointer in front of or behind its own body: pointers are opaque and drawn before the bodies, so a pointer behind
  the glass shows through it and one in front hides it.
- A `certifiedImpossible` level (fixture `r03-g17-cube`, not in the curriculum): the judgement is `impossible`, so
  no blaze; every other state is the physical one.
- A normal of zero length must not produce NaN colour; the shared base terms guard it. A zero-length elbow interval
  (s_out = s_in, impossible for a valid tube) takes the outgoing hue without dividing.
- A view-size change or context loss rebuilds programs, the GPU buffers of the coded copies and glow targets (the
  coded copies themselves are CPU data and are kept); nothing partial is drawn.
- The glow targets exceed the effect memory quota at a very large view: the shared effect renderer refuses the graph,
  passes the scene through without glow and records the error; at the largest supported view (2,048 × 2,732 px)
  every tier's graph fits the default quota (as in R03-G16-05).
- A shader compile failure on a runtime: the drawing falls back to the flat `PhotonOrchardGeometryDrawing` of R03-G17-04
  and records the reason; nothing crashes. That drawing stays opaque: elbows are hidden inside the bodies, the hue turn
  is not shown there, and the prism states read by their flat roles and shapes only.
- The part codes cannot be built for a part: that part is drawn lit with `VertexCode.uncoded` (code 0 everywhere)
  and the count uniform set to 0 in that part's own draw, so every vertex takes the part's non-emitting case (emitters:
  lantern of hue 0; fruits: the warn class; flares: the warn class; prism: the body); code 0 never borrows emitter 0's,
  fruit 0's or crown 0's state, so no false glow appears; the reason is recorded; every other part still draws lit.
- A beam's knots cannot be built (its tube's vertex count does not match its bends; cannot fire on a curriculum scene):
  that beam alone is drawn as the end of a lost beam in its emitter's hue without a sweep: tailLevel of the core over
  the whole tube, capped at 0.25, so it can never read as arriving; the reason is recorded; everything else draws as
  usual.
- A level outside the curriculum: palette prism and variety 1, 1, 1.
- A curriculum entry whose variety value lies outside its range (none in the stored curriculum; the variety sweep
  test): the drawing uses the neutral variety 1, 1, 1 and the throwing `OrchardVariety` initialiser names the refusal
  (`r3-g17.look`, "variety.<name>"); the look itself is never drawn with an unchecked value.

## Requirements *(mandatory)*

### Functional Requirements

- **FR-R03G1705-001**: The parts MUST be lit with one directional key light, a hemisphere ambient term and a specular
  highlight, in linear light, in GLSL ES programs of the experience compiled through the shared shader path; the base
  terms MUST be the shared `LitShading`/`vc/lighting.glsl`, the lamps the shared `LitShading.lamp`/`vc/lamp.glsl` and
  the glass the shared `GlassShading`/`vc/glass.glsl` and `vc/glassfilm.glsl` (no game copy).
- **FR-R03G1705-002**: Every hue colour MUST be the shared `HueWheel.z12` (CPU) and `vc_hueWheel` (GPU), integer
  steps for lanterns, badges, crystals and crowns and fractional steps for the beam sweep; ripe crystals and full
  crowns MUST use the hue levelled to one luminance (clarify Q1); no game palette replaces a hue.
- **FR-R03G1705-003**: A beam MUST be an uncapped lamp whose colour follows the knot table of clarification 3
  (constant on legs, a forward sweep by δ across each elbow) and whose core is beamCore times the shared
  `TravellingWave` gain at arc fraction s, length pulseLength · beamPulse, from an integer beat (frame index modulo
  the beat period), never from wall-clock time; Reduce Motion holds the beat at 0. A beam whose record does not end at
  a fruit MUST fade along its last drawn leg to tailLevel of its core and be capped at 0.25 from that leg's midpoint.
- **FR-R03G1705-004**: A ripe crystal MUST be an uncapped levelled lamp of its target hue at fruitCore · fruitGlow
  that reaches the glow threshold face-on; a dark crystal smoked glass of its target hue capped at 0.07; a bruised
  crystal and a broken crown tinted warning red capped at 0.25, never emitting; a full crown a levelled lamp of its
  fruit's hue capped at 0.25 unsolved and uncapped (crownCore · fruitGlow) when the judgement is "solved".
- **FR-R03G1705-005**: Prism bodies MUST be clear glass with a thin film whose thickness follows the height in the
  body (filmMin … filmMax) and whose share is scaled by glassSheen, capped at 0.20 when entries > 0 and 0.12 when none,
  drawn at opacity prismAlpha (equal for both states) through the translucent classes of the shared lit part drawing
  (premultiplied alpha, depth test on, depth writes off, back faces culled; contracts/translucent.md), after every
  opaque class and far to near by cell-centre distance from the eye, ties by index; a turnable pointer MUST be a frosted
  lamp capped at 0.25 and a pinned one lit steel capped at 0.07; lanterns MUST be frosted glass tinted towards their hue
  (capped 0.20) and badges lamps of their hue capped at 0.25; the ground and foliage MUST be dark (capped at 0.07).
- **FR-R03G1705-006**: Lantern, badge, crystal, crown, pointer, beam and solved states MUST be derived from the
  snapshot's records, its judgement text and the level it was compiled from (fingerprint equal) only, and MUST reach
  the shader as uniforms (clarification 2); the vertices MUST carry the codes of clarification 1 through the shared
  `VertexCode` (scale 16), each beam's caps re-marked by `VertexCode.cappedTube` so uv.y is the arc fraction.
- **FR-R03G1705-007**: The frame MUST be drawn over the shared radial backdrop (`RadialGradient`,
  `RadialBackdropFrame`) centred on the projection of the scene's bounds centre, in the level's palette (dawn,
  verdant, prism, dusk, aurora) and below 5 % luminance everywhere.
- **FR-R03G1705-008**: The shading MUST have a CPU twin evaluated from the same look settings; GPU and twin MUST agree
  within 2/255 per 8-bit channel on a parity grid for every class and the backdrop, and for the composite of a prism
  body over known backgrounds, on iOS 27.2 here and on iOS 26.5 at X-R03-G17.
- **FR-R03G1705-009**: The frame MUST pass through the shared emissive pass configured from the tier's shared
  `GlowSetting` with its Reduce Flashing rule (intensity halved, shared flash-limit pass); no other post-processing is
  added. A look table MUST define tiers 0 … 3 (film, pulse, rhythm and glow per tier; light, hues, states, caps and
  backdrops the same on every tier; tier 3 without glow, pulse or film) whose levels equal the presenter's quality
  levels (`qualityTiers`, declared at R03-G17-06/07), the tier MUST come from the shared `FrameTimeGovernor`
  (unchanged), and the table MUST have a SHA-256 digest of its canonical encoding written with the shared
  `LookEncoding`, pinned in tests and equal on the host and iOS 27.2 (iOS 26.5 at X-R03-G17).
- **FR-R03G1705-010**: Drawing MUST NOT change the play state (fingerprint unchanged) and MUST NOT feed back into the
  rules. Programs, coded copies and glow targets MUST belong to the GL context that made them, be rebuilt after a
  context loss or resize and released on a memory warning, with no leaked GPU objects, through the shared lit drawing
  and lifecycle; a shader build failure MUST fall back to the flat drawing of R03-G17-04 and record the reason.
- **FR-R03G1705-011**: Invalid look settings (non-finite values; a field outside its range; filmMin not below
  filmMax; pulse plus rhythm amplitude above 0.8; a beat period outside 60 … 720; a backdrop channel above 0.05; a glow
  soft start not above 0.25; tailLevel above 0.5; a tier outside 0 … 3; a variety value outside its curriculum range;
  part codes or beam knots that cannot be built) MUST be refused with reason code `r3-g17.look`, the first failure
  named.
- **FR-R03G1705-012**: Five lit stills MUST be drawn on iOS 27.2 (and on iOS 26.5 at X-R03-G17) off screen through the
  GL path and stored as PNG evidence with `SHA256SUMS` (the final render: backdrop, parts and the tier-0 shared emissive
  pass); a later run without the write switch MUST compare its digests with that file; the class order of SC-002 is
  measured on a second draw of the same frame before the glow pass; the photosensitive check MUST use the shared flash
  counter; the still and parity tests MUST use the shared `StillProbe`, `ParityRun` and `ProjectedCoverage`. Any piece a
  second game would copy MUST go to VisualCore with a CPU twin where it has GLSL, `///` docs, tests, an API baseline
  update and the reference regression (here: the levelled hue, clarify Q1, and on branch A the
  translucent classes with the far-to-near order, contracts/translucent.md).

### Input schema

`OrchardLook` per tier: `tier` (0 … 3); the shared `LitLight`; `lanternTint`, `prismTint` (0 … 1, glass share towards
the hue or frosted white), `prismAlpha` (0.35 … 0.6, the opacity of prismLit and prismDark), `warnTint` (0 … 1),
`fruitCore`, `crownCore` (0 … 2, the levelled luminance before fruitGlow), `beamCore` (0 … 4), `pointerCore`,
`badgeCore` (0 … 1), `tailLevel` (0 … 0.5), `filmMin`, `filmMax` (nm, 100 … 800, min < max), `filmIndex` (1.2 … 2.0, the
shared thin film's own range), `filmShare` (0 … 1), `pulseLength` (0.05 … 1 of a beam), `pulseAmplitude` (0 … 0.5),
`rhythmAmplitude` (0 … 0.3), `beatPeriod` (60 … 720 frames), five backdrops (the shared `RadialGradient`, each channel ≤
0.05, the same outer colour, radius and falloff), the shared glow setting (nil or threshold 0 … 16, knee 0 … 1,
intensity 0 … 1.5, radius 1 … 16, quality 0 or 1). Drawing inputs, not look fields: the palette name and the three
variety values of the curriculum entry (fruitGlow, glassSheen, beamPulse). Constants of the twin (one owner, read by the
GLSL): steel (0.78, 0.80, 0.85), frosted (0.90, 0.92, 0.95), red (1.0, 0.20, 0.15), soil (0.10, 0.12, 0.10), leaf
(0.066,
0.176, 0.088; A32), albedo 0.30, lamp albedo 0.15 (beams, crystals, crowns), cap 0.25, metal cap 0.07, glass cap 0.20,
dark-glass cap 0.12, glass rim power 2.5 and intensity 0.35, glow threshold 0.55, film edge power 0.

Proposed values (tuned at implement and recorded in research): the shared light of the earlier looks (key (0.35,
−0.45, 0.82) normalised, intensity 0.9, sky (0.10, 0.11, 0.14), ground (0.03, 0.03, 0.04), specular 48 / 0.35);
lanternTint 0.5, prismTint 0.15, prismAlpha 0.50, warnTint 0.8, fruitCore 0.70, crownCore 0.70, beamCore 1.6,
pointerCore 0.5, badgeCore 0.5, tailLevel 0.25, film 250 … 520 nm at index 1.45, pulseLength 0.5, beat period 240 frames
(4 s at 60 frames per second); backdrop inners dawn (0.034, 0.020, 0.014), verdant (0.010, 0.030, 0.014), prism (0.020,
0.016, 0.036), dusk (0.030, 0.014, 0.026), aurora (0.008, 0.030, 0.028), outer (0.002, 0.004, 0.003), radius 1, falloff
1.5.

| Tier | Film share | Pulse amplitude | Rhythm | Glow (threshold, knee, intensity, radius, quality) |
|---|---|---|---|---|
| 0 | 0.50 | 0.25 | 0.10 | 0.55, 0.5, 1.1, 8, half |
| 1 | 0.50 | 0.25 | 0.10 | 0.55, 0.5, 0.9, 6, half |
| 2 | 0.35 | 0.15 | 0.08 | 0.55, 0.5, 0.8, 4, quarter |
| 3 | 0 (none) | 0 (none) | 0.08 | none |

With the variety applied: film share 0.425 … 0.575 at tier 0 (glassSheen, capped at 1); pulse length 0.45 … 0.55
(beamPulse); fruit and crown luminance 0.56 … 0.84 before the albedo term (fruitGlow); the glow intensity is not scaled
(no variety names it), so it stays at most 1.1 ≤ 1.5. The tier table has the shape Color Vaults recorded (R03-G16-05);
the values are this game's and the digest its own.

**Classes.** With base = `LitShading.base`, spec = `LitShading.specular` as a grey, h the hue colour,
lev(h, L) = the levelled hue (clarify Q1: h ÷ Y(h) · L), lamp(c, a, k) = `LitShading.lamp` and warn =
`GlassShading.tint(white: steel, colour: red, share: warnTint)`:

- ground: capLuminance(soil · albedo · base + spec, 0.07); foliage: capLuminance(leaf · albedo · base + spec, 0.07);
- lantern: capLuminance(`GlassShading.colour`(tint(frosted, h_e, lanternTint), film at filmMax), 0.20);
- badge: capLuminance(lamp(h, 0.30, badgeCore), 0.25) (emitter hue or fruit target hue);
- prismLit / prismDark: capLuminance(`GlassShading.colour`(tint(frosted, frosted, prismTint), film of the body height at
  filmShare · glassSheen), 0.20 / 0.12), opacity prismAlpha (every other class 1);
- pointerTurn: capLuminance(lamp(frosted, 0.30, pointerCore), 0.25); pointerPinned: capLuminance(steel · albedo ·
  base + spec, 0.07);
- crystalRipe: lamp(lev(h_t, 1), 0.15, fruitCore · fruitGlow), uncapped; crystalDark: capLuminance(h_t · albedo ·
  base + spec, 0.07); warn (bruised crystal, broken crown): capLuminance(lamp(warn, 0.30, badgeCore), 0.25);
- crownHeld (unsolved): capLuminance(lamp(lev(h_t, 1), 0.15, crownCore · fruitGlow), 0.25); crownBlaze (solved): the
  same lamp uncapped;
- beam: lamp(h(s), 0.15, beamCore · g(s) · f(s)), uncapped, where f(s) = 1 on every leg of a beam that arrives and
  on every leg but the last of a lost beam, and falls linearly from 1 to tailLevel along a lost beam's last leg, the
  class capped at 0.25 from that leg's midpoint;
- backdrop: the palette's `RadialGradient.color(at: q)`;

every class is then `LitShading.fitted` and `LitShading.encode`; the two prism classes are multiplied by their opacity
after the encoding and written with it (premultiplied).

**Canonical encoding.** Line "po-look 1"; the constants line (`LookEncoding.constantsLine` of steel,
frosted, red, soil, leaf, albedo, lamp albedo, cap, metal cap, glass cap, dark-glass cap, rim power, rim intensity,
glow threshold, film edge power); then per tier: tier, `LitLight.encodingFields`, lanternTint, prismTint, prismAlpha,
warnTint, fruitCore, crownCore, beamCore, pointerCore, badgeCore, tailLevel, filmMin, filmMax, filmIndex, filmShare,
pulseLength, pulseAmplitude, rhythmAmplitude, beatPeriod, the five backdrops' `encodingFields` in palette order (dawn,
verdant, prism, dusk, aurora, `PhotonOrchardCompiler.varietySpec` order), `GlowSetting.encodingFields`.

### Nonfunctional guardrails

- Determinism: the look, twin, codes, knots, states, backdrop and governor use no time, randomness or noise; the beat
  is the only animation input; equal inputs give equal pixels on one runtime and within 2/255 across runtimes.
- Cost: the twin and state derivation are O(parts + records + bends) per snapshot; coded copies O(part vertices) per
  changed part, kept by the shared `CodedPartCache`; a turn recodes only the parts whose mesh changed (the turned
  prism, the flares), and a changed beam gets its caps re-marked and carries no code; states and knots are uniforms.
- Portability: GLSL ES 3.0 through the shared expansion, no extension beyond those R03-F02 proved on both runtimes;
  at most about 32 uniform vectors per program (beam: 8 knots, 1 beam vector and the look; model at plan), inside the
  ES 3.0 minimum of 224 fragment uniform vectors, counted as R03-G16-05 counted them (`ShaderProgram.uniforms`, array
  size times matrix columns, without `u_mvp`) and printed as `PROBE uniform-vectors <program> <count>`.
- Memory: beside the R03-G17-04 meshes, at a 1,290 × 2,796 px view a frame holds the effect scene target (about
  14 MB), an owned colour and depth target (about 29 MB), at tier 0 two half-size blur targets (about 14 MB) and the
  coded copies (at the rules maximum 3,548 emitter, 3,264 fruit, 3,184 prism and 1,728 crown vertices at row 0, 11,724 ×
  32 bytes = 375,168 bytes; the prism copies are uploaded twice, for body and pointer, at most 101,888 bytes more;
  model) and the re-marked beam copies (at most 4 × 76 × 11 = 3,344 vertices, 107,008 bytes, at 8 bends each); all
  released on a memory warning.
- Test time: the new host suites spend at most 30 s of test time; Photon Orchard runs in CI group a
  (`.github/workflows/ci.yml:295–296`; last local mirrors 379.7 s `R03-G23-02.ci-mirror-a`, 335.4 s
  `R03-G25-02.ci-mirror-a`), re-measured at implement: above 432 s (80 % of 540 s) the record notes a warning, past
  459 s (85 %) the group's heaviest game moves to another group rather than a test being shortened. No soak or long
  replay run; flash and pulse checks are one beat period (240 frames) at 128 × 128.

### Key Entities

- **OrchardLook / OrchardLookTable**: the look of one tier (above); the four tiers and their digest.
- **OrchardPalette / OrchardVariety**: the five backdrop palettes by curriculum name; the entry's three checked
  variety values (neutral 1, 1, 1 outside the curriculum).
- **OrchardPartCodes**: the coding rules of the emitters, fruits, prism and flares parts (runs by merge order and
  exact vertex counts).
- **OrchardStateUniforms**: the emitter, fruit, crown, prism, beam-knot and solved values of one snapshot.
- **OrchardShading (CPU twin)**: the colour of each class from the shared terms, and the backdrop colour.
- **PhotonOrchardLitDrawing** (iOS): draws a snapshot lit, with codes, states, knots, beat and backdrop, through the
  glow, and falls back to `PhotonOrchardGeometryDrawing`.
- **Lift**: the levelled hue, `LitShading.levelled(_:luminance:)` with its GLSL twin (clarify Q1).
- **Lift (plan O9)**: translucent classes of `LitPartDrawing` and the far-to-near order, shared with R03-G18-05;
  whichever gate implements first lifts them (contracts/translucent.md).

## Success Criteria *(mandatory)*

### Measurable Outcomes

- **SC-R03G1705-001**: GPU shading equals its CPU twin within 2/255 per channel over a 64 × 64 parity grid for each of
  the 14 surface classes (ground, foliage, lantern, badge, prismLit, prismDark, pointerTurn, pointerPinned,
  crystalRipe, crystalDark, warn, crownHeld, crownBlaze, beam) and the backdrop in each of the 5 palettes (19 grids)
  on iOS 27.2. The GPU composite of prism bodies equals the twin's blend within 2/255 over 8 known backgrounds, one and
  two bodies deep. X-R03-G17 repeats the grids and the composite on iOS 26.5.
- **SC-R03G1705-002**: In 5 of 5 tier-0 target stills, drawn with pulse and rhythm amplitudes 0 and measured before
  the glow pass over masks of at least 4 px, ripe crystals, crowns and beams are each above prism bodies, prism bodies
  above the ground, entered bodies also above the foliage, and every measured part except the ground above the backdrop
  (a body no beam enters may lie below the foliage: model 0.034 … 0.052 against 0.039 … 0.043). In the same stills at
  least 90 % of the elbow pixels meet US2 AC4 (model 100 % of 494, at least 61 per still); in the twin, over the
  backdrops and the ground at the authored view, an elbow at gain 1 is at least 2.5 times as luminous through a body as
  the body alone (model 3.82), one hue step stays at least 0.015 and two steps 0.030 apart in OKLab (0.0200, 0.0408),
  and an entered body is on average at least 1.25 times as luminous as the same body not entered (1.35 … 1.53). A class
  is measured where no other class but the ground covers it, the ground where no class covers it (plan §Host SwiftPM
  commands, simulator matrix); ripe crystals, crowns, beams, prism bodies and the ground must each hold at least 4 px in
  every still, else the check fails; any other class below 4 px is printed as skipped.
- **SC-R03G1705-003**: Over the 200 curriculum scenes (100 levels × start and target), 100 % of coded vertices decode
  to their lantern, badge, crystal, pointer or crown; 100 % of drawn legs' integer steps equal the field's hue after
  the same prisms (438 elbows over 326 beams, model); 100 % of the 174 beams that end at a fruit end at their
  record's final hue (colour within 1e-9 per linear channel); the 18 start reversals keep the emitter's hue (model).
- **SC-R03G1705-004**: Crystal, crown, pointer, beam-end and solved states equal the records and judgement in 100 % of
  the 200 scenes (start: 7 ripe, 4 bruised, 152 dark fruits and 152 lost beams; target: 163 ripe fruits, 0 lost beams
  and 100 solved; model); in the CPU twin over the parity grid every capped class stays at or below its cap, a prism
  body over any background that does not glow stays below the glow soft start 0.275 (model 0.2242) and every glowing
  class reaches 0.55 at its stated condition (beam at gain 1, ripe crystal at fruitGlow 0.8, solved crown).
- **SC-R03G1705-005**: In 5 of 5 tier-0 target stills the glow raises the mean linear luminance of the 4-px band
  outside the ripe crystals', crowns' and beams' silhouettes by at least 0.02; backdrop pixels farther than 16 px
  from every part stay below 5 % luminance; at tier 3 (no glow graph) the band's mean changes by less than 0.005.
- **SC-R03G1705-006**: Over one beat period (240 frames at 128 × 128 px) no 8 × 8 region shows more than 3 flashes in
  any 60-frame window (WCAG 2.x general flash threshold) by the shared flash counter; with Reduce Flashing the glow
  intensity is half and the flash-limit pass runs; with Reduce Motion two frames at different frame indices are
  byte-equal.
- **SC-R03G1705-007**: The look-table digest is equal on the host and iOS 27.2 (iOS 26.5 at X-R03-G17); at least 10
  invalid looks are refused with `r3-g17.look`, each naming its field; a forced shader failure draws the flat
  fallback; 0 leaked GPU objects after release; 0 changes to the play fingerprint; the 3 counterexamples are each
  caught as stated.
- **SC-R03G1705-008**: 5 lit stills from iOS 27.2 are stored with `SHA256SUMS`; X-R03-G17 stores the five of iOS
  26.5 and compares them at 2/255 per channel; the po-047 and po-025 start checks show the warn, dark, pinned and tail
  classes they hold; the lift (if accepted at clarify) passes its tests, grows the API baseline by exactly one
  declaration line (three when this gate also lifts the translucent classes, contracts/translucent.md) and the
  seven-step reference regression passes in two chunks with every adopting game's pins and stored stills unchanged; CI
  group a's mirror stays within 459 s; the lit frame's GPU cost is measured on devices only, never claimed from a
  simulator.

## Model predictions

Drafting computations (2026-12-26, not kept): the committed R03-G17-04 model (`.autonomy/private/lead-scripts/g1704`:
the field, the drawn chain) and the committed R03-G16-05 model (`.autonomy/private/lead-scripts/g1605`: the wheel, the
shared light, the lamp) were imported over the stored curriculum (file SHA-256 `219456cc…`). The plan writes this
gate's own model (`g1705`), which must reproduce Color Vaults' pinned look digest `5c9ae0cc…0b30` and R03-G17-04's
records digest `487de9e7…` before predicting, and prints a prediction digest. Values (chosen at specify unless cited):

- States over the 200 scenes (start / target): fruits ripe 7 / 163, bruised 4 / 0, dark 152 / 0; beams 163 / 163,
  ending at a fruit 11 / 163, out 109 / 0, at an emitter 28 / 0, at a leaf 6 / 0, in a loop 9 / 0; drawn chains
  stopping at an object 19 / 163, at the boundary 109 / 0, at a repeat 35 / 0; prisms entered 205 / 266, not entered
  130 / 69; pinned 155 per setting; solved 0 / 100. First starts showing a class: lost out po-001, reversal to the
  emitter po-002, loop po-026, bruised po-047, leaf po-053.
- Beams: at most 3 drawn bends per beam over the curriculum (0: 26, 1: 176, 2: 110, 3: 14 beams), 8 by the rules;
  438 drawn elbows, shifts 0 … 11 at bends 68, 43, 35, 44, 27, 34, 29, 37, 36, 19, 31, 35. A drawn leg's end hue
  differs from the record's final hue in 18 readings, all at starts, all reversals back to the emitter with no drawn
  bend (po-025, po-033, po-049, po-050, po-057, po-060 (2), po-061, … ).
- Shared terms (from the R03-G16-05 model, no specular): base luminance 0.030722 (facing −z) … 1.002944 (facing the
  key); beam at gain 1 at least 0.557730 over 48 fractional steps (the Color Vaults tube class, same formula and
  constants); a lost tail's end at tailLevel 0.25 at most 0.219852; a ripe crystal at lamp albedo 0.15 and fruitCore
  0.70 lies at 0.564509 (fruitGlow 0.8, darkest normal) … 0.991054 (fruitGlow 1.2, brightest normal), below 1
  without the specular; the specular glint does pass 1 and is fitted to white, over at most about 10 % of a sphere's
  disc at fruitGlow 1.2 (0.6 % at 0.8, 2.9 % at 1.0; checklist step); at lamp albedo 0.30 it would reach 1.142107
  (rejected). A badge before its cap is at least 0.177052. Glow soft start 0.55 · (1 − 0.5) = 0.275 above the largest
  cap 0.25.
- Stills (target settings, all solved, palette and variety from the curriculum): po-001 verdant (1 beam, 1 bend, 1
  ripe fruit); po-021 dusk (1 beam, 3 bends, hues 11 → 9 → 4 → 5); po-041 prism (1 beam, 2 bends); po-061 prism (2
  beams, 3 bends, 3 leaves); po-081 dawn (2 beams, 4 bends, 4 leaves, one pinned prism). Start checks: po-047 (fruit 0
  bruised by hue 3 against target 1, fruit 1 dark, beam 0 out, prism 1 pinned; judgement `unripe:1:0:0`) and po-025
  (beam 0 of hue 3 reverses at prism 0, shift 4, back to its emitter; the fruit dark).
- Codes (rules maximum, row 0): emitters ≤ 4 × (380 + 507) = 3,548 vertices, fruits ≤ 6 × (37 + 507) = 3,264, prisms
  ≤ 8 × (18 + 380) = 3,184, crowns ≤ 6 × 288 = 1,728; largest code 11.
- Prism glass at opacity 0.50 (model parts 4 and 5; encoded-space blend, authored view): the ratios and distances of
  SC-002; an elbow at the pulse trough still 2.92 times the body; a ripe crystal behind glass at least 1.41 times the
  brightest capped or dark class behind the same glass. Seen from below, an uncapped underside looks the same entered or
  not (true of opaque bodies too); the sides and the beam carry the state. With opaque bodies 119 of 504 elbow pixels
  were visible.
- Look table digest: unknown until the table is tuned; pinned by the RECORD rule after two agreeing host runs.

## Lessons applied up front

- **Declare quality tiers.** The look table's four tiers must equal the presenter's quality levels: Photon Orchard's
  `qualityTiers` declaration (made when the presenter is written, R03-G17-06/07) lists exactly the levels this table
  defines, or the X follow-through app test fails (memory lesson "Declare quality tiers at P05").
- **Probes print every promised field.** `PROBE po-look-digest <hex>`; per still `PROBE lit-still <id> <runtime>
  sha256=<hex>` and `PROBE lit-order <id> <class> <mean> <pixels>` (or `skipped`); `PROBE glow-band <id> <gain>`;
  `PROBE crystal-level <hue> <luminance>` (one line per hue 0 … 11); `PROBE flash <max>`; `PROBE codes <scenes>
  <vertices> <mismatches>`; `PROBE knots <beams> <elbows> <leg-hue mismatches> <end-hue mismatches>`;
  `PROBE glass <elbow ratio> <trough ratio> <one step> <two steps> <entered ratio> <quiet maximum>`; `PROBE
  glass-composite <maxError>`; `PROBE elbow-visible <id> <pixels> <clear> <minimum ratio>`; `PROBE classes <setting>
  <class> <count>` for every class of §Model predictions; the probe suite never fails, the tests assert.
- **Reasons that cannot fire are listed, each with its owning test:** `OrchardLookError.codes` on any curriculum
  scene (totals match by the model; the codes sweep test); `OrchardLookError.knots` on any curriculum scene (the knot
  sweep test over 4 rows); `VertexCode` "scale", "code" and "total" (scale 16 > code
  11; same test); `cappedTube` "tube" (every tube has at least 2 points and 4 … 10 sides; the beam knot test);
  `OrchardLookError` "amplitudeSum" (the ranges end at 0.5 and 0.3, their sum is the cap 0.8; `invalidLooksAreRefused`);
  `GlowSetting` "softStart" and "intensity" for the standard table (0.275 > 0.25; 1.1 ≤ 1.5; the table test);
  `RadialGradient` refusals for the five palettes (channels ≤ 0.05; the table test); `LitLight` refusal for the
  standard light (the table test); `OrchardVariety` refusal for every stored entry (ranges of R03-G17-03; the variety
  sweep test); the effect quota at 2,048 × 2,732 px (the drawing's quota test); the fit to white for a ripe crystal
  without the specular (luminance ≤ 0.991054; the twin bound test). Each is asserted, not assumed.
- **Run-check argvs are argument lists only:** no `bash -c`, `python3 -c` or pipes; environment switches
  (`TEST_RUNNER_VC_WRITE_STILLS`) live in the shell environment; every argv path is relative.
- **Stills from the GL renderer** on the iOS 27.2 simulator (chosen by runtime, `sim-27.2`), built once, then tested in
  separate runs under 540 s each, one after the other; the host proves the twin, codes, knots, states and digest.
- **Order between emitting classes** is measured with pulse and rhythm amplitudes 0, over masks of at least 4 px,
  and every class compared stays below linear luminance 1 (the shared fit turns more into white).
- **API baseline with the source.** Each lift and its baseline line are one commit (N declarations at T-001, then N + 1,
  or N + 3 on branch A); the Color Vaults adoption is a commit of its own after R03-G16-06 has released both files;
  PhotonOrchard holds 302 public declarations, 0 undocumented (`check_public_api.py --packages
  Packages/ExperiencesRound03/PhotonOrchard`, 2026-12-26), and the plan's contract predicts the count after implement.
- **No slow literals.** Knot and class tables in tests are built with loops, not nested closure literals (CI
  type-check lesson); `type-check-scan` runs before the push.
- **Short tests.** No soak, endurance or long replay; one beat period at 128 × 128 for flashes; durations printed,
  never asserted on CI.

## Replay, invalid actions, UI and limits

- **Replay**: a replay (R03-G17-02 `PhotonOrchardReplay`, PhotonOrchardReplay.swift:34) gives the setting per step;
  each frame is compiled by the R03-G17-04 cache and drawn with the same look and the beat of its frame index, so a
  replay looks the same on every run; nothing depends on wall-clock time. Evidence: the five still witnesses replayed
  to their target stills' digests; the other 95 levels bounded by arithmetic (the look is a pure function of records,
  level, look and beat).
- **Invalid action**: refused by the rule kernel (`PhotonOrchardPlay`, R03-G17-01); the frame shows the unchanged
  state and no uniform changes. An invalid look is refused with `r3-g17.look` before any GL call.
- **UI**: no controls in this feature; the quality tier comes from the governor (or a fixed tier in tests); Reduce
  Motion and Reduce Flashing are read from the presenter (R03-G17-06/07) and taken here as inputs.
- **Limits**: glow intensity ≤ 1.5; beat period 60 … 720 frames; pulse plus rhythm amplitude ≤ 0.8; tailLevel ≤ 0.5;
  at most 4 emitters, 8 prisms, 6 fruits, 6 crowns, 4 beams with 8 knots each and 12 codes per part; glow targets
  within the shared effect quota; four tiers.
- **Accessibility**: Reduce Flashing halves the glow and adds the flash limit; Reduce Motion holds the beat; ripe,
  bruised and dark fruits differ in brightness and in crown shape (full, broken, none; R03-G17-04), not only in
  colour; badges carry hues by glyph shape and marks; pinned and turnable prisms by pointer shape; entered prisms by
  brightness and by the beam that enters and leaves them, never by hue; lost beams by their fading tail. The warning red
  (linear (0.956, 0.320, 0.290)) lies close to wheel hues 0 and 11, so it is never the only signal: a bruised fruit also
  has a broken crown and no glow, and the warn class never appears on a badge. The colour-free clue of a prism's shift,
  touch, focus and spoken descriptions belong to R03-G17-06 and R03-G17-07; all system accessibility audits wait for
  device testing.
- **Originality and licensing**: shaders and look are written in code over the shared library; no asset, texture,
  font or third-party shader; no generated or purchased art.
- **Paid content, privacy, no ads**: no network, purchase, tracking or advertising code.

## GL-still acceptance (code-only procedural art)

- Stills: po-001, po-021, po-041, po-061 and po-081 at their target settings, tier 0, beat 0, drawn off screen at
  256 × 256 through the shared lit drawing with `PhotonOrchardSceneCompiler.camera` (the shared sphere framing of
  R03-G17-04), the level's palette backdrop and the tier-0 glow. Evidence: `PROBE lit-still <id> <runtime>
  sha256=<hex>`; with `TEST_RUNNER_VC_WRITE_STILLS` exported as the runtime folder the test writes the PNGs, committed
  under `docs/apps/photon-orchard/stills-lit/ios27/` with `SHA256SUMS` (5 PNGs; `ios26/` follows at X-R03-G17). The flat
  stills of R03-G17-04 under `stills/` stay unchanged.
- Coverage and order use the shared `ProjectedCoverage` of the same meshes and camera; the glow band uses
  `CoverageLayers.glowBand`. These are real GL frames from the iOS 27.2 simulator, not mock-ups; simulator
  frames are never device evidence.

## Counterexamples (real cases the look must catch)

1. **A glowing crystal for any arrival.** At po-047's start fruit 0 (target hue 1, a circle with 2 marks) receives
   hue 3 from beam 1 and is bruised (`unripe:1:0:0`); a look that lights every reached fruit, or lights it in the
   arriving hue, would tell the player that fruit works. The crystal is warn red capped at 0.25, its crown broken and
   red, neither glowing (FR-R03G1705-004).
2. **A tube coloured by the record's final hue.** At po-025's start beam 0 leaves its emitter in hue 3, enters prism 0
   (shift 4, pointing back) and returns to its emitter in hue 7; the drawn chain is one leg with no bend. A tube in the
   record's final hue 7 would paint the light leaving the lantern in a hue it does not have, and a tube at full core
   would read as light arriving at the prism. The tube keeps hue 3 and fades along its only leg (lost). 18 start
   readings over the curriculum have this shape (model).
3. **A sweep over the whole tube.** At po-021's target beam 0 runs 11 → 9 → 4 → 5 through prisms with shifts 10, 7 and
   1 into fruit 0 (target 5). A tube drawn in the fruit's hue alone hides three hue transforms, and a linear sweep from
   11 to 5 over the whole tube would change hue along straight legs where no prism acts and pass hues the light never
   has. The colour is constant on legs and sweeps by +δ across each elbow (clarification 3), driven by the frame beat,
   not wall-clock time, so the stills and a replay are equal run to run.

## Impossible states

A tier outside 0 … 3; a glow intensity above 1.5; a beat period outside 60 … 720; a glowing crystal whose record is
not ripe; a glowing crown while the judgement is not "solved"; a crown on a dark fruit; a warn class on a ripe fruit or
a badge; a leg whose integer step differs from the field's hue after the same prisms; a fruit-ending beam whose end hue
differs from its record's final hue; a lost beam at full core at its end; a glowing pinned pointer; a prism body that
writes depth, is drawn before an opaque part or before a farther body, or brightens a pixel above both itself and its
background; a code outside 0 … 11 or past its part's runs; a lit frame that changes the play fingerprint; a look digest
that differs between platforms; a GPU object kept after release.

## Rejection as a duplicate

This feature is rejected if it duplicates R03-F05 surface functions, the R02-F07 emissive pass or flash limit, the
R03-G02-05 lighting or governor, the R03-G03-05 hue wheel, glow setting or lit part drawing, the R03-G04-05 look
encoding or travelling wave, the R03-G05-05 radial gradient, flash counter or light encoding, the R03-G06-05 part code,
glass and thin film, the R03-G06-06 lit drawing lifecycle, effect slot or still probes, the R03-G10-05 program table or
flat-film glass, the R03-G16-05 lamp term or vector-array setters, or the R03-G17-04 scene compiler, cache or flat
drawing; if it puts a piece a second game would copy into the Photon Orchard targets instead of VisualCore (the levelled
hue, clarify Q1; a blend, cull or depth sort of its own, plan O9); if it reuses Color Vaults' look types (`VaultLook`,
`VaultShading`, `VaultPartCodes`) or copies their code; or if its look restates another game's look under a new name. It
is also rejected if Photon Orchard already has a lit look (it does not: `PhotonOrchard/Scene` holds
`PhotonOrchardScene.swift` and `PhotonOrchardSceneCompiler.swift`, `PhotonOrchard/Experience` holds
`PhotonOrchardGeometryDrawing.swift` only, checked 2026-12-26). Identity: Color Vaults shows nested hexagonal rooms with
pools and gate wheels seen from above, its tubes sweeping over their whole length; Photon Orchard shows a 3D lattice of
lanterns, prisms, crystals and leaves whose beams change hue only inside prisms and whose fruits flare, bruise or stay
dark. A new shared piece goes to VisualCore with a CPU twin where it has GLSL, `///` docs, tests, an API baseline update
and the reference regression.

## Exit gates

- Specify, clarify, plan, checklist, tasks, analyze, implement and converge run with their skills; converge repeats
  until nothing is appended.
- Run-checks (exact argvs in the plan, each through `python3 scripts/migration_ledger.py run-check --gate R03-G17-05
  --name <name> -- <argv>`, relative paths, no shell): `probe` (run lengths and tuned constants), `host-look`
  and `host-look-a2` (two agreeing host runs before the digest is pinned), `host-look-pin` (with the pin),
  `host-look-all` (look and scene suites together; the five R03-G17-04 scene pins unchanged), `sim-27`
  (parity, stills, safety, fallback and leak tests on iOS 27.2, built once), `stills-27` and `stills-copied-27` (the
  copy byte-equal and `SHA256SUMS: ok`), `ci-mirror-a` (within
  459 s, a warning above 432 s), `documented-decls`, `type-check-scan`, `docs`, `baseline`, `script-tests-a`,
  `script-tests-b`, `script-tests-c`, `catalog` last; for the lift (if accepted) `host-shader-source`,
  `host-rendering-parity` (iOS parity of the GLSL twin), `api`, `documented-api`, `cv-unchanged` (Color Vaults' look
  tests with its pinned digest `5c9ae0cc…`), `far-to-near`, `translucent-27`, `callers-no-translucent` and
  `readme-translucent` when this gate lifts the translucent classes, `translucent-present` when it adopts them,
  `po-no-own-pass` always, `cv-sim-27` and `cv-stills-27` (its five iOS 27 lit stills redrawn equal to the stored PNGs),
  `reference-1` and `reference-2`. The iOS 26.5 runs, the five iOS 26.5 stills, the cross-runtime 2/255 comparison and
  Color Vaults' five iOS 26 stills are exit items of X-R03-G17 (plan O4).
- Evidence types: exact command exit (every check through `migration_ledger.py run-check`), source hash (the commit
  each check ran on, the pinned look digest), independent replay proof (the g1705 model's prediction digest and its
  values re-measured by the probe), simulator xcresult and the GL stills (PNG with SHA-256, iOS 27.2). Signed
  device samples belong to the device campaign after ImplementationLock-100; no figure here is a device measurement.
- The gate is sealed and recorded; README.md and `docs/automatedtesting.md` updated with the record.

## Files

- `Packages/ExperiencesRound03/PhotonOrchard/Scene/PhotonOrchardLook.swift`: look, palettes, variety, table, digest,
  refusals.
- `Packages/ExperiencesRound03/PhotonOrchard/Scene/OrchardShading.swift`: the CPU twin of the classes and the
  backdrop.
- `Packages/ExperiencesRound03/PhotonOrchard/Scene/OrchardPartCodes.swift`: codes, beam knots and state uniforms.
- `Packages/ExperiencesRound03/PhotonOrchard/SceneTests/PhotonOrchardLookTests.swift` and
  `PhotonOrchardLookProbeTests.swift`: host tests and the non-failing probe.
- `Packages/ExperiencesRound03/PhotonOrchard/Experience/PhotonOrchardShaders.swift`: the GLSL sources.
- `Packages/ExperiencesRound03/PhotonOrchard/Experience/PhotonOrchardLitDrawing.swift`: lit drawing, backdrop, glow
  and fallback.
- `Packages/ExperiencesRound03/PhotonOrchard/ExperienceTests/PhotonOrchardLookParityTests.swift` and
  `PhotonOrchardLitStillTests.swift`: parity, stills, safety, fallback and leaks.
- `docs/apps/photon-orchard/stills-lit/ios27/`: five lit PNGs and `SHA256SUMS`.
- The lift (clarify Q1): `Packages/VisualCore/Sources/VisualCoreShaderSource/LitShading+Levelled.swift`,
  `Packages/VisualCore/Tests/VisualCoreShaderSourceTests/LitLevelledTests.swift`,
  `Packages/VisualCoreRendering/Sources/VisualCoreRendering/GLSL/vc/level.glsl`,
  `Packages/VisualCoreRendering/Tests/VisualCoreRenderingTests/LevelledParityTests.swift`; edits to
  `docs/api/visualcore-public-api.txt`, `Packages/VisualCore/README.md`, `Packages/VisualCoreRendering/README.md`,
  `Packages/VisualCoreRendering/Tests/VisualCoreRenderingTests/ShaderBundleTests.swift` (its include list names every
  `vc/*.glsl` file) and, for the adoption, Color Vaults' `VaultShading.swift` (CPU twin; its GLSL only if its stored
  lit stills stay byte-equal).
- The translucent lift, only if R03-G18-05 has not landed it (plan O9, branch A): an edit of
  `Packages/VisualCoreRendering/Sources/VisualCoreRendering/LitPartDrawing.swift`, new
  `Packages/VisualCoreRendering/Tests/VisualCoreRenderingTests/LitPartTranslucentTests.swift`,
  `Packages/VisualCore/Sources/VisualCoreScenes/SphereFraming+DrawOrder.swift` and
  `Packages/VisualCore/Tests/VisualCoreScenesTests/FarToNearTests.swift`.
- Edits: `Packages/ExperiencesRound03/Package.swift` (PhotonOrchardScene gains VisualCoreShaderSource,
  VisualCoreEffectsGraph, VisualCoreParameters and VisualCoreDiagnostics; its tests VisualCoreTestSupport; the
  Experience target VisualCoreEffects, iOS only, as Color Vaults' at Package.swift:308–361); README.md and
  `docs/automatedtesting.md`.

## Assumptions

- The flat colour roles of R03-G17-04 stay for the fallback; the lit drawing replaces them with the classes above.
- The shared emissive pass and flash limit are sufficient; the backdrop is drawn in the scene pass before the parts,
  not as post-processing.
- The tube's uv.y (the arc-length fraction of `Mesh.tube`) is linear between rings, so the knot fractions read from
  the mesh place each elbow's sweep exactly between its first and last ring.
- Frame budget of the governor: 1/60 second (the shared governor counts in seconds); device thresholds are set in the
  device campaign.
- The beat's frame index, Reduce Motion and Reduce Flashing come from the presenter (R03-G17-06/07).
- Marks (0.06 world units, at least 1.5 px in a 256-px still) and pointers are proven by the twin and parity grid,
  not by still masks.
- Stills are simulator evidence only; device appearance and performance wait for the device campaign.
