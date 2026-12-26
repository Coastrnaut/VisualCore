# Feature Specification: R03-G16-05 — Color Vaults: GLSL lighting and post-processing visual signature

**Feature Branch**: `r03-g16-05-glsl-lighting-and-post-processing-v` (spec directory only; work on `main`)

**Created**: 2026-12-26

**Status**: Draft

**Ledger gate**: R03-G16-05 (migration ledger, game feature of experience R03-G16) · FR-R03G1605-###,
SC-R03G1605-###, T-R03G1605-###

**Input**: the archived R03-G16-05 `/speckit-specify` prompt (round3.md line 17455) with the canonical overrides of
the invocation. Product intent: "Route light through nested chambers with subtractive filter gates." Feature
contract: "Implement original GLSL ES shader pipeline, real renderer hero scenes, safe bloom, adaptive visual
quality." Hero art: colourful refracted-looking pools inside faceted rooms; GLSL hue transforms, procedural glass
polygons, spline light tubes and glow. Math foundation: discrete hue index h in Z_12, edge transfer
h_next = (h + δ) mod 12, secondary glyph code. In this game (R03-G16-01, committed) chamber k shows its parent's hue
plus its gate's shift δ_k (`ColorVaultsField.hues`, ColorVaultsField.swift:215); it is lit when its parent is lit and
its hue lies off its gate's filter arc (`ColorVaultsField.lit`, :228, by `HueStep.isOnArc`, HueStep+Arc.swift:14);
the judgement (`ColorVaultsField.judge`, :262) is solved when every hue target is lit with its hue, every dark
target is dark and no wall joins two lit chambers of one hue. The secondary glyph is `HueStep.glyph`
(HueRing.swift:123).

**Source provenance**: the archived specify prompt of R03-G16-05 (`python3 scripts/planning_index.py prompt --feature
R03-G16-05 --stage specify`); the R03-G16 design in `docs/archive/planning/rounds/round3.md` §16 (renderer recipe "GLSL
color wheel, translucent solids and emissive edge tubes"); `docs/catalog/experience-catalog.json` (R03-G16, family
"Chromatic logic", premium); the committed Color Vaults targets of R03-G16-01 … 04 (all recorded pass); the recorded
lit looks of Polar Waveglass (R03-G09-05, the latest recorded -05, commits `87ee1494d` … `6c10538f5`), Phase Prism
(R03-G08-05), Gradient Locksmith (R03-G06-05) and Color Alchemy Spires (R03-G05-05, the shared lit pieces lifted
there) as the pattern; the shared code of VisualCore and VisualCoreRendering read at HEAD `6c1c8d0e5`. Every number
below that is not a citation comes from the independent model of §Model predictions.

Canonical overrides:

- **Packaging (ADR-0009, Auto-Creator.md §21).** This feature adds sources to the existing `ColorVaultsScene` and
  `ColorVaultsExperience` targets of `Packages/ExperiencesRound03` (Package.swift:231 … :267 at `ee11ff416`, the six
  Color Vaults targets; experience R03-G16 only).
  It adds no app target, bundle identifier, XcodeGen scheme or per-game store listing, and no presenter,
  registration or `project.yml` link: Color Vaults becomes a registered candidate at R03-G16-10 and is integrated at
  X-R03-G16. The experience is premium; entitlement comes from the shared purchase controller, and nothing here
  touches it. No advertising of any kind, no network, no tracking.
- **No new renderer.** Everything is drawn through the existing OpenGL ES → ANGLE → Metal path with the shared
  adapters: the keyed lit part drawing and its lifecycle in VisualCoreRendering, the shared GLSL library under
  `GLSL/vc/`, and the shared emissive pass with its flash limit inside the shared `EffectScene`. Nothing in
  `Vendor/angle` or `External/projectm-ios` is touched.
- **Maximal reuse (CLAUDE.md rule 13, owner ruling 2026-12-03).** Every lit piece the earlier looks lifted is used as
  it is (§Reuse). One piece that this game would otherwise write as the seventh round-three look to do so,
  the lamp term, is proposed as a shared lift (clarifications 4 and 6); nothing game-specific moves.
- **Shaders only portray truth.** Gameplay truth is the CPU-deterministic core (R03-G16-01 … 03), serialised apart
  from render snapshots (R03-G16-04). The look reads the snapshot's records and the curriculum entry's palette and
  variety; it never computes a hue, a light or a judgement of its own and never writes back.
- **Device-only items:** frame time, thermal behaviour, memory and the look on D1–D3, after ImplementationLock-100.
  **Owner-only items:** none.
- **Prior completions (traceability, the last two):**
  - R03-G16-03 (pass 2026-12-25, commit `524cdbbf7`): the stored 100-level curriculum `ColorVaultsCurriculum.json`
    (cv-001 … cv-100, five bands of 20, digest `933083ea…`, resource SHA-256 `e7353290…`); each entry carries its
    level, its one solving `target` setting, the witness turns, a `palette` (prism 25, orchid 21, ember 20, glacier
    19, amber 15) and three `variety` values (`VaultCurriculumEntry.palette` :425, `.variety` :427;
    `ColorVaultsCompiler.varietySpec` ColorVaultsCompiler.swift:1083–1091: glassSheen 0.85 … 1.15 "faceted glass
    highlight", poolGlow 0.8 … 1.2 "refracted pool emission", tubePulse 0.9 … 1.1 "light-tube animation pace"). No
    entry is `certifiedImpossible`.
  - R03-G16-04 (pass 2026-12-26, commit `054ed5ba8`): `ColorVaultsSceneCompiler` (ColorVaultsSceneCompiler.swift:51;
    `layout` :123, `compile` :169, `camera` :188) and `VaultSceneCache` (:559) build a `VaultSceneSnapshot`
    (ColorVaultsScene.swift:253) whose parts are, in order, vault 0 (one hexagonal floor prism per chamber in chamber
    order), gate 1 … n − 1 (12 annular hue tiles, then the pointer: a sphere when the gate turns, a bevelled cube when
    pinned; :260–276), lights 0 when an inner chamber is lit (one capped spline tube per lit inner chamber in
    chamber order, :311–321), targets 0 (per targeted inner chamber the beacon prism, then its glyph marks; :348–368)
    and clashes 0 when a wall clashes (:375–390). Its records (`VaultChamberRecord` :56, `VaultGateRecord` :89 with
    `blocked` :101, `VaultTargetRecord` :124, `lights`, `clashes`, `judgement` :275) are read from the field. The iOS
    `ColorVaultsGeometryDrawing` (ColorVaultsGeometryDrawing.swift:43) draws five flat colour roles (:95) through the
    shared `PartMeshDrawing` (:65); ten GL stills (cv-001, cv-021, cv-041, cv-061, cv-081 per runtime) are stored
    under `docs/apps/color-vaults/stills/<runtime>/` with digests equal on the host, iOS 27.2 and iOS 26.5.
  - Parallel shape, not a dependency: R03-G17-04 (in progress) lifted `MeshOutline.hueGlyph`, which the targets part
    already uses (commit `c5bd6e3c7`).

## Reuse (shared pieces, never forked)

Read at HEAD `6c1c8d0e5`; all are used as they are:

| Piece | Where | Use here |
|---|---|---|
| `LitLight`, `LitShading.base`, `specular`, `capLuminance`, `fitted`, `encode`; `vc/lighting.glsl`, `vc/fit.glsl` | VisualCoreShaderSource/LitShading.swift:32, :97, :113, :156, :170, :187 | key, ambient, specular, caps, fit, sRGB |
| `GlassShading.tint`, `colour`; `vc/glass.glsl`, `vc/glassfilm.glsl` | GlassShading.swift:55, :65 | floor and tile glass, thin film at edge power 0 |
| `SurfaceShading.rimEmission`, `thinFilm` | SurfaceShading.swift:47, :70 | glass rim and film inside `GlassShading` |
| `HueWheel.z12`, `linear(step:)`, `linear(wrapping:)`, `uniforms`; `vc/hue.glsl` `vc_hueWheel` | VisualCoreParameters/HueWheel.swift:24, :86, :107, :97 | every hue colour, integer and fractional (the GLSL hue transform) |
| `TravellingWave.gain`; `vc/wave.glsl` | TravellingWave.swift:30 | the tube pulse and breathing |
| `RadialGradient`, `color(at:)`; `vc/radial.glsl`; `RadialBackdropFrame` | RadialGradient.swift:39, :76; RadialBackdropFrame.swift:12 | the palette backdrop and the pool weight |
| `VertexCode.coded`, `uncoded`, `cappedTube`; `vc/code.glsl` | VisualCoreScenes/VertexCode.swift:71, :47, :137 | per-vertex chamber, tile, tube and target codes |
| `GlowSetting`, `graph(reduceFlashing:)`; `EffectScene.glowWrapped` | GlowSetting.swift:28, :119; EffectSceneGlow.swift:20 | the safe bloom and the flash limit |
| `LookEncoding`, `LookConstant`, `encodingFields` of light, gradient and glow; `FieldRangeCheck` | LookEncoding.swift:14; LookConstant.swift:10; GlowSettingEncoding.swift:18; FieldRangeCheck.swift:9 | look digest and refusals |
| `FrameTimeGovernor` | VisualCoreDiagnostics/FrameTimeGovernor.swift:30 | adaptive quality tier |
| `LitPartDrawing`, `LitProgramSource`, `LitProgramUniforms`, `LitDrawingLifecycle`, `LitPartRenderScene`, `GlowLitScene`, `CodedPartCache`, `LitProgramTable` | VisualCoreRendering: LitPartDrawing.swift:96, :34; LitProgramUniforms.swift:22; LitDrawingLifecycle.swift:28; LitPartRenderScene.swift:81; GlowLitScene.swift:16; CodedPartCache.swift:20; LitProgramTable.swift:35, :55 | the lit drawing, its lifecycle, fallback and coded-copy cache |
| `StillProbe`, `ParityRun`, `ProjectedCoverage` (`ratios`, `meanColour`, `glowBand`), `FlashCounter` | StillProbe.swift:23; ParityRun.swift:57; ProjectedCoverage.swift:21, :136; MeshSelection.swift:42; CoverageLayers.swift:104; FlashCounter.swift:8, :64 | stills, parity, masks, flashes |

`LitProgramTable` and `vc/glassfilm.glsl` were committed by R03-G10-05 (commit `6114df2c3`), whose gate is not
recorded yet; they are used as committed, and a change to them before this gate's implement is re-read at plan.

## Clarifications

### Session 2026-12-26 (specify; decisions recorded autonomously)

Resolved autonomously (owner rule: no routine questions), recommended option first; rejected alternatives recorded.
Camera, gesture, persistence and level-catalog questions belong to R03-G16-06 … 08 and R03-G16-03 and are not
applicable here.

- Q1: How does a fragment know which chamber, tile, tube or target it belongs to? → A: by a coded copy of each part
  through the shared `VertexCode` (scale 16, uv.x), with runs from the R03-G16-04 merge order and the shared
  builders' exact vertex counts: vault code c for chamber c (36 vertices each on every row); gate code i for tile i
  (6 · (2a + 2) vertices, a the row's arc steps) and code 12 for the pointer (4s² + 1 for a sphere, 6(2b + 2)² − 4
  for a cube); lights code j for the j-th lit inner chamber ((Q + 3)(sides + 1) vertices), each tube's two cap fans
  re-marked by `VertexCode.cappedTube` so uv.y is the arc fraction s; targets code t for the t-th targeted inner
  chamber (6 · outline points + marks · (4s² + 1)); clashes uncoded. Totals that do not match the part's vertex count
  are the edge case "part codes cannot be built". Rejected: one part per chamber, tile or tube (up to 11 + 11 · 13
  more draw calls) and codes from positions (child floors overlap their parent's).
- Q2: How do the states reach the shader? → A: as per-draw uniforms read from the snapshot's records only: vault
  `u_rooms[12]` (x, z, radius of `ColorVaultsSceneCompiler.layout`, and the record's hue) and `u_roomLit[12]`; gate
  `u_tiles[12]` (1 when tile i lies on the gate's filter arc, computed on the CPU from the record's filterStart and
  filterWidth by `HueStep.isOnArc`) and `u_pointer` (1 passing: parent lit and not blocked; 0 closed; and the
  chamber's hue); lights `u_tubes[11]` (the parent's hue and the gate's shift δ); targets `u_targets[11]` (stored
  target 0 … 12 and holds); `u_solved` (judgement text "solved"). A state change is a uniform only: a turn rebuilds
  no mesh the R03-G16-04 cache would keep. Rejected: deciding the arc or the light in GLSL (shaders only portray
  truth).
- Q3: Which parts glow, and in which colours? → A: the light tubes, every target that holds, and, only when the vault
  is solved, the pools. A lit chamber's floor is glass tinted towards its hue with a thin film whose thickness
  follows the distance from the room centre, plus a pool of light in its hue centred on the room (weight
  `RadialGradient` from 1 to 0 over `poolRadius`); unsolved, the floor is capped at linear luminance 0.25 (below the
  glow's soft start 0.275); solved, the glass is capped at 0.12 and the pool is added times `solvedGain`, so its
  centre reaches the glow. Dark chambers' floors are smoked glass of their hue (capped 0.07). Open tiles are clear
  glass tinted to their hue; filter tiles (on the arc) dark stained glass of their hue (capped 0.07); the pointer of a
  passing gate is a soft lamp of the chamber's hue (capped 0.25), a closed one (parent dark or blocked) lit steel. A
  tube's colour runs along the wheel from the parent's hue at s = 0 to the parent's hue plus δ at s = 1 (the edge
  transfer drawn by `vc_hueWheel` at fractional steps; at s = 1 it is the child's hue, model: all 722 tubes of the
  200 curriculum scenes), with the travelling pulse moving from parent to child. A hue target that holds is a lamp
  of its target hue that reaches the glow; one that does not hold is a dim lamp of its hue (capped 0.25); a dark
  target that holds is a frosted-white lamp that reaches the glow; one that is lit (fails) and every clash bar are
  tinted warning red (capped 0.25). Rejected: glowing warnings (a clash would bloom like a goal), red for a blocked
  gate (the stored solutions block 50 gates at their targets on purpose) and colour-only states (states also differ
  in brightness and, for pointers on filter tiles, in height).
- Q4: What, if anything, moves to VisualCore? → A (settled by clarify Q6): the lamp term
  `colour · (albedo · base + core) + specular`, uncapped or capped, which six round-three games write inline (plan
  copy check, research D0: Bessel Fountain 7 sites, Color Alchemy Spires 2, Gradient Locksmith 6, Phase Prism 8,
  Polar Waveglass 7, Standing Wave Garden 3) and this game would write for seven classes in six formulas, becomes
  `LitShading.lamp(colour:albedo:base:specular:core:)` in VisualCoreShaderSource with its GLSL twin `vc_litLamp` in
  a new `GLSL/vc/lamp.glsl` (a new file, so no existing expanded source changes), CPU operation order
  identical to the game sites. Everything else here is Color Vaults' own (pools, tile states, tube sweep, palettes).
  Rejected: lifting the pool (no second game has nested rooms) and a Color Vaults copy of any shared piece.
- Q5: At which settings are the lit stills drawn? → A: the five curriculum levels of R03-G16-04's stills (cv-001,
  cv-021, cv-041, cv-061, cv-081) at their stored target settings (every one solved, model), tier 0, beat 0,
  256 × 256, stored per runtime under `docs/apps/color-vaults/stills-lit/<runtime>/` with `SHA256SUMS`, each
  runtime's PNGs within 2/255 per channel of the other's; the not-holding, clash, closed-pointer, dark-floor and
  failing-dark-target classes are checked on start settings that show them: cv-001 start (a dim beacon and a clash)
  and cv-081 start (a failing dark target, a dark floor and a closed pointer), drawn but not stored (model §States).
  Rejected: start settings for the stored stills (the solved pools would not show) and byte equality across
  runtimes (the blur's rounding is not guaranteed equal). The stills come from the GL renderer on the two simulator
  runtimes; the host (macOS) has no GL drawing (the Experience target is iOS-only, Package.swift:238–244) and proves
  the twin, codes, states and digest.

### Session 2026-12-26 (clarify)

Resolved autonomously from the committed code (owner delegation), recommended option first; the g1605
model's values are unchanged (prediction digest 4e91f8f7… stands).

- Q6: Is the lamp term lifted to VisualCore, and who adopts it? → A: lifted as
  `LitShading.lamp(colour:albedo:base:specular:core:)` with its GLSL twin `vc_litLamp` in a new `GLSL/vc/lamp.glsl` (API
  baseline +1 line); Color Vaults uses it for its seven lamp classes; Polar Waveglass adopts it wherever its pins hold:
  its pinned look digest, parity grids, the 19 expanded-shader pins of R03-G09-09 (manifest `shader_pins`,
  `PolarWaveglassGoldenFrameTests`) and its six stored still folders (four with `SHA256SUMS`) must stay unchanged. Any
  edit to its GLSL changes the expanded fragment text and so the shader pins, so it adopts the lamp in its CPU twin only
  (bit for bit) and its GLSL keeps its own lines, the reason recorded in research (plan research D10); the other five
  games keep their sealed sources. Rejected: a Color Vaults copy of the term (rule 13: six games already write it) and
  forced adoption by the sealed games (their recorded stills and shader pins would have to be re-sealed).
- Q7: Are the pools normalised by hue luminance? → A: yes: pool emission (h ÷ Y(h)) · poolLevel · poolGlow · w(q), so
  every hue's solved centre lies at 0.56 … 0.84 (+ glass ≤ 0.12) whatever the hue. Rejected: raw hue colours (their
  spread 1.72 exceeds the 1.6 that reaching 0.55 while staying below 1 allows) and a per-hue gain table (twelve tuned
  constants where one division suffices).
- Q8: Does a tube's colour sweep or stay constant? → A: it sweeps along the wheel from the parent's hue by +δ over s and
  ends exactly at the child's hue (model: all 722 tubes). Rejected: a constant child hue, which hides the size and
  direction of the turn (counterexample 3), and a linear RGB blend (it leaves the wheel and greys mid-tube).
- Q9: How does this gate depend on `LitProgramTable` and `vc/glassfilm.glsl`, committed by R03-G10-05 (6114df2c3) while
  that gate is still unrecorded and run by another session? → A: read-only: both are used as committed and covered by
  their own tests; this gate edits neither; the plan records their blob hashes at its baseline and the implement
  baseline re-reads them; a change by R03-G10-05 before this gate's install is adopted at the install and named in the
  tick. Rejected: waiting for R03-G10-05's record (it is another session's gate and both files are already committed and
  tested) and a Color Vaults copy (rule 13).
- Q10: How is CI group d's time kept below the 432 s warning line? → A: the new host tests stay within 30 s in total
  (last mirror 396.3 s); the gate's `ci-mirror-d` runs alone after the install; 432 … 459 s is recorded as a warning in
  research; past 459 s the heaviest game of group d moves to a new group e (its own matrix entry, its mirror and
  `ci-mirror-d-r2`), never to group b or c. Polar Waveglass's adoption reruns stay inside the same mirror. Rejected:
  dropping test coverage to fit and moving Color Vaults alone without a measurement.

## Product meaning

The look is what makes Color Vaults recognisable: a nest of faceted glass rooms floats in a deep night, and light is
the puzzle made visible. Each lit room holds a pool of coloured light in the room's hue, with thin-film rings that
make it read as refracted light inside glass; a room the light cannot reach stays smoked and dark. Around each inner
room a wheel of twelve glass tiles shows the hue ring: open tiles are clear glass in their hue, the gate's filter arc
is dark stained glass, and the pointer sits on the hue the room shows, glowing softly when light passes and dull
steel when it does not. Light tubes arch from each lit room into each lit child, and their colour turns along the
wheel by the gate's shift, so the player sees the hue transform as the light travels, with a slow pulse running from
parent to child. Targets that hold shine; targets that do not hold stay dim; a wrong dark target and every clashing
wall warn in red without glowing. When the vault is solved, every pool blazes. This feature lights the meshes of
R03-G16-04, adds the pools, the tile and pointer states, the tube hue sweep and pulse, the target states, the solved
blaze, the backdrop and the glow, and keeps the picture safe (no flashing) and affordable on every quality tier. The
picture only portrays the truth: nothing in the shading changes what the rules judge.

## User Scenarios & Testing *(mandatory)*

### User Story 1 - Faceted glass rooms with pools of coloured light in a deep night (Priority: P1)

The player sees every lit room as glass tinted to its hue with a pool of light in that hue and thin-film rings, dark
rooms as smoked glass, gate wheels as clear and stained hue glass, and behind them a palette backdrop brightest under
the vault's centre that fades to black at the corners.

**Why this priority**: this is the hero art and the game's identity.

**Independent Test**: draw the five curriculum stills at their target settings through the GL path at tier 0 and
measure each class's masked pixels (`ProjectedCoverage`); compare GPU shading with its CPU twin on a parity grid.

**Acceptance Scenarios**:

1. **Given** a compiled scene at tier 0, a target setting and pulse and rhythm amplitudes 0, **When** it is drawn lit,
   **Then** held targets and tubes are each brighter in mean luminance than lit floors, lit floors brighter than dark
   floors, and every part brighter than the backdrop, over masks of at least 4 pixels; a part facing away from the key
   light is still visible (ambient), never pure black.
2. **Given** a grid of normals, view directions, hues (integer and fractional steps), pool distances, codes, states
   and beats, **When** the GPU shading and its CPU twin are evaluated for each class and for the backdrop, **Then**
   they agree within 2/255 per 8-bit channel.
3. **Given** two points of one lit floor at pool distances q1 < q2 with the same normal and view, **When** they are
   shaded, **Then** the point at q1 is at least as bright (the pool weight is non-increasing in q).

### User Story 2 - The hue ring and the filters are visible on every gate (Priority: P1)

Each gate wheel shows its twelve hues in order; the tiles on the filter arc are dark stained glass, the others clear;
the pointer shows the room's hue and whether light passes.

**Why this priority**: "route light through nested chambers with subtractive filter gates" is the puzzle; the player
must read the arc and the passing light.

**Independent Test**: on the host, derive every tile's state and every pointer's state from the records for start
and target settings of every curriculum level and compare with `HueStep.isOnArc` and the records' `blocked`.

**Acceptance Scenarios**:

1. **Given** a gate record, **When** tile states are derived, **Then** tile i is a filter tile exactly when
   `HueStep(i).isOnArc(from: filterStart, width: filterWidth)`, and its colour is `HueWheel.z12` step i through the
   open or filter glass.
2. **Given** a gate, **When** its pointer state is derived, **Then** it passes exactly when the parent chamber record
   is lit and the gate record is not `blocked`, and is closed otherwise (blocked or dark parent).
3. **Given** a turn that changes a gate's shift, **When** the next frame is drawn, **Then** the new pointer and room
   states reach the shader as uniforms; the gate mesh is the cached one of R03-G16-04 for that hue.

### User Story 3 - Light tubes show the hue transform; targets show whether they hold (Priority: P1)

A tube from a lit room into a lit child turns its colour along the wheel by the gate's shift and carries a slow pulse
towards the child. Targets that hold glow; hue targets that do not hold are dim; a failing dark target and every
clashing wall are red without glowing; a solved vault's pools blaze.

**Why this priority**: the tubes and targets are the goal and its proof; the player must see which light arrives,
in which hue, and when the vault is solved.

**Independent Test**: on the host, derive tube hues at s = 0, ½, 1, target states and the solved flag for start and
target settings of every curriculum level; in the target-setting stills measure targets, tubes and pools; in the
cv-001 and cv-081 start stills measure the dim, red and closed classes.

**Acceptance Scenarios**:

1. **Given** a lit inner chamber k with parent p, **When** its tube colour is derived at s, **Then** it is
   `HueWheel.z12.linear(step: hue_p + δ_k · s)`, and at s = 1 the integer step (hue_p + δ_k) mod 12 equals chamber
   k's record hue exactly and the colour equals `HueWheel.z12.linear(wrapping:)` of that hue within 1e-9 per linear
   channel (a step of 12 or more is not reduced bit for bit by the angle).
2. **Given** a target record, **When** its state is derived, **Then** a hue target holds exactly when the record
   `holds`, a dark target (stored 12) likewise; the solved flag is exactly the judgement text "solved"; the
   derivation reads the snapshot's records only.
3. **Given** a held target, a tube at pulse gain 1 or a solved pool centre, **When** it is shaded face-on in the CPU
   twin, **Then** its linear luminance reaches the glow threshold; **given** a dim target, a failing dark target, a
   clash bar, a pointer or any floor while unsolved, **Then** it stays at or below 0.25, below the soft start.

### User Story 4 - A travelling pulse and a breathing glow, safely (Priority: P1)

The pulse runs along every tube; bright parts get a soft halo, yet the glow never washes out the vault and never
flashes. Reduce Motion stops the pulse; Reduce Flashing halves the glow.

**Why this priority**: the moving light and the glow are the signature; photosensitive safety is not optional.

**Independent Test**: draw the stills with and without the glow and compare the band just outside the emitting
silhouettes; animate one beat period and count flashes per region.

**Acceptance Scenarios**:

1. **Given** tier 0 and a solved setting, **When** the glow runs, **Then** the 4-px band outside the held targets'
   and the tubes' silhouettes gains at least 0.02 mean linear luminance over the same frame without glow, and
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

**Why this priority**: the same app runs on every supported device; the visual regression (R03-G16-09) and the rules
depend on it.

**Independent Test**: a look digest pinned on the host and both simulators; one still per tier; the play
fingerprint before and after drawing; five lit PNGs per runtime with their SHA-256.

**Acceptance Scenarios**:

1. **Given** the look table, **When** tiers 0 … 3 are drawn, **Then** tier 0 has full shading, film, pulse and glow;
   tier 3 has no glow, no pulse and no film (hues, pools, tile, pointer, tube and target states, the solved blaze
   and the backdrop stay).
2. **Given** the shared governor, **When** frames run over budget or recover, **Then** the drawn tier follows its
   level (shared rule, unchanged), and the look table's digest equals the pinned value on 3 platforms.
3. **Given** the five still levels at their target settings, beat 0, tier 0, **When** the still test runs with the
   write switch, **Then** five lit PNGs per runtime are stored with `SHA256SUMS` under
   `docs/apps/color-vaults/stills-lit/`, and `ColorVaultsPlay.fingerprint` (ColorVaultsPlay.swift:191) is unchanged
   by drawing.

### Edge Cases

- A level without lit inner chambers (9 curriculum starts, cv-008 first): no lights part; the frame glows only from
  held targets; nothing divides by an empty array.
- A vault with no clash (every stored target): no clashes part and no red bar.
- A dark chamber (117 at starts, 67 at targets over the curriculum): smoked floor, closed pointer, no tube into it.
- A gate with filter width 0 (clear glass): no filter tile; width up to 6 (`ColorVaultsLevel`), so at least 6 tiles
  are open.
- A shift δ = 0: the tube colour is constant along s.
- A blocked gate at a solution (50 at the stored targets): closed pointer in steel, never red.
- Pinned gates: the pointer is a cube (R03-G16-04); passing and closed apply alike.
- The outer vault floor under a child room is hidden by the child's floor (higher floor); pools are evaluated per
  fragment from that fragment's own chamber code, so nothing leaks between rooms.
- A normal of zero length must not produce NaN colour; the shared base terms guard it.
- A view-size change or context loss rebuilds programs, the GPU buffers of the coded copies and glow targets (the
  coded copies themselves are CPU data and are kept); nothing partial is drawn.
- The glow targets exceed the effect memory quota at a very large view: the shared effect renderer refuses the graph,
  passes the scene through without glow and records the error; at the largest supported view (2,048 × 2,732 px)
  every tier's graph fits the default quota (as in R03-G09-05).
- A shader compile failure on a runtime: the drawing falls back to the flat `ColorVaultsGeometryDrawing` of R03-G16-04
  and records the reason; nothing crashes.
- The part codes cannot be built for a part: that part is drawn lit with `VertexCode.uncoded` (code 0 everywhere)
  and its kind's count uniform set to 0, so every vertex is at or past its count and takes the part's non-emitting
  case (vault floorDark, lights a tube at core 0 capped at 0.25, targets beaconDim of hue 0; a gate part reads tile 0,
  open or filter glass, both non-emitting); code 0 never borrows chamber 0's, tube 0's or target 0's state, so no
  false glow appears; the reason is recorded; every other part still draws lit.
- A level outside the curriculum: palette prism and variety 1, 1, 1.
- A curriculum entry whose variety value lies outside its range (none in the stored curriculum; the variety sweep
  test): the drawing uses the neutral variety 1, 1, 1 and the throwing `VaultVariety` initialiser names the refusal
  (`r3-g16.look`, "variety.<name>"); the look itself is never drawn with an unchecked value.

## Requirements *(mandatory)*

### Functional Requirements

- **FR-R03G1605-001**: The parts MUST be lit with one directional key light, a hemisphere ambient term and a specular
  highlight, in linear light, in GLSL ES programs of the experience compiled through the shared shader path; the base
  terms MUST be the shared `LitShading`/`vc/lighting.glsl` and the glass the shared `GlassShading`/`vc/glass.glsl`
  and `vc/glassfilm.glsl` (no game copy).
- **FR-R03G1605-002**: Every hue colour MUST be the shared `HueWheel.z12` (CPU) and `vc_hueWheel` (GPU), integer steps
  for rooms, tiles, pointers and targets and fractional steps for the tube sweep; no game palette replaces a hue.
- **FR-R03G1605-003**: A lit chamber's floor MUST be glass tinted towards its hue with a thin film of thickness
  filmMin + (filmMax − filmMin) · clamp(q, 0, 1) (q the distance from the room centre over its circumradius) and a pool
  of its hue of luminance poolLevel · poolGlow · w(q), w the shared `RadialGradient` weight (1 at the centre, 0 at
  poolRadius); unsolved the whole floor MUST be capped at 0.25; solved the glass is capped at 0.12 and the pool scaled
  by solvedGain, uncapped. A dark chamber's floor MUST be smoked glass of its hue, capped at 0.07.
- **FR-R03G1605-004**: Gate tiles MUST be clear hue glass when off the filter arc and dark stained hue glass (capped
  0.07) when on it, with the arc taken from the record by `HueStep.isOnArc` on the CPU; the pointer MUST be a soft lamp
  of the chamber's hue capped at 0.25 when light passes (parent lit, gate not blocked) and lit steel (capped 0.07)
  when closed.
- **FR-R03G1605-005**: Each tube MUST be an uncapped lamp whose colour at arc fraction s is `HueWheel.z12` at step
  hue_parent + δ · s and whose core is tubeCore times the shared `TravellingWave` gain at position s, length
  pulseLength · tubePulse, from an integer beat (frame index modulo the beat period), never from wall-clock time;
  Reduce Motion holds the beat at 0.
- **FR-R03G1605-006**: A held hue target MUST be an uncapped lamp of its target hue at beaconCore and a held dark
  target a frosted-white lamp at starCore, both reaching the glow threshold face-on; a hue target that does not hold
  MUST be a dim lamp of its hue at dimLevel capped at 0.25; a failing dark target and every clash bar MUST be tinted
  warning red, capped at 0.25, never emitting.
- **FR-R03G1605-007**: Room, tile, pointer, tube, target and solved states MUST be derived from the snapshot's records
  and judgement text only and MUST reach the shader as uniforms (clarification 2); the vertices MUST carry the codes
  of clarification 1 through the shared `VertexCode` (scale 16), each tube's caps re-marked by
  `VertexCode.cappedTube`.
- **FR-R03G1605-008**: The frame MUST be drawn over the shared radial backdrop (`RadialGradient`,
  `RadialBackdropFrame`) centred on the projection of the outer vault's centre (the world origin), in the level's
  palette (prism, amber, glacier, orchid, ember) and below 5 % luminance everywhere.
- **FR-R03G1605-009**: The shading MUST have a CPU twin evaluated from the same look settings; GPU and twin MUST agree
  within 2/255 per 8-bit channel on a parity grid for every class and the backdrop on both simulator runtimes.
- **FR-R03G1605-010**: The frame MUST pass through the shared emissive pass configured from the tier's shared
  `GlowSetting` with its Reduce Flashing rule (intensity halved, shared flash-limit pass); no other post-processing is
  added. The entry's variety values scale the look within their ranges: glassSheen the film share (capped at 1),
  poolGlow the pool, tubePulse the pulse length; the scaled values MUST stay inside the look's limits.
- **FR-R03G1605-011**: A look table MUST define tiers 0 … 3 (film, pulse, rhythm and glow per tier; light, hues,
  pools, states and backdrops the same on every tier); tier 3 has no glow, pulse or film. The tier MUST come from the
  shared `FrameTimeGovernor` (unchanged), and the table MUST have a SHA-256 digest of its canonical encoding written
  with the shared `LookEncoding`, pinned in tests and equal on the host and both simulators.
- **FR-R03G1605-012**: Drawing MUST NOT change the play state (fingerprint unchanged) and MUST NOT feed back into the
  rules. Programs, coded copies and glow targets MUST belong to the GL context that made them, be rebuilt after a
  context loss or resize and released on a memory warning, with no leaked GPU objects, through the shared lit drawing
  and lifecycle; a shader build failure MUST fall back to the flat drawing of R03-G16-04 and record the reason.
- **FR-R03G1605-013**: Invalid look settings (non-finite values; a field outside its range; filmMin not below
  filmMax; pulse plus rhythm amplitude above 0.8; a beat period outside 60 … 720; a backdrop channel above 0.05; a
  glow soft start not above 0.25; a tier outside 0 … 3; a variety value outside its curriculum range; part codes that
  cannot be built) MUST be refused with reason code `r3-g16.look`, the first failure named.
- **FR-R03G1605-014**: Five lit stills per runtime MUST be drawn off screen through the GL path and stored as PNG
  evidence with `SHA256SUMS`; a stored still is the final render (backdrop, parts and the tier-0 shared emissive
  pass, as a player would see it), while SC-002's class order is measured on a second draw of the same frame before
  the glow pass; the photosensitive check MUST use the shared flash counter; the still and parity tests
  MUST use the shared `StillProbe`, `ParityRun` and `ProjectedCoverage`.
- **FR-R03G1605-015**: Any piece that a second game would copy MUST go to VisualCore with a CPU twin where it has
  GLSL, `///` docs, tests, an API baseline update and the reference regression (proposal: the lamp term,
  clarification 4); the copy check at plan confirms it against the round-three look files.

### Input schema (proposal)

`VaultLook` per tier: `tier` (0 … 3); the shared `LitLight`; `floorTint`, `tileTint` (0 … 1, glass share towards the
hue), `filterAlbedo` (0 … 1), `warnTint` (0 … 1), `poolLevel` (0 … 1, the unsolved pool centre's luminance before
the variety), `poolRadius` (0.1 … 1 of the room's circumradius), `poolFalloff` (0.25 … 4), `solvedGain` (1 … 4),
`tubeCore`, `beaconCore` (0 … 4), `starCore`, `pointerCore`, `dimLevel` (0 … 1), `filmMin`, `filmMax` (nm,
100 … 800, min < max), `filmIndex` (1.0 … 2.5), `filmShare` (0 … 1), `pulseLength` (0.05 … 1 of a tube),
`pulseAmplitude` (0 … 0.5), `rhythmAmplitude` (0 … 0.3), `beatPeriod` (60 … 720 frames), five backdrops (the shared
`RadialGradient`, each channel ≤ 0.05, the same outer colour, radius and falloff), the shared glow setting (nil or
threshold 0 … 16, knee 0 … 1, intensity 0 … 1.5, radius 1 … 16, quality 0 or 1). Drawing inputs, not look fields: the
palette name and the three variety values of the curriculum entry. Constants of the twin (one owner, read by the
GLSL): steel (0.78, 0.80, 0.85), frosted (0.90, 0.92, 0.95), red (1.0, 0.20, 0.15), albedo 0.30, tube albedo 0.15,
cap 0.25, metal cap 0.07, floor cap 0.25, tile cap 0.20, glass cap 0.12, glass rim power 2.5 and intensity 0.35, glow
threshold 0.55, film edge power 0.

Proposed values (tuned at implement and recorded in research): the shared light of the earlier looks (key (0.35,
−0.45, 0.82) normalised, intensity 0.9, sky (0.10, 0.11, 0.14), ground (0.03, 0.03, 0.04), specular 48 / 0.35);
floorTint 0.5, tileTint 0.7, filterAlbedo 0.30, warnTint 0.8, poolLevel 0.28, poolRadius 0.85, poolFalloff 1.5,
solvedGain 2.5, tubeCore 1.6, beaconCore 1.6, starCore 0.65, pointerCore 0.5, dimLevel 0.5, film 250 … 520 nm at
index 1.45, pulseLength 0.5, beat period 240 frames (4 s at 60 frames per second); backdrop inners prism (0.020,
0.016, 0.036), amber (0.034, 0.022, 0.008), glacier (0.008, 0.022, 0.034), orchid (0.030, 0.012, 0.030), ember
(0.034, 0.014, 0.008), outer (0.002, 0.002, 0.006), radius 1, falloff 1.5.

| Tier | Film share | Pulse amplitude | Rhythm | Glow (threshold, knee, intensity, radius, quality) |
|---|---|---|---|---|
| 0 | 0.50 | 0.25 | 0.10 | 0.55, 0.5, 1.0, 8, half |
| 1 | 0.50 | 0.25 | 0.10 | 0.55, 0.5, 0.9, 6, half |
| 2 | 0.35 | 0.15 | 0.08 | 0.55, 0.5, 0.8, 4, quarter |
| 3 | 0 (none) | 0 (none) | 0.08 | none |

With the variety applied: film share 0.425 … 0.575 at tier 0; pulse length 0.45 … 0.55; pool centre 0.224 … 0.336
before the 0.25 cap unsolved and 0.56 … 0.84 solved; the glow intensity is not scaled (no variety names it), so it
stays at most 1.0 ≤ 1.5.

**Classes (proposal).** With base = `LitShading.base`, spec = `LitShading.specular` as a grey, h the hue colour,
lamp(c, a, k) = c · (a · base + k) + spec (clarification 4) and warn = `GlassShading.tint(white: steel, colour: red,
share: warnTint)`:

- floorLit: unsolved capLuminance(G + P, 0.25); solved capLuminance(G, 0.12) + solvedGain · P; G =
  `GlassShading.colour`(tint(frosted, h, floorTint), film of q, edge power 0), P = (h ÷ Y(h)) · poolLevel · poolGlow
  · w(q);
- floorDark: capLuminance(h · albedo · base + spec, 0.07);
- tileOpen: capLuminance(`GlassShading.colour`(tint(frosted, h_i, tileTint), film at filmMax), 0.20);
- tileFilter: capLuminance(h_i · filterAlbedo · base + spec, 0.07);
- pointerPass: capLuminance(lamp(h, 0.30, pointerCore), 0.25); pointerClosed: capLuminance(steel · albedo · base +
  spec, 0.07);
- tube: lamp(h(s), 0.15, tubeCore · g(s)), uncapped;
- beaconHeld: lamp(h_t, 0.30, beaconCore), uncapped; beaconDim: capLuminance(lamp(h_t, 0.30, dimLevel), 0.25);
- starHeld: lamp(frosted, 0.30, starCore), uncapped; starLit and clash: capLuminance(lamp(warn, 0.30, dimLevel),
  0.25);
- backdrop: the palette's `RadialGradient.color(at: q)`;

every class is then `LitShading.fitted` and `LitShading.encode`. The pool is normalised by its hue's luminance Y(h)
so every hue blazes equally (clarify Q7: the raw hue cannot both reach the glow and keep its hue, §Model
predictions).

**Canonical encoding (proposal).** Line "cv-look 1"; the constants line (`LookEncoding.constantsLine` of steel,
frosted, red, albedo, tube albedo, cap, metal cap, floor cap, tile cap, glass cap, rim power, rim intensity, glow
threshold, film edge power); then per tier: tier, `LitLight.encodingFields`, floorTint, tileTint, filterAlbedo,
warnTint, poolLevel, poolRadius, poolFalloff, solvedGain, tubeCore, beaconCore, starCore, pointerCore, dimLevel,
filmMin, filmMax, filmIndex, filmShare, pulseLength, pulseAmplitude, rhythmAmplitude, beatPeriod, the five backdrops'
`encodingFields` in palette order, `GlowSetting.encodingFields`.

### Nonfunctional guardrails

- Determinism: the look, twin, codes, states, backdrop and governor use no time, randomness or noise; the beat is the
  only animation input; equal inputs give equal pixels on one runtime and within 2/255 across runtimes.
- Cost: the twin and state derivation are O(parts + records) per snapshot; coded copies O(part vertices) per changed
  part, kept by the shared `CodedPartCache`; a turn recodes only the parts whose mesh changed (the turned gate's
  subtree, the lights, the clashes), states are uniforms.
- Portability: GLSL ES 3.0 through the shared expansion, no extension beyond those R03-F02 proved on both runtimes;
  at most 44 uniform vectors per program (vault: 24 for the room arrays plus about 20 look and state vectors; model),
  inside the ES 3.0 minimum of 224 fragment uniform vectors. Counting rule: the sum over the program's active
  uniforms (`ShaderProgram.uniforms`) of array size times matrix columns (1 for a scalar or vector), without the
  vertex-only `u_mvp`; the simulator tests assert it per program on both runtimes and print
  `PROBE uniform-vectors <program> <count>`.
- Memory: beside the R03-G16-04 meshes, at a 1,290 × 2,796 px view a frame holds the effect scene target (about
  14 MB), an owned colour and depth target (about 29 MB), at tier 0 two half-size blur targets (about 14 MB) and the
  coded copies (at most 21,727 vertices × 32 bytes = 695,264 bytes at the rules maximum); all released on a memory
  warning.
- Test time: the new host suites spend at most 30 s of test time; CI group d (`.github/workflows/ci.yml:324–325`;
  last mirror 396.3 s, `R03-G16-04.ci-mirror-d`) is re-measured at implement: above 432 s (80 % of 540 s) the record
  notes a warning, past 459 s (85 %) the group's heaviest game moves to another group rather than a test being
  shortened. No soak or long replay run; flash and pulse checks are one beat period (240 frames) at 128 × 128.

### Key Entities

- **VaultLook / VaultLookTable**: the look of one tier (above); the four tiers and their digest.
- **VaultPalette / VaultVariety**: the five backdrop palettes by curriculum name; the entry's three checked variety
  values (neutral 1, 1, 1 outside the curriculum).
- **VaultPartCodes**: the coding rules of the vault, gate, lights and targets parts (runs by merge order and exact
  vertex counts).
- **VaultStateUniforms**: the room, tile, pointer, tube, target and solved values of one snapshot, from its records.
- **VaultShading (CPU twin)**: the colour of each class from the shared terms, and the backdrop colour.
- **ColorVaultsLitDrawing** (iOS): draws a snapshot lit, with codes, states, beat and backdrop, through the glow, and
  falls back to `ColorVaultsGeometryDrawing`.
- **Lift (proposal)**: `LitShading.lamp` and `vc_litLamp` (clarification 4).

## Success Criteria *(mandatory)*

### Measurable Outcomes

- **SC-R03G1605-001**: GPU shading equals its CPU twin within 2/255 per channel over a 64 × 64 parity grid for each of
  the 12 surface classes (the lit floor unsolved and solved) and the backdrop in each of the 5 palettes (17 grids)
  on 2 of 2 simulator runtimes.
- **SC-R03G1605-002**: In 5 of 5 tier-0 target stills, drawn with pulse and rhythm amplitudes 0 and measured before
  the glow pass over masks of at least 4 px, held targets and tubes are each above lit floors, lit floors above dark
  floors (cv-081, the only still with dark floors), and every measured part above the backdrop; classes whose masks
  are smaller are printed as skipped.
- **SC-R03G1605-003**: Over the 200 curriculum scenes (100 levels × start and target), 100 % of coded vertices
  decode to their chamber, tile, pointer, tube or target, and 100 % of tubes (722) end at their child's hue (integer
  step equal, colour within 1e-9 per linear channel, US3 AC1).
- **SC-R03G1605-004**: Room, tile, pointer, target and solved states equal the records and judgement in 100 % of the
  200 scenes; every target holds and the judgement is "solved" at every stored target; in the CPU twin over the
  parity grid every capped class stays at or below 0.25 and every glowing class reaches 0.55 at its stated condition
  (tube at gain 1, held target, solved pool centre), with the solved pool centre below linear luminance 1.
- **SC-R03G1605-005**: In 5 of 5 tier-0 target stills the glow raises the mean linear luminance of the 4-px band
  outside the held targets' and tubes' silhouettes by at least 0.02; backdrop pixels farther than 16 px from every
  part stay below 5 % luminance; at tier 3 (no glow graph) the band's mean changes by less than 0.005.
- **SC-R03G1605-006**: Over one beat period (240 frames at 128 × 128 px) no 8 × 8 region shows more than 3 flashes in
  any 60-frame window (WCAG 2.x general flash threshold) by the shared flash counter; with Reduce Flashing the glow
  intensity is half and the flash-limit pass runs; with Reduce Motion two frames at different frame indices are
  byte-equal.
- **SC-R03G1605-007**: The look-table digest is equal on 3 of 3 platforms (host, iOS 27.2, iOS 26.5); at least 10
  invalid looks are refused with `r3-g16.look`, each naming its field; a forced shader failure draws the flat
  fallback; 0 leaked GPU objects after release; 0 changes to the play fingerprint.
- **SC-R03G1605-008**: 5 lit stills per runtime are stored with `SHA256SUMS` and differ between the runtimes by at
  most 2/255 per channel; the cv-001 and cv-081 start stills show the dim, red and closed classes they hold; the lit
  frame's GPU cost is measured on devices only, never claimed from a simulator.
- **SC-R03G1605-009**: The lift (clarify Q6): its tests pass, the API baseline grows by exactly one
  declaration line, the seven-step reference regression passes in two chunks, and every adopting game's pinned look
  digest, parity grids, expanded-shader pins and stored still `SHA256SUMS` are unchanged; the CI group d mirror stays
  within 459 s.

## Model predictions

An independent Python model was written on 2026-12-26 (kept in `.autonomy/private/lead-scripts/g1605`; it imports
the R03-G16-04 rule and count model of `.autonomy/private/lead-scripts/g1604`). `hue.py` writes `HueWheel.z12` again
from PerceptualColor's rule text; `look.py` writes the shared lighting and the canonical encoding and reproduces
Polar Waveglass's pinned look digest `3a74d7d8…ec40b1d` exactly (self-check); `shading.py` checks the proposed
classes at bounding normals; `codes.py` derives runs, states and classes over the stored curriculum (resource
SHA-256 `e7353290…`, 100 entries self-checked). Values (proposal unless cited):

- `HueWheel.z12` linear colours and luminance Y: step 0 (0.828057, 0.226913, 0.176413) Y 0.351070; 1 (0.745138,
  0.274003, 0.067141) 0.359231; 2 (0.560303, 0.349574, 0.032024) 0.371448; 3 (0.332143, 0.432872, 0.067658)
  0.385089; 4 (0.128934, 0.496634, 0.182819) 0.395803; 5 (0.004120, 0.518413, 0.381812) 0.399212; 6 (0.000000,
  0.486533, 0.618013) 0.392589 (the only gamut-mapped step); 7 (0.065968, 0.427606, 0.844465) 0.380819; 8 (0.228096,
  0.351500, 0.922616) 0.366499; 9 (0.434246, 0.284228, 0.825919) 0.355232; 10 (0.638151, 0.237027, 0.606662)
  0.348993; 11 (0.785673, 0.215782, 0.364635) 0.347688.
- Light: normalised key (0.350456, −0.450586, 0.821068); base luminance 0.030722 (facing −z) … 1.002944 (facing the
  key). Warning colour (0.956, 0.320, 0.290), Y 0.453048. Backdrop inner Y 0.017126 (orchid) … 0.023540 (amber).
- Glow: soft start 0.55 · (1 − 0.5) = 0.275 above the largest cap 0.25; Reduce Flashing intensities 0.50, 0.45, 0.40.
- Glowing classes (no specular, darkest normal unless stated): tube at gain 1 at least 0.557730 over 48 fractional
  steps; tube trough at most 0.475348 and crest at most 0.922465 (brightest normal), so the pulse dips below the
  threshold between crests; held hue target 0.559509 … 0.759074; held dark target 0.605111 … 0.872859; solved pool
  centre 0.56 … 0.96 (with the glass cap). Pool weight w(0) 1, w(0.5) 0.548844, w(0.85) 0; mean over a hexagon
  0.374705, so a solved floor's mean pool emission is at most 0.314752, below the tubes at gain 1.
- Rejected raw-hue pool: the luminance spread of hue times variety is 1.722285, above the 1.6 that the glow threshold
  and the hue-keeping bound allow (clarify Q7).
- Codes: run lengths per row (hexagon, tile, sphere, cube, tube) 36, 60, 145, 380, 209 (row 0); 36, 48, 101, 212,
  135; 36, 36, 65, 212, 77; 36, 24, 37, 92, 45 (row 3). Over the 200 curriculum scenes: largest vault code 11, gate
  code 12, lights code 10, targets code 5 (rules maximum 11), all below the scale 16; rooms ≤ 12, tubes ≤ 11,
  targets ≤ 6; 1,275,278 coded vertices at row 0 in all, at most 15,647 in one scene.
- States over the 200 scenes (start / target): lit floors 436 / 486, dark floors 117 / 67, passing pointers 336 /
  386, closed pointers 117 / 67, tubes 336 / 386, held hue targets 70 / 264, dim hue targets 194 / 0, held dark
  targets 19 / 24, failing dark targets 5 / 0, clash bars 20 / 0. First starts showing a class: dim target and clash
  cv-001, dark floor and closed pointer cv-008, failing dark target cv-042.
- Stills (target settings, all solved): cv-001 ember (2 lit floors, 1 tube, 1 held target); cv-021 amber (5, 4, 2);
  cv-041 prism (5, 4, 2); cv-061 glacier (5, 4, 3); cv-081 glacier (5 lit and 4 dark floors, 4 tubes, 3 held hue
  targets and 1 held dark target, 4 closed pointers). Start checks: cv-001 (1 dim target, 1 clash), cv-081 (1
  failing dark target, 1 dark floor, 1 closed pointer, 3 dim targets).
- Uniform vectors per program: vault 44, gate 33, lights 31, targets 31, clashes 20, backdrop 4.
- Proposed look table digest (encoding above, values above):
  `5c9ae0cc9571f070fdfa753cf85f9e42a574f9b7dbb1b718246a6af0bd3d0b30` (changes with any tuning; the pinned
  value comes from two agreeing host runs).
- Prediction digest of the whole model output (`python3 run_all.py`, from the repository root):
  `4e91f8f7cf399193d4bf1942bf5141bbc21b752f0380c6bf760dcfc5388f7007`.

## Lessons applied up front

- **Probes print every promised field.** `PROBE cv-look-digest <hex>`; per still `PROBE lit-still <id> <runtime>
  sha256=<hex>` and `PROBE lit-order <id> <class> <mean> <pixels>` (or `skipped`); `PROBE glow-band <id> <gain>`;
  `PROBE pool-centre <hue> <luminance>` (one line per hue 0 … 11); `PROBE flash <max>`;
  `PROBE codes <scenes> <vertices> <mismatches>`; `PROBE tubes <count> <end-hue mismatches>`;
  `PROBE classes <setting> <class> <count>` for every class of §Model predictions; the probe suite never fails, the
  tests assert.
- **Reasons that cannot fire are listed, each with its owning test:** `VaultLookError.codes` on any curriculum scene
  (totals match by the model; the codes sweep test); `VertexCode` "scale", "code" and "total" (scale 16 > code 12;
  same test); `cappedTube` "tube" (every tube has Q + 1 ≥ 7 points and 4 … 10 sides; the lights coding test);
  `GlowSetting` "softStart" and "intensity" for the standard table (0.275 > 0.25; 1.0 ≤ 1.5; the table test);
  `RadialGradient` refusals for the five palettes (channels ≤ 0.05; the table test); `LitLight` refusal for the
  standard light (the table test); `VaultVariety` refusal for every stored entry (ranges of R03-G16-03; the variety
  sweep test); the effect quota at 2,048 × 2,732 px (the drawing's quota test); the fit to white for a solved pool
  (luminance ≤ 0.96; the twin bound test). Each is asserted, not assumed.
- **Run-check argvs are argument lists only:** no `bash -c`, `python3 -c` or pipes; environment switches
  (`TEST_RUNNER_VC_WRITE_STILLS`) live in the shell environment; every argv path is relative.
- **Stills from the GL renderer** on iOS 27.2 and 26.5 simulators (chosen by runtime, `sim-27.2`, `sim-26.5`), built
  once and run in parallel; the host proves the twin, codes, states and digest.
- **Order between emitting classes** is measured with pulse and rhythm amplitudes 0, over masks of at least 4 px,
  and every class compared stays below linear luminance 1 (the shared fit turns more into white).
- **API baseline with the source; package manifests with packaged edits.** The lift, its baseline line (today 6,513
  declarations, `docs/api/visualcore-public-api.txt` of 6,514 lines; the count is re-read at plan) and any adoption
  are committed together, with `docs/apps/polar-waveglass/package-manifest.json` refreshed if Polar Waveglass adopts.
- **Short tests.** No soak, endurance or long replay; one beat period at 128 × 128 for flashes; durations printed,
  never asserted on CI.

## Replay, invalid actions, UI and limits

- **Replay**: a replay (R03-G16-02 `ColorVaultsReplay`, ColorVaultsReplay.swift:35) gives the setting per step; each
  frame is compiled by the R03-G16-04 cache and drawn with the same look and the beat of its frame index, so a replay
  looks the same on every run; nothing depends on wall-clock time. Evidence: the five still witnesses replayed to
  their target stills' digests; the other 95 levels bounded by arithmetic (the look is a pure function of records,
  look and beat).
- **Invalid action**: refused by the rule kernel (`ColorVaultsPlay`, R03-G16-01); the frame shows the unchanged state
  and no uniform changes. An invalid look is refused with `r3-g16.look` before any GL call.
- **UI**: no controls in this feature; the quality tier comes from the governor (or a fixed tier in tests); Reduce
  Motion and Reduce Flashing are read from the presenter (R03-G16-06/07) and taken here as inputs.
- **Limits**: glow intensity ≤ 1.5; beat period 60 … 720 frames; pulse plus rhythm amplitude ≤ 0.8; solved gain ≤ 4;
  at most 12 chambers, 11 gates, 11 tubes, 11 targets and 13 codes per part; glow targets within the shared effect
  quota; four tiers; one code per vertex of the coded copies (at most the scene's vertex budget of R03-G16-04).
- **Accessibility**: Reduce Flashing halves the glow and adds the flash limit; Reduce Motion holds the beat; targets
  holding are shown by glow as well as hue, glyph shape and marks (R03-G16-04); filter tiles by height and darkness;
  passing pointers by brightness; pinned gates by a cube. The warning red (linear (0.956, 0.320, 0.290)) lies close
  to wheel hues 0 and 11, so it is never the only signal: it appears only on a dark target's star (no marks) or a
  clash bar (a thin capsule between two rooms), never on a hue glyph, and like a dim hue target it is capped at 0.25
  without glow; a hue-0 or hue-11 target is a circle or glyph with marks. Touch, focus and spoken descriptions
  belong to R03-G16-06
  and R03-G16-07; all system accessibility audits wait for device testing.
- **Originality and licensing**: shaders and look are written in code over the shared library; no asset, texture,
  font or third-party shader; no generated or purchased art.
- **Paid content, privacy, no ads**: no network, purchase, tracking or advertising code.

## Counterexamples (real cases the look must catch)

1. cv-081 at its stored target blocks gates 2, 5 and 8 on purpose (R03-G16-04 records `9,3,4,1,1`, `11,1,5,1,1`,
   `8,2,1,1,1`) so that chambers 2, 3, 5 and 8 stay dark and dark target 3 holds; a look that paints a blocked gate
   red would show a solved vault as wrong. Blocked pointers are closed steel; red is only for a failing dark target
   and a clash.
2. cv-001 at its start (judgement `unmatched:1::0-1`) has a target that does not hold and a clash between chambers 0
   and 1; a look that lights the target or blooms the clash would tell the player the vault works. The target is a
   dim lamp capped at 0.25 and the bar red capped at 0.25, both below the soft start.
3. cv-041 at its target carries tubes with shifts 10, 1, 9 and 11 (model); a tube drawn in the child's hue alone
   hides that the gate turned the light by 10 steps and not 2 back. The tube sweeps the wheel from the parent's hue
   by +δ (FR-R03G1605-005), and a pulse driven by wall-clock time would make the stills and a replay differ run to
   run, so the beat comes from the frame index and Reduce Motion stills are byte-equal.

## Impossible states

A tier outside 0 … 3; a glow intensity above 1.5; a beat period outside 60 … 720; a glowing target whose record does
not hold; a glowing pool while the judgement is not "solved"; a passing pointer whose parent is dark or whose gate
is blocked; a tile shown as filter off the record's arc; a tube into a dark chamber; a tube whose end hue differs
from its child's record hue; a red pointer; a glowing clash; the warn class on a hue target's glyph; a code
outside 0 … 12 or past its part's runs; a lit frame that changes the play fingerprint; a look digest that differs
between platforms; a GPU object kept after release.

## Rejection as a duplicate

This feature is rejected if it duplicates R03-F05 surface functions, the R02-F07 emissive pass or flash limit, the
R03-G02-05 lighting or governor, the R03-G03-05 hue wheel, glow setting or lit part drawing, the R03-G04-05 look
encoding or travelling wave, the R03-G05-05 radial gradient, flash counter or light encoding, the R03-G06-05 part code,
glass and thin film, the R03-G06-06 lit drawing lifecycle, effect slot or still probes, the R03-G10-05 program table
or flat-film glass, or the R03-G16-04 scene compiler, cache or flat drawing; or if it puts a piece a second game
would copy into the Color Vaults targets instead of VisualCore; or if its look restates another game's look under a
new name (the pools, tile states and tube sweep are this game's own). A new shared piece goes to VisualCore with a CPU
twin where it has GLSL, `///` docs, tests, an API baseline update and the reference regression.

## Exit gates

- Specify, clarify, plan, checklist, tasks, analyze, implement and converge run with their skills; converge repeats
  until nothing is appended.
- Run-checks (exact argvs in the plan): `probe` (the look probe: run lengths and tuned constants), `host-look` and
  `host-look-a2` (two agreeing host runs before the digest is pinned), `host-look-pin` (with the pin), `host-look-all`
  (look and scene suites together), `sim-27` and `sim-26` (parity, stills, safety, fallback and leak tests on iOS 27.2
  and 26.5, built once), `stills-compare` and `stills-compare-sums` (`SHA256SUMS` per runtime, cross-runtime 2/255),
  `ci-mirror-d` (within 459 s, a warning above 432 s), `documented-decls`, `type-check-scan`, `docs`, `baseline`,
  `script-tests-a`, `script-tests-b`, `script-tests-c`, `catalog` last; for the lift `host-shader-source`,
  `host-rendering-parity` (iOS lamp parity), `api`, `documented-api`, `pw-unchanged` (Polar Waveglass's look tests with
  its pinned digest), `pw-sim-27` and `pw-sim-26` (its parity, lit-still and golden-frame tests with the shader pins),
  `pw-stills-27` and `pw-stills-26` (redrawn lit stills equal to the stored ones), `manifest-pw`, `pw-shader-pins`,
  `reference-1` and `reference-2` (the full list of 50 is plan §Run-checks).
- Evidence types: exact command exit (every check through `migration_ledger.py run-check`), source hash (the commit
  each check ran on, the pinned look digest), independent replay proof (the model's prediction digest and its values
  re-measured by the probe), simulator xcresult and the GL stills (PNG with SHA-256, iOS 27.2 and 26.5). Signed
  device samples belong to the device campaign after ImplementationLock-100; no figure here is a device measurement.
- The gate is sealed and recorded; README.md and `docs/automatedtesting.md` updated with the record.

## Proposed files (not yet built)

- `Packages/ExperiencesRound03/ColorVaults/Scene/ColorVaultsLook.swift`: look, palettes, variety, table, digest,
  refusals.
- `Packages/ExperiencesRound03/ColorVaults/Scene/VaultShading.swift`: the CPU twin of the classes and the backdrop.
- `Packages/ExperiencesRound03/ColorVaults/Scene/VaultPartCodes.swift`: codes and state uniforms.
- `Packages/ExperiencesRound03/ColorVaults/SceneTests/ColorVaultsLookTests.swift` and
  `ColorVaultsLookProbeTests.swift`: host tests and the non-failing probe.
- `Packages/ExperiencesRound03/ColorVaults/Experience/ColorVaultsShaders.swift`: the GLSL sources.
- `Packages/ExperiencesRound03/ColorVaults/Experience/ColorVaultsLitDrawing.swift`: lit drawing, backdrop, glow and
  fallback.
- `Packages/ExperiencesRound03/ColorVaults/ExperienceTests/ColorVaultsLookParityTests.swift` and
  `ColorVaultsLitStillTests.swift`: parity, stills, safety, fallback and leaks.
- `docs/apps/color-vaults/stills-lit/ios27/` and `.../ios26/`: five lit PNGs and `SHA256SUMS` each.
- The lift (clarify Q6): `Packages/VisualCore/Sources/VisualCoreShaderSource/LitShading+Lamp.swift`,
  `Packages/VisualCore/Tests/VisualCoreShaderSourceTests/LitLampTests.swift`,
  `Packages/VisualCoreRendering/Sources/VisualCoreRendering/GLSL/vc/lamp.glsl`,
  `Packages/VisualCoreRendering/Tests/VisualCoreRenderingTests/LampParityTests.swift`; edits to
  `docs/api/visualcore-public-api.txt`, `Packages/VisualCore/README.md`,
  `Packages/VisualCoreRendering/Tests/VisualCoreRenderingTests/ShaderBundleTests.swift` (its include list names every
  `vc/*.glsl` file, so `vc/lamp.glsl` is added there) and, for the adoption, Polar Waveglass's `WaveglassShading.swift`
  and package manifest (its `PolarWaveglassShaders.swift` is not changed).
- Edits: `Packages/ExperiencesRound03/Package.swift` (ColorVaultsScene gains VisualCoreShaderSource,
  VisualCoreEffectsGraph, VisualCoreParameters and VisualCoreDiagnostics; its tests VisualCoreTestSupport; the
  Experience target VisualCoreEffects, iOS only, as Polar Waveglass's at Package.swift:410 … :495 at `ee11ff416`);
  `Packages/VisualCoreRendering/README.md` (a paragraph naming `vc/lamp.glsl` and `vc_litLamp`, with the lift);
  README.md and `docs/automatedtesting.md`.

## Assumptions

- The flat colour roles of R03-G16-04 stay for the fallback; the lit drawing replaces them with the classes above.
- The shared emissive pass and flash limit are sufficient; the backdrop is drawn in the scene pass before the parts,
  not as post-processing.
- Frame budget of the governor: 16.7 ms (60 frames per second); device thresholds are set in the device campaign.
- The beat's frame index, Reduce Motion and Reduce Flashing come from the presenter (R03-G16-06/07).
- Depth-3 rooms span about 11 px of a 256-px still and their pointers under 1 px (R03-G16-04 clarify 3), so pointer
  classes are proven by the twin and parity grid, not by still masks.
- Stills are simulator evidence only; device appearance and performance wait for the device campaign.

## Open points for clarify

None. The three proposed answers were accepted at clarify (Q6 lamp lift, Q7 hue-normalised pools, Q8 tube
sweep); Q9 and Q10 settle the R03-G10-05 dependency and CI group d's time.

## Amendments 2026-12-26 (analyze)

The clarify records above are kept as written; these readings apply (tasks.md §Analyze amendments):

- N1 (A14): clarify Q5's `Package.swift:238–244` and the plan-time citations are the lines before R03-G17-04's
  `53453a4c5`; at `ee11ff416` `ColorVaultsExperience` is :254 … :260 and Polar Waveglass's entries are :410 … :495.
- N2 (A5): clarify Q9's read-only pieces of R03-G10-05 are five, not two: besides `LitProgramTable.swift` and
  `vc/glassfilm.glsl`, Color Vaults uses `RadialBackdropFrame.swift` (`fragmentSource(prefix:colour:)`, same commit
  `6114df2c3`), `UniformArrayPadding.swift` and `GlowSetting.swift` (`7700e9f5b`); `r1005-pieces` and
  `r1005-pieces-r2` name all five (research D13).
- N3 (A22): "GLSL ES 3.0 through the shared expansion" means `#version 300 es`, written by the shared
  `ShaderLibrary` as line 1 of every expanded source; no game source or include carries a version line.
- N4 (A6): "moves to a new group e" in clarify Q10 reads "the next free group letter": R03-G23-02's T-027 may open
  group e first.
