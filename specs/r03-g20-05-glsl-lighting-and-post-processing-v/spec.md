# Feature Specification: R03-G20-05 — Time-Lock Labyrinth: GLSL lighting and post-processing visual signature

**Feature Branch**: `r03-g20-05-glsl-lighting-and-post-processing-v` (spec directory only; work on `main`)

**Created**: 2026-12-26

**Status**: Implemented (2026-12-27); close pending

**Ledger gate**: R03-G20-05 (migration ledger, game feature of experience R03-G20) · FR-R03G2005-###,
SC-R03G2005-###, T-R03G2005-###

**Input**: the archived R03-G20-05 `/speckit-specify` prompt (round3.md line 21715) with the canonical overrides of
the invocation. Product intent: "Synchronize repeating gates with a moving light traveler." Feature contract:
"Implement original GLSL ES shader pipeline, real renderer hero scenes, safe bloom, adaptive visual quality." Hero art:
"clockwork doors pulse in offset temporal loops; Deterministic timeline buffers, ghost trails, reversible deformation
shaders." Math foundation: "state[k+1]=F(state[k],actions[k]); snapshot every 120 ticks and hash canonical state."
Solver basis: "bounded time-expanded search with cycle memoization." In this game (R03-G20-01, committed) a traveler
walks a route of 2 … 32 cells, one cell per tick, and waits while the gate on the next route cell is closed; 1 … 6
gates repeat a loop of 2 … 8 slots, and the step from tick t to t + 1 reads slot t mod L
(`LabyrinthPatterns.isOpen`, TimeLockLabyrinthLevel.swift:135); 1 … 3 sentinels shuttle on their corridors. The physical
judgement is the first contact (shared cell or swap), else `escaped(a)` when the exit reached at tick a is held for
the hold, else `stranded`. The scene of R03-G20-04 turns (level, patterns, tick, tier) into eleven part kinds
(`LabyrinthPartKind`, TimeLockLabyrinthScene.swift:15) with integer records.

**Source provenance**: the archived specify prompt (`python3 scripts/planning_index.py prompt --feature R03-G20-05
--stage specify`); the R03-G20 design in `docs/archive/planning/rounds/round3.md` §20 (heading at line 21338; renderer
line "The renderer consumes immutable snapshots and interpolates between previous and current tick"; geometry "motion
trails, reversible shader deformation and ghost snapshots"); `docs/catalog/experience-catalog.json` (R03-G20, line
14079, family "Temporal puzzles", premium); the Time-Lock Labyrinth targets of R03-G20-01 … 04; the sibling looks
R03-G17-05, R03-G18-05 and R03-G19-05 (specs with their clarify answers and analyze amendments) as the pattern; the
shared code read at HEAD `cd324f234` and the three lifts that are being installed (§Reuse).

**How figures are marked**: **(S)** read from committed source, a record or a spec; **(C)** computed on 2026-12-26 while
drafting, by one read-only script that imports the independent models `g2004` (rules) and `g1905` (shared lighting
terms); **(E)** estimate or bound by arithmetic. A constant of the look is a proposal unless it is marked (S). The
gate's own model (`g2005`) re-derives every (C) at clarify or plan before a test relies on it.

Canonical overrides:

- **Packaging (ADR-0009, Auto-Creator.md §21).** This feature adds sources to the existing `TimeLockLabyrinthScene` and
  `TimeLockLabyrinthExperience` targets of `Packages/ExperiencesRound03`. It adds no app target, bundle identifier,
  XcodeGen scheme, store listing, presenter, registration or `project.yml` link: Time-Lock Labyrinth becomes a
  registered candidate at R03-G20-10 and is integrated at X-R03-G20. The experience is premium; entitlement comes from
  the shared purchase controller, and nothing here touches it. The source's price, "no IAP" and per-round device text is
  ignored. No advertising of any kind, no network, no tracking.
- **No new renderer.** Everything is drawn through the existing OpenGL ES → ANGLE → Metal path with the shared
  adapters: the keyed lit part drawing and its lifecycle, the shared GLSL library under `GLSL/vc/`, and the shared
  emissive pass with its flash limit. Nothing in `Vendor/angle` or `External/projectm-ios` is touched.
- **Maximal reuse (CLAUDE.md rule 13).** Every lit piece the earlier looks lifted is used as it is (§Reuse). One
  piece would otherwise be copied from Pendulum Timeglass, the ghost-trail weights; its lift has two real callers and
  is settled by the clarify answer Q1. The held share of a step moved too, as `TickBlend.windowShare` (A21, 2026-12-27).
  Nothing game-specific moves.
- **Shaders only portray truth.** Gameplay truth is the CPU core (R03-G20-01 … 03), serialised apart from the render
  snapshots (R03-G20-04). The look reads the records of one snapshot, or of two snapshots of adjacent ticks during a
  transition, plus the level they were compiled from, the curriculum entry's palette and variety and the presenter's
  frame index. It never steps a body, opens a gate, or decides a wait, a contact or an escape; it never writes back. No
  gameplay value is computed in GLSL.
- **Device-only items:** frame time, thermal behaviour, memory and the look on D1–D3, after ImplementationLock-100.
  **Owner-only items:** none.
- **Runtimes.** iOS 27.2 is this gate's simulator pass. Every iOS 26.5 run (parity, digest, stills, the comparison of
  the two runtimes) belongs to X-R03-G20.
- **Prior completions (traceability, the last two):**
  - R03-G20-03 (pass, commit `0cccd49e1`): the stored 100-level curriculum `TimeLockLabyrinthCurriculum.json` (tl-001 …
    tl-100, five bands of 20, file SHA-256 `59820218…`, catalog digest `1923e77f…`). Each entry carries its level, its
    `target` patterns, the witness toggles, a `palette` (`LabyrinthCurriculumEntry.palette`,
    TimeLockLabyrinthCurriculum.swift:561) and three `variety` values (:563; `TimeLockLabyrinthCompiler.varietySpec`,
    TimeLockLabyrinthCompiler.swift:1405, scope "r03-g20": doorGlow 0.8 … 1.2 "door emission", trailOpacity 0.85 …
    1.15 "traveler trail transparency", sweepPace 0.9 … 1.1 "sentinel sweep animation pace"). Palettes: aurora 24,
    verdigris 24, ember 19, nocturne 18, brass 15 (C). Stored extremes 0.8009 … 1.1959, 0.8503 … 1.1487 and 0.9028 …
    1.0968 (C). No entry is `certifiedImpossible` (S).
  - R03-G20-04 (implemented; its record is a precondition of this gate): `TimeLockLabyrinthSceneCompiler`
    (TimeLockLabyrinthSceneCompiler.swift:23; `compile` :193, `focusTick` :178, `camera` :211) and `LabyrinthSceneCache`
    (:669, `snapshot` :711) build a `LabyrinthSceneSnapshot` (TimeLockLabyrinthScene.swift:179) with `path`,
    `sentinels`, `verdict`, `judgement` and the parts ground, route, corridors, door k, dial k, path, sweep j, traveler,
    sentinel j, cursor and verdict. Tick t of the run lies at y 1.60 + 0.25 t above the cells it visits; the present
    stands on the floor. The iOS `TimeLockLabyrinthGeometryDrawing` draws eleven flat colour roles. Five scene digests
    are pinned and five flat stills stored under `docs/apps/time-lock-labyrinth/stills/ios27/`: tl-001, tl-021, tl-041,
    tl-061 and tl-081 at their targets and focus ticks 5, 9, 11, 15 and 24 (S). Its amendment A43 hands over the look
    items: far-tick translucency, the interpolation between ticks, and the door pulse with emission.

## Reuse (shared pieces, never forked)

Committed pieces were read at HEAD `cd324f234`; all are used as they are:

| Piece | Where | Use here |
|---|---|---|
| `LitLight`, `LitShading.base`, `specular`, `capLuminance`, `fitted`, `encode`; `vc/lighting.glsl`, `vc/fit.glsl` | VisualCoreShaderSource/LitShading.swift:97, :113, :156, :170, :187 | key, ambient, specular, caps, fit, sRGB |
| `LitShading.lamp`; `vc/lamp.glsl` | LitShading+Lamp.swift:24 | every lamp class, and the metal (specular 0) |
| `GlassShading.tint`, `colour`; `vc/glass.glsl`, `vc/glassfilm.glsl` | GlassShading.swift:55, :65 | door panels; mixing colours; the fade of the ghosts toward the night |
| `SurfaceShading.ghostFade`; `vc/surface.glsl` | SurfaceShading.swift:93 | ghost weight by tick distance |
| `Palette` (2 … 8 sRGB stops) | VisualCoreParameters/Palette.swift:6 | traveler light, door light and three sentinel colours |
| `TravellingWave.gain`; `vc/wave.glsl` | TravellingWave.swift:30 | door pulse, trail pulse, breathing |
| `RadialGradient`; `vc/radial.glsl`; `RadialBackdropFrame` | VisualCoreParameters/RadialGradient.swift:39 | the palette backdrop and the night the ghosts fade into |
| `ease(_:_:_:)` | VisualCoreMath/Easing.swift:17 | inside `TickBlend` only |
| `VertexCode.coded`, `uncoded`; `vc/code.glsl` | VisualCoreScenes/VertexCode.swift:71, :47 | codes at scale 16, and 64 for the route |
| `Mesh.subMesh(triangles:)` | VisualCoreScenes/MeshSelection.swift:14 | the panel as a drawn part of its own |
| `GlowSetting`, `EffectScene.glowWrapped`, `GlowLitScene` | VisualCoreEffectsGraph, VisualCoreEffects | safe bloom and flash limit |
| `LookEncoding`, `LookConstant`, `encodingFields`; `FieldRangeCheck`; `UniformArrayPadding` | as in R03-G19-05 | look digest, refusals, uniform arrays |
| `FrameTimeGovernor` | VisualCoreDiagnostics | adaptive quality tier |
| `LitPartDrawing`, `LitProgramSource`, `LitProgramUniforms`, `LitDrawingLifecycle`, `LitPartRenderScene`, `CodedPartCache`, `LitProgramTable` | VisualCoreRendering | the lit drawing, its lifecycle, fallback and coded-copy cache |
| `StillProbe`, `ParityRun`, `ProjectedCoverage`, `FlashCounter` | as in R03-G19-05 | stills, parity, masks, flashes |

Installed by the sibling gates and adopted here without a change; none of the three was in the API baseline when this
was drafted, all of them are now (research §0), and the run-check `awaited-pieces` confirms it before the install:

| Piece | Owner | Use here |
|---|---|---|
| `LitShading.levelled(_:luminance:)`; `vc/level.glsl` `vc_litLevelled` | R03-G17-05 | every emission: colour ÷ Y(colour) · level |
| `LitPartDrawing.translucentClasses`; `SphereFraming.farToNear(_:eye:)` | R03-G17-05 (contracts/translucent.md) | the closed door panels |
| `TickBlend` (`init?(from:to:frame:length:)`, `progress`, `tau`, `restingTick`) | R03-G19-05 (contracts/tick-blend.md) | the reversible motion between two ticks |

Not used: `TrailLayer` (it decays a frame-feedback image by elapsed time, so a still or a replay would depend on the
frame history; the ghost trail here is the run's own echo stack) and `HueWheel` (no hue rule in this game).

## Clarifications

### Session 2026-12-26 (specify; decisions recorded autonomously)

Resolved autonomously (owner rule: no routine questions), recommended option first; rejected alternatives recorded.
Camera, gesture, scrub pace, spoken descriptions, persistence and the presenter belong to R03-G20-06 … 08. The five
points left open here were decided in the clarify session below, each as the text already followed.

- Q1: What is the "present" the look is drawn at, and from which snapshots? → A: a real number τ. At rest it is the
  snapshot's tick s and one snapshot is drawn. A step between adjacent ticks a and b = a + 1, in either direction, is a
  `TickBlend` of N frames: τ = a + p with p = `progress`, and backward frame j is stored as frame N − j, so both
  directions draw the same frames in reverse order, bit for bit. During a step the drawing holds the two snapshots of a
  and b (same level, patterns, tier and detail row), as the design's renderer line asks; both come from the R03-G20-04
  cache. When `restingTick` is not nil the snapshot of that tick is drawn at rest. N = round(transitionFrames ÷
  sweepPace), 16 … 20 frames. A jump of more than one tick, a change of the patterns, Reduce Motion or N = 0 cuts to the
  new snapshot. Rejected: a blend from the direction of travel (its backward frames differ from the forward ones in
  1,548 of the 26,305 frame pairs of the 100 target runs, C); elapsed time; one snapshot plus a second walk of the
  rules for the next tick (shaders and look would own a rule).
- Q2: What moves during a step? → A: only drawn vertices, in the vertex shader, from uniforms the CPU derives from the
  two snapshots: the traveler by (cell_b − cell_a) · p and sentinel j (body and tag) by its own difference · p, rigidly
  in x and z; the cursor's rail by 0.25 p upward; every slot pointer along the circle about its dial's axis, shifted
  without turning by R(2π p ÷ L) · c − c (c its compiled centre relative to the axis, R the turn clockwise from above),
  forward through a loop wrap; the panel of a door whose state changes (Q3). Everything else stays as compiled: a
  waiting traveler does not move. At p = 1 every moved vertex of the traveler, sentinels, rail and pointers equals the
  upper snapshot's within 1e-12. Rejected: a pointer sphere turned as one body (it is compiled unturned in every slot,
  so its vertices would miss the next mesh by up to 0.1000 at loop 2 and pop at the end of the step, C); meshes rebuilt
  per frame; the echoes sliding up or down their stacks (tick t has one height, y 1.60 + 0.25 t, and the cursor
  is what moves).
- Q3: When does a door move? → A: a gate's slot a mod L governs the whole step from a to b, so its door keeps the state
  of tick a until p = doorHold = 0.75 and changes in the rest of the step: closure c(p) = c_a + (c_b − c_a) · d(p),
  d(p) = clamp((p − doorHold) ÷ (1 − doorHold), 0, 1), c = 1 closed and 0 open. The panel hangs from its lintel: a panel
  vertex at height y is drawn at 0.84 − (0.84 − y) · c, so it rolls up into the lintel and comes down again (the
  reversible deformation). The mesh comes from whichever of the two snapshots holds the panel; at c = 0 no panel is
  drawn. In a gate passage the traveler is 0.25 of a cell from the door plane when the panel starts to fall, about its
  own radius 0.24. Rejected: a cross-fade over the whole step (in 209 of the 225 gate passages of the 100 target runs
  the door is closed again in the next slot, C, so the picture would show the traveler walking into a door that is
  already half shut; counterexample 1); a change at p = 0 (it would show slot b for a step that slot a governs); a door
  that snaps (no "reversible deformation").
- Q4: How does a fragment know its piece? → A: by a coded copy through `VertexCode` with runs in the R03-G20-04 merge
  order and the shared builders' exact vertex counts. Scale 64 for the route (code i for tile i, at most 32 tiles, and
  code n, at most 32, for the goal ring). Scale 16 for the corridors (2j rail, 2j + 1 badge), door (0 and 1 posts, 2
  lintel, 3 panel), dial (sector s, hub L), sentinel (0 body, 1 tag) and cursor (0 rail, k + 1 pointer of dial k).
  Ground, path, sweep, traveler and verdict carry no code. An echo's tick follows from its undeformed height by the band
  rule t = floor((y − 1.60) ÷ 0.25 + 0.5): the largest echo reaches 0.10 from its centre, 0.4 of a tick, below 0.5; 0
  mismatches over ticks 0 … 120 in single precision (C). Rejected: one part per tile or echo (hundreds of draw calls
  against the family's 48) and codes for echoes (121 ticks need a scale whose GPU parity is not proved).
- Q5: Which parts glow? → A: five classes, each from a record: the traveler; the present echo of its path (presence
  max(0, 1 − |t − τ|), so one echo at rest and two sharing one emission during a step); the lintel of an open gate, by
  its openness 1 − c; the escape rings of an `escaped` verdict; and the goal ring while the traveler stands on the exit
  in a run whose verdict record is `escaped`. Each emission is the palette colour levelled to one luminance, so every
  palette blazes equally, and each lies in 0.55 … 0.96 at rest. Everything else is capped at 0.25 or less, below the
  glow's soft start 0.275. Rejected: glowing sentinels (danger would bloom like the goal); a goal ring lit by arrival
  alone (counterexample 2); a glowing contact frame; a glowing panel (the closed door would call the player).
- Q6: What is the door pulse? → A: two readings of the same pattern. Through the ticks each open gate's lintel lights
  and dims with its own slots, so doors with different patterns pulse in offset loops. At rest a `TravellingWave` of one
  turn runs round every dial and brightens the sectors of the open slots as it passes, inside their cap; its position is
  the slot s ÷ L, so nothing jumps when the tick changes. Rejected: a pulse on closed sectors (it would hint at an
  opening that is not there) and a phase per gate that no record holds.
- Q7: How are the ghosts drawn? → A: opaque, faded toward the night: weight w = min(1, ghostFloor + (1 − ghostFloor) ·
  `ghostFade`(|t − τ|, ghostLife, ghostCurve) · trailOpacity), colour `tint(night, lit, w · share)`, capped at 0.25.
  Past echoes (below the cursor) take a share of the door light, future ones (above it) a share of frosted glass, by the
  past weight clamp(τ − t, 0, 1); a pulse runs along the past side toward the present. The sweeps take the same weight
  with trailOpacity 1 (the variety names the traveler's trail only), their sentinel's colour, a smaller share, no
  pulse and no emission. Rejected: alpha-blended echoes (up to 121 in one mesh would need a sort inside the mesh, which
  the shared translucent class does not offer; the R03-G19-05 answer) and a fade to black (the whole run is the puzzle's
  state, so no tick may vanish).
- Q8: At which settings are the lit stills drawn? → A: the five levels of R03-G20-04's stills (tl-001, tl-021, tl-041,
  tl-061, tl-081) at their targets and focus ticks 5, 9, 11, 15 and 24, all `escaped`, at rest, tier 0, beat 0, 256 ×
  256, under `docs/apps/time-lock-labyrinth/stills-lit/ios27/` with `SHA256SUMS`. They hold the palettes aurora,
  verdigris and ember (S), and 6 future echoes in four of the five scenes (C). Drawn and measured but not stored:
  tl-001's target in the step 4 → 5 at a fixed N = 18 (frames 9 and 15, forward and backward), tl-001's start at tick 4
  (caught on the exit, goal ring dark), tl-063's start in the step 4 → 5 (nocturne, the swap, N = 18, frame 9) and
  tl-002's target at tick 5 (brass). Rejected: start settings for the stored stills (no goal, no rings) and byte
  equality across runtimes (the blur's rounding is not guaranteed equal).

### Session 2026-12-26 (clarify)

Decided by the lead under the owner's standing delegation, each as the draft recommended.

- Q1: Are the ghost-trail weights lifted into VisualCore? → A: yes, at this gate's implement and after R03-G19-05 is
  recorded: `GhostTrail` with its GLSL twin holds the echo's weight min(1, floor + (1 − floor) · fade · opacity), its
  presence, its past weight and the band rule. Callers: Pendulum Timeglass (`TimeglassShading.ghostWeight`,
  `TimeglassStateUniforms.presence`, `TimeglassPartCodes.echoTick`, `pt_echo`), which forwards bit for bit in Swift and
  in GLSL only if its five lit stills stay byte-equal, and this game (path and sweeps). Rejected: a copy here until a
  third temporal look (the reuse rule forbids it); a lift before R03-G19-05 installs (it holds up a ready gate).
- Q2: Are the closed panes translucent? → A: yes, the shared translucent class at opacity 0.55, far to near. The
  traveler often stands in a closed doorway, because the door shows the next step's slot. Rejected: opaque glass (it
  hides the light the game is about).
- Q3: Do the panes repeat the gate's pattern as slats? → A: yes, L vertical slats, one uniform. The dials lie flat under
  a camera that looks down by only 0.35 rad. Rejected: plain bars, the same on every door; plain glass.
- Q4: When does a door change within a step? → A: in the last quarter of the eased step (`doorHold` 0.75). Rejected:
  across the whole step (contradicts the rule in 209 of 225 passages, counterexample 1); a snap at the end (no
  reversible deformation).
- Q5: What lights the goal ring? → A: the exit weight in a run whose verdict is `escaped`. Rejected: arrival alone (it
  celebrates 24 caught starts); only the completed hold (the stills at the arrival tick would show no lit goal).

## Product meaning

The look is what makes Time-Lock Labyrinth recognisable: a small stone path lies in a deep night, and a ball of light
walks it. Clockwork doors of dark brass stand on the path. When a door is open its lintel shines and the way is free;
when it is closed a barred pane of glass hangs in it, and the light can be seen waiting behind the pane. On every
lintel lies the door's dial: tall lit sectors where the loop opens, low dark ones where it does not, and a slow pulse
that runs round and lights the openings one after another, so doors with different loops answer each other. Steel
sentinels with a glyph on their heads patrol their rails. Above the floor stands time itself: every past and coming
tick of the traveler as a bead, warm below the cursor and glassy above it, bright near the present and never quite gone,
and beside it the flat glyphs of every sentinel's sweep. Stepping the time does not jump: bodies glide, the cursor
climbs, the pointers turn, a pane rolls up or falls once the light has passed, and stepping back plays the very same
frames in reverse. When the run escapes, the goal ring lights under the traveler and rings of light gather in the beads
above it; the first touch of a sentinel is framed in red that never glows. This feature lights the meshes of R03-G20-04,
adds the ghosts, the door light and pulse, the goal, the reversible steps, the backdrop and the glow, and keeps the
picture safe (no flashing) and affordable on every tier. Nothing in the shading changes what the rules judge.

## User Scenarios & Testing *(mandatory)*

### User Story 1 - A clockwork labyrinth in a deep night (Priority: P1)

The player sees stone tiles on a dark bed, brass doors with barred glass, dials, steel sentinels and one bright
traveler, over a palette backdrop that is brightest behind the labyrinth and fades to black at the corners.

**Why this priority**: this is the hero art and the game's identity.

**Independent Test**: draw the five stills through the GL path at tier 0 and measure each class's masked pixels
(`ProjectedCoverage`); compare the GPU shading with its CPU twin on a parity grid.

**Acceptance Scenarios**:

1. **Given** a compiled scene at tier 0, its target patterns at the focus tick and pulse and rhythm amplitudes 0,
   **When** it is drawn lit, **Then** the traveler, present echo, open lintels, goal ring and escape rings are each
   brighter in mean luminance than every capped class; walked tiles are brighter than tiles ahead, tiles brighter than
   the bed, and every class brighter than the backdrop, over masks of at least 4 pixels; no part is pure black.
2. **Given** a grid of normals, view directions, palettes, tick distances, codes, states and beats, **When** the GPU
   shading and its CPU twin are evaluated for each class and for the backdrop, **Then** they agree within 2/255 per
   8-bit channel.
3. **Given** a closed door with the traveler behind its pane, **When** the frame is blended, **Then** the pixel equals
   the twin's `encode(panel) · α + background · (1 − α)` within 2/255 per channel, and the traveler behind the pane is
   at least 3 times as luminous as the pane over the bed (4.1, C).

### User Story 2 - The whole run as ghost trails, past below and future above (Priority: P1)

Every tick of the traveler's run is a bead above its cell; the bead of the present glows, the others fade with their
distance from it but never vanish; every sentinel's sweep shows as glyphs in its colour.

**Why this priority**: "deterministic timeline buffers, ghost trails" is the signature, and the trails are the state
the player plans with.

**Independent Test**: on the host decode every echo vertex's tick, derive weight, side and presence for the start and
target patterns of every curriculum level, and check them against the records and τ.

**Acceptance Scenarios**:

1. **Given** a path or sweep part, **When** its vertices are decoded, **Then** each vertex's tick by the band rule is
   the tick of the echo it was built for (curriculum, and all 121 ticks of `r03-g20-wide`).
2. **Given** τ and an echo at tick t, **When** its weight is derived, **Then** it is the weight of clarification 7,
   non-increasing in |t − τ| and never below ghostFloor (0.35); its past weight is clamp(τ − t, 0, 1) and its presence
   max(0, 1 − |t − τ|); the presences of the two echoes of a step sum to 1.
3. **Given** the present path echo at rest, **When** it is shaded in the twin at any palette, variety and beat, **Then**
   its linear luminance lies in 0.55 … 0.96; every path echo at presence 0 and every sweep echo stays at or below 0.25.

### User Story 3 - Doors, dials, goal and verdict read at a glance, without colour (Priority: P1)

An open door has no pane and a lit lintel; a closed one has a barred pane and a dark lintel; the dial shows the whole
loop; the goal lights only when the run escapes; the first contact is a red square that does not glow.

**Why this priority**: "synchronize repeating gates with a moving light traveler" is the puzzle.

**Independent Test**: on the host derive every door, slot, tile, goal and verdict state for the start and target
patterns of every level at its focus tick, and of the five still levels at every tick 0 … H, and compare with
`TimeLockLabyrinthRun.readout`, `isOpen` and `physicalJudge`.

**Acceptance Scenarios**:

1. **Given** a door record at tick s, **When** its state is derived, **Then** the lintel is lit and no pane is drawn
   exactly when the gate is open in slot s mod L; the pane's slat i is bright exactly when slot i of the gate's pattern
   is open.
2. **Given** a dial record, **When** sector states are derived, **Then** sector s is lit exactly when its slot is open,
   the slot in use is raised by slotGain, and the hub is frosted when the gate is free and steel when it is locked.
3. **Given** the verdict record, **When** it is `escaped:…`, **Then** the escape rings glow and the goal ring glows by
   the traveler's exit weight at τ; **when** it is `caught:…`, **then** the frame is warning red capped at 0.25 and the
   goal ring stays dim even if the traveler stands on the exit; **when** absent, neither rings nor frame are drawn.

### User Story 4 - Reversible motion between ticks and a safe, breathing glow (Priority: P1)

Stepping the time moves everything smoothly to the next tick; stepping back plays the same frames in reverse. The light
breathes, the door pulse runs, bright parts get a soft halo, and the picture never flashes. Reduce Motion cuts steps and
stops the beat; Reduce Flashing halves the glow.

**Why this priority**: "reversible deformation shaders" and the pulse are the signature; photosensitive safety is not
optional.

**Independent Test**: on the host compute τ and every motion uniform for every adjacent tick pair of the 100 target
runs, forward and backward; on the simulator draw tl-001's step 4 → 5 both ways; animate one beat period and two series
of opposite steps with 6 resting frames between them and count flashes per region.

**Acceptance Scenarios**:

1. **Given** a step of N frames, **When** forward frame i and backward frame N − i are derived, **Then** τ, every
   offset, the cursor's rise, every pointer's shift and every closure are bit-equal, and the two drawn frames are
   byte-equal on one runtime.
2. **Given** a step in which the traveler passes a gate that closes in the next slot, **When** p ≤ 0.75, **Then** the
   door is drawn fully open, and at p = 1 fully closed; every closure is monotone in p; the drawing at `restingTick` is
   the resting snapshot itself.
3. **Given** Reduce Motion, **When** the tick changes or frames pass, **Then** the drawing cuts, the beat is held at 0
   and two frames at different frame indices are byte-equal; **given** Reduce Flashing, **then** the glow intensity is
   halved and the shared flash-limit pass runs; in every checked sequence no 8 × 8 region flashes more than 3 times in
   any 60-frame window.

### User Story 5 - Adaptive quality, same picture everywhere, real hero stills (Priority: P2)

On every quality tier the game keeps its identity at a lower cost. The same inputs give the same look everywhere,
drawing never changes the game state, and the project keeps real screenshots of the lit scene from the GL renderer.

**Why this priority**: the same app runs on every supported device; the visual regression (R03-G20-09) depends on it.

**Independent Test**: a look digest pinned on the host and iOS 27.2; one frame per tier; the play fingerprint before
and after drawing; five lit PNGs with their SHA-256.

**Acceptance Scenarios**:

1. **Given** the look table, **When** tiers 0 … 3 are drawn, **Then** tier 0 has full shading, film, pulses and glow;
   tier 3 has no glow, pulse or film, while colours, ghosts, doors, slats, goal, rings, steps and backdrop stay.
2. **Given** the shared governor, **When** frames run over budget or recover, **Then** the drawn tier follows its level
   (shared rule, unchanged); the look table's tier count equals `LabyrinthSceneDetail.table.count` (4), and its digest
   equals the pinned value on the host and iOS 27.2.
3. **Given** the five still settings, **When** the still test runs with the write switch, **Then** five lit PNGs are
   stored with `SHA256SUMS`, and `TimeLockLabyrinthPlay.fingerprint` (TimeLockLabyrinthPlay.swift:188) is unchanged.

### Edge Cases

- A gate that is never open (18 of the 100 starts hold one, C): its dial has no lit sector, its pane no bright slat, and
  its lintel never lights.
- A gate open in every slot (tl-001's start `111`): no pane at any tick; no closure changes; the lintel stays lit.
- A traveler that waits (461 of the 1,365 steps of the target runs, C): it does not move; the next echo is a box above
  the same cell; in 198 of those steps the door is open at the next tick, so it rolls up in the last part of the step.
- The traveler standing in a closed doorway: normal, since the door shows the slot of the next step; the pane is
  translucent, so the light stays visible.
- A swap contact (13 starts, C; tl-063 first in the scene spec): at τ = t − 0.5 traveler and sentinel meet at the
  midpoint of their cells, straight below the red frame. tl-063's own pace gives N = 17, which has no frame at p = 0.5,
  so the check fixes N = 18.
- A contact after the hold (fixture `r03-g20-cx-after`, `001`: `escaped:7`, shared cell at tick 10, C): no red appears,
  because red comes from the verdict record only.
- A run caught on the exit (24 starts, C): the goal ring stays dim.
- A stranded run (14 starts): no verdict part, focus tick the horizon.
- A `certifiedImpossible` fixture: the judgement text is `impossible`; the look follows the verdict record, which stays
  physical.
- A loop wrap (slot L − 1 to 0): pointers turn forward by 2π ÷ L; the pulse passes without a jump.
- A step at the ends: none before tick 0 or after the horizon; a tick outside 0 … H is refused by the scene compiler.
- The longest run (`r03-g20-wide`, horizon 120): 121 echoes per stack decode by the band rule; ghostFloor keeps them.
- Two closed doors one behind the other: panes are drawn far to near by their gate cells' distance from the eye, ties
  by gate index; at most 4 panes are drawn in a curriculum scene (C), 6 under the rules.
- The two snapshots of a step disagree in level, patterns, tier or detail row, or their ticks are not adjacent: the
  drawing cuts to the snapshot of the step's end tick.
- A zero-length normal must not produce NaN; the shared base terms guard it.
- A view-size change, context loss or memory warning rebuilds or releases programs, GPU buffers and glow targets;
  nothing partial is drawn. The glow graph above its memory quota at a very large view: the shared effect renderer
  passes the scene through without glow and records the error.
- A shader compile failure: the drawing falls back to the flat `TimeLockLabyrinthGeometryDrawing` (opaque panes, no
  motion between ticks) and records the reason.
- The codes of a part cannot be built: that part is drawn with `VertexCode.uncoded` and its state uniform set to "none",
  so every vertex takes the part's non-emitting case (tiles ahead, a dark door frame, a door without a split pane drawn
  whole and opaque, closed sectors, a sentinel body, the cursor's rail) and the part does not move during a step; the
  reason is recorded; every other part still draws lit and moves. The traveler carries no code and always moves.
- A level outside the curriculum: palette nocturne and variety 1, 1, 1. A variety value outside its range: neutral
  values are drawn and the throwing initialiser names the refusal (`r3-g20.look`, "variety.<name>").

## Requirements *(mandatory)*

### Functional Requirements

- **FR-R03G2005-001**: The parts MUST be lit with one directional key light, a hemisphere ambient term and a specular
  highlight, in linear light, in GLSL ES 3.00 programs of the experience compiled through the shared shader path; the
  base terms, lamps, glass, fade, wave, levelled emission and codes MUST be the shared functions of §Reuse with their
  shared GLSL twins (no game copy).
- **FR-R03G2005-002**: Each curriculum palette (brass, verdigris, ember, nocturne, aurora) MUST be one shared `Palette`
  of five sRGB stops: the traveler's light, the door light, and the colours of sentinels 0, 1 and 2; and one shared
  `RadialGradient` backdrop with every channel at most 0.05, centred on the projection of the scene's bounds centre.
  The palette comes from the curriculum entry (nocturne outside it). Colour is never the only signal of an identity or a
  state (§State cues).
- **FR-R03G2005-003**: The board MUST be shaded in fixed capped classes: bed (cap 0.07), stone tiles (cap 0.25) that
  take a share of the traveler's light once the traveler has reached them at τ, rails, glyph badges and tags in their
  sentinel's colour, steel sentinel bodies, brass posts and unlit lintels, and the cursor's rail and pointers as frosted
  lamps. Each class whose top face would fall below the backdrop MUST carry a constant core that lifts it above.
- **FR-R03G2005-004**: Every echo MUST take the ghost weight of clarification 7 from its tick distance to τ, a tint by
  its past weight, a fade toward the palette's night and the cap 0.25; path echoes on the past side MUST be modulated by
  the trail pulse; the path echo at presence p > 0 MUST add the traveler's light levelled to presentLevel · p ·
  breathing. Sweep echoes MUST never emit.
- **FR-R03G2005-005**: A door MUST show its state by geometry first and light second: the pane drawn by its closure, a
  translucent class (opacity panelAlpha, cap 0.20) whose L vertical slats repeat the gate's pattern (slot 0 at the left
  as seen from the authored camera's side; bright open, dark closed), and the lintel lit by its openness at openLevel ·
  doorGlow in the door light. A dial MUST show open sectors as lamps of the door light with the door pulse and closed
  sectors as shaded brass, both raised by slotGain in the slot in use; open ones are capped at 0.25, closed ones at
  0.25 · closedShade (0.1625), so a closed sector never reaches the open sector's cap. Its hub is a frosted lamp (free)
  or steel (locked).
- **FR-R03G2005-006**: The goal ring MUST be a dim lamp of the traveler's light (cap 0.25) and MUST add goalLevel by the
  traveler's exit weight at τ only when the verdict record is `escaped`; escape rings MUST glow at ringLevel; the
  contact frame MUST be warning red, capped at 0.25, never emitting. No other class may use the warning red.
- **FR-R03G2005-007**: Steps MUST follow clarifications 1 … 3 through the shared `TickBlend`: τ from (a, frame, N) only,
  N = 0 (cut) when transitionFrames is 0, else round(transitionFrames ÷ sweepPace) raised to 16 when it is smaller, only
  between adjacent ticks of one level, pattern set, tier and detail row; the vertex shader MUST move only the traveler,
  sentinels, cursor and changing panes, by uniforms; CPU meshes and records are never changed.
- **FR-R03G2005-008**: Every state (τ, presence, past weight, offsets, closures, slot in use, slats, sectors, walked
  tiles, exit weight, verdict kind) MUST be derived on the CPU from the records of the drawn snapshots, the level they
  were compiled from, the curriculum entry and the frame index, and MUST reach the shader as uniforms; vertices MUST
  carry the codes of clarification 4, and echo ticks MUST come from the band rule.
- **FR-R03G2005-009**: The shading and the vertex motion MUST have a CPU twin evaluated from the same look settings; GPU
  and twin MUST agree within 2/255 per 8-bit channel on a parity grid for every class, the pane's blend and the
  backdrop, and moved vertices MUST project within 0.5 px of the twin's, on iOS 27.2 here and on iOS 26.5 at X-R03-G20.
- **FR-R03G2005-010**: The frame MUST pass through the shared emissive pass configured from the tier's `GlowSetting`
  with its Reduce Flashing rule; no other post-processing is added. The beat MUST be the frame index modulo
  round(beatPeriod ÷ sweepPace) frames, never wall-clock time. No region may flash more than 3 times a second; for this,
  a step in the opposite direction MUST start after at least 6 resting frames (an input rule that R03-G20-06 keeps; the
  drawing does not enforce it). A look table MUST define tiers 0 … 3 (film, pulse and glow per tier; everything else the
  same on every tier), the tier MUST come from the shared `FrameTimeGovernor`, and the table MUST have a SHA-256 digest
  of its canonical encoding, pinned in tests and equal on the host and iOS 27.2 (iOS 26.5 at X-R03-G20).
- **FR-R03G2005-011**: Drawing MUST NOT change the play state and MUST NOT feed back into the rules. GPU objects MUST
  belong to the GL context that made them, be rebuilt after a context loss or resize and released on a memory warning,
  with none leaked; a shader build failure MUST fall back to the flat drawing of R03-G20-04 and record the reason.
  Invalid look settings (non-finite values; a field outside its range; filmMin not below filmMax; pulse plus rhythm
  above 0.4; a beat period outside 60 … 720; a transition of 1 … 15 frames; doorHold outside 0.5 … 0.9; a backdrop
  channel above 0.05; a glow soft start not above 0.25; a tier outside 0 … 3; a variety value outside its range; codes
  that cannot be built) MUST be refused with reason code `r3-g20.look`, the first failure named. Five lit stills MUST be
  drawn off screen through the GL path and stored as PNG evidence with `SHA256SUMS`.
- **FR-R03G2005-012**: A piece that a second game copies MUST go to VisualCore with a CPU twin where it has GLSL, `///`
  docs, tests, an API baseline update and the seven-step reference regression, and only with two real callers. The one
  candidate of the draft is the ghost-trail weights (lifted, clarify answer Q1; callers Pendulum Timeglass R03-G19-05
  and this game); the held share followed as `TickBlend.windowShare` (A21).
  The plan's
  copy check compares this look with every round-three look before implement.

### State cues (no state by colour alone)

| State | Cue without colour | Light |
|---|---|---|
| Gate open or closed now | pane absent or present; sector in use tall or low | lintel lit or dark |
| Gate's loop | tall and low sectors; slats of the pane | open sectors lit, pulse |
| Gate free or locked | sphere or cube hub | frosted or steel |
| Slot in use | pointer sphere | sector raised by slotGain |
| Traveler moved or waited | sphere or box echo | — |
| Past, present, future tick | below, at or above the cursor's rail | only the present echo glows |
| Sentinel identity | glyph circle, triangle, square on badge, tag and sweep | its colour, dim |
| Walked tiles | the path's echoes stand above them | brighter stone |
| Entry and exit | diamond tile; ring | goal ring glows on escape |
| Escape or contact | round rings or one square frame | glowing or red and dim |

### Input schema (proposal)

`LabyrinthLook` per tier: `tier` (0 … 3); the shared `LitLight`; `bedAlbedo`, `stoneAlbedo`, `brassAlbedo`,
`steelAlbedo` (0 … 1); `bedCore`, `tileCore`, `goalCore`, `railCore`, `brassCore`, `steelCore`, `bodyCore`,
`travelerCore`, `echoCore`, `openCore`, `dimLevel` (0 … 1); `walkedTint` (0 … 1), `walkedGain` (1 … 3); `railTint`,
`bodyTint`, `panelTint` (0 … 1); `closedShade` (0 … 1); `slotGain` (1 … 2); `slatDark` (0 … 1); `panelAlpha` (0.2 …
0.8); `pastTint`, `futureTint` (0 … 1); `pathShare`, `sweepShare` (0 … 1); `ghostLife` (1 … 24 ticks); `ghostCurve` (0.5
… 4); `ghostFloor` (0.1 … 0.8); `travelerLevel`, `presentLevel`, `openLevel`, `goalLevel`, `ringLevel` (0 … 1.5);
`filmMin`, `filmMax` (nm, 100 … 1,000, min < max); `filmIndex` (1.2 … 2.0); `filmShare` (0 … 1); `pulseLength` (0.05 … 1
of the run); `pulseAmplitude` (0 … 0.3); `rhythmAmplitude` (0 … 0.1); `beatPeriod` (60 … 720 frames); `transitionFrames`
(0 or 16 … 60); `doorHold` (0.5 … 0.9); five palettes and five backdrops; the shared glow setting or nil. Drawing
inputs, not look fields: one snapshot, or two of adjacent ticks with a `TickBlend`; the level; the palette name and
three variety values; the frame index; Reduce Motion and Reduce Flashing.

Constants of the twin (one owner, read by the GLSL): brass (0.78, 0.56, 0.24), steel (0.78, 0.80, 0.85), frosted (0.90,
0.92, 0.95), slate (0.10, 0.11, 0.13) and red (1.0, 0.20, 0.15), all as in R03-G19-05 (S); stone (0.62, 0.58, 0.50);
lamp albedo 0.30, cap 0.25, bed cap 0.07, pane cap 0.20, glass rim power 2.5 and intensity 0.35, film edge power 0,
glow threshold 0.55. Read from the scene compiler and not encoded: `timeBase` 1.60, `tickPitch` 0.25, the pane's top
0.84, width 0.56 and height 0.68 (S).

Values: the shared light of the earlier looks (key (0.35, −0.45, 0.82) normalised, intensity 0.9, sky (0.10,
0.11, 0.14), ground (0.03, 0.03, 0.04), specular 48 / 0.35; S). bedAlbedo 0.25, stoneAlbedo 0.30, brassAlbedo 0.45,
steelAlbedo 0.40; bedCore 0.33, tileCore 0.12, goalCore 0.22, railCore 0.25, brassCore 0.04, steelCore 0.03, bodyCore
0.06, travelerCore 0.10, echoCore 0.30, openCore 0.22, dimLevel 0.5; walkedTint 0.4, walkedGain 1.8; railTint 0.35,
bodyTint 0.2, panelTint 0.35; closedShade 0.65, slotGain 1.6, slatDark 0.4, panelAlpha 0.55; pastTint 0.35, futureTint
0.35, pathShare 0.8, sweepShare 0.55; ghostLife 8, ghostCurve 1.5, ghostFloor 0.35; travelerLevel 0.66, presentLevel
0.62, openLevel 0.74, goalLevel 0.66, ringLevel 0.70; film 240 … 480 nm at index 1.45; pulseLength 0.5; beat period 240
frames; transitionFrames 18; doorHold 0.75. Backdrop inners brass (0.034, 0.024, 0.010), verdigris (0.008, 0.026,
0.020), ember (0.036, 0.016, 0.008), nocturne (0.008, 0.012, 0.030), aurora (0.006, 0.024, 0.022); outer (0.002, 0.002,
0.004), radius 1, falloff 1.5.

| Palette | Traveler light | Door light | Sentinel 0 | Sentinel 1 | Sentinel 2 | Linear luminance (C) |
|---|---|---|---|---|---|---|
| brass | 1.00, 0.93, 0.72 | 0.96, 0.70, 0.30 | 0.46, 0.72, 0.80 | 0.80, 0.48, 0.36 | 0.66, 0.78, 0.52 | 0.854, 0.519, 0.423, 0.276, 0.508 |
| verdigris | 0.90, 1.00, 0.86 | 0.40, 0.86, 0.70 | 0.90, 0.66, 0.42 | 0.62, 0.66, 0.92 | 0.88, 0.84, 0.58 | 0.934, 0.569, 0.459, 0.414, 0.662 |
| ember | 1.00, 0.88, 0.66 | 1.00, 0.52, 0.26 | 0.50, 0.70, 0.90 | 0.78, 0.56, 0.84 | 0.62, 0.82, 0.62 | 0.776, 0.383, 0.423, 0.366, 0.554 |
| nocturne | 0.96, 0.95, 0.84 | 0.58, 0.70, 1.00 | 0.90, 0.72, 0.48 | 0.52, 0.84, 0.80 | 0.86, 0.60, 0.76 | 0.879, 0.455, 0.523, 0.575, 0.418 |
| aurora | 0.94, 1.00, 0.90 | 0.44, 0.95, 0.72 | 0.72, 0.66, 1.00 | 1.00, 0.76, 0.54 | 0.90, 0.56, 0.80 | 0.957, 0.706, 0.455, 0.616, 0.407 |

| Tier | Film share | Pulse amplitude | Rhythm | Glow (threshold, knee, intensity, radius, quality) |
|---|---|---|---|---|
| 0 | 0.40 | 0.20 | 0.05 | 0.55, 0.5, 1.0, 8, half |
| 1 | 0.40 | 0.20 | 0.05 | 0.55, 0.5, 0.9, 6, half |
| 2 | 0.25 | 0.12 | 0.05 | 0.55, 0.5, 0.8, 4, quarter |
| 3 | 0 (none) | 0 (none) | 0.05 | none |

The tier rows are those of R03-G19-05 (S). With the variety applied: door emission 0.8 … 1.2 times its level; the fading
part of the path's weight 0.85 … 1.15 times, the weight staying in 0.35 … 1; steps 16 … 20 frames (stored paces give N =
16, 17, 18, 19 and 20 in 2, 28, 28, 27 and 15 levels, C) and beat periods 218 … 267 frames (stored 219 … 266, C).

### Surface classes (proposal)

With base = `LitShading.base`, spec = `LitShading.specular` as a grey, lamp(c, a, k) = `LitShading.lamp`, cap(x, m) =
`LitShading.capLuminance`, tint = `GlassShading.tint`, lev(c, l) = `LitShading.levelled`, night = the backdrop's inner
colour, light and door the first two palette stops, c_j sentinel j's stop, breath = 1 + rhythmAmplitude · sin(2π beat ÷
period), and metal = lamp₀(brass, brassAlbedo, brassCore) + brass · spec (lamp₀ the lamp without specular):

| Part | Class | Colour before fit and encode |
|---|---|---|
| ground | bed | cap(lamp(slate, bedAlbedo, bedCore), 0.07) |
| route tile i | tile, walked weight v_i | cap(lamp(tint(stone, light, walkedTint · v_i), stoneAlbedo, tileCore · (1 + (walkedGain − 1) v_i)), 0.25) |
| route ring | goal, lit weight g | cap(lamp(light, 0.30, goalCore), 0.25) + lev(light, goalLevel · g · breath₁) |
| corridor rail | rail | cap(lamp(tint(slate, c_j, railTint), 0.30, railCore), 0.25) |
| badge, tag | glyph | cap(lamp(c_j, 0.30, dimLevel), 0.25) |
| door posts | brass | cap(metal, 0.25) |
| door lintel | lintel, openness o | tint(cap(metal, 0.25), lev(door, openLevel · doorGlow · breath), o) |
| door pane | pane (translucent) | slat · cap(`GlassShading.colour`(tint(frosted, door, panelTint), film), 0.20), opacity panelAlpha |
| dial sector, open | sectorOpen | cap(lamp(door, 0.30, openCore · use · pulse), 0.25) |
| dial sector, closed | sectorClosed | cap(metal · closedShade · use, 0.25 · closedShade) |
| dial hub | hubFree, hubLocked | cap(lamp(frosted, 0.30, dimLevel), 0.25); cap(lamp(steel, steelAlbedo, steelCore), 0.25) |
| path echo t | past, present, future | cap(tint(night, lamp(m, 0.30, echoCore), w · pathShare · pulse), 0.25) + lev(light, presentLevel · presence · breath) |
| sweep echo t | sweep | cap(tint(night, lamp(c_j, 0.30, echoCore), w₁ · sweepShare), 0.25) |
| traveler | traveler | cap(lamp(light, 0.30, travelerCore), 0.25) + lev(light, travelerLevel · breath) |
| sentinel | body | cap(lamp(tint(steel, c_j, bodyTint), steelAlbedo, bodyCore), 0.25) |
| cursor | cursor | cap(lamp(frosted, 0.30, dimLevel), 0.25) |
| verdict, escaped | ring | cap(lamp(light, 0.30, 0), 0.25) + lev(light, ringLevel) |
| verdict, caught | contact | cap(lamp(tint(steel, red, 0.8), 0.30, dimLevel), 0.25) |
| backdrop | backdrop | `RadialGradient.color(at: q)` |

- v_i is 1 for tiles up to the route index at a, p for the index reached at b, else 0. g = 0 unless the verdict record
  starts with "escaped:"; then it is the mix of "on the exit" at a and b by p. o = 1 − c. breath₁ is 1 (the goal ring
  does not breathe, so its range has room).
- use = 1 + (slotGain − 1) · u_s, u_s the mix by p of "s is the slot of a" and "s is the slot of b". On an open sector
  pulse = `TravellingWave.gain`(1, pulseAmplitude, 1, 0, s ÷ L, beat, period).
- slat = 1 where the pattern is open in slot floor(L · x), clamped to 0 … L − 1, else slatDark; x is the pane's across
  coordinate, 0 … 1 toward +x for a door along x and toward −z for a door along z (contracts/shaders.md). The pane's
  normal at closure c > 0 is (n.x, n.y ÷ c, n.z), normalised in the fragment. The slat factor follows the cap: inside it
  the film would fill both slats up to the cap and the pattern would vanish (slat ratio 1.00 … 1.07 against 1.77 … 1.85
  over the bed, C).
- m = tint(tint(light, frosted, futureTint), tint(light, door, pastTint), past), past = clamp(τ − t, 0, 1); pulse on the
  path = `TravellingWave.gain`(1, pulseAmplitude · past, pulseLength, 0, t ÷ H, beat, period); w₁ is w at trailOpacity
  1.
- The film's thickness is filmMin + (filmMax − filmMin) · clamp((y − 0.16) ÷ 0.68, 0, 1) by the drawn height y.
- Every class is then `LitShading.fitted` and `LitShading.encode`; the pane is multiplied by its opacity after the
  encode (contracts/translucent.md of R03-G17-05). A pane adds no light: a composite is at most as luminous as the
  larger of pane and background (S).

**Class luminance order** (class means over their masks, pulse and rhythm 0, before the glow): traveler, ring, goal lit,
present echo and open lintel (0.55 … 0.96) above every capped class (at most 0.25); then walked tile above tile above
bed; open sector above closed sector at the same normal and use; everything above the backdrop centre. The five glowing
classes have no order among themselves; the traveler is told by size and place.

**Canonical encoding (proposal; the full field order stands in data-model.md).** Line "tl-look 1"; the constants line
(`LookEncoding.constantsLine`: brass, steel, frosted, slate, red, stone, lamp albedo, cap, bed cap, pane cap, rim power,
rim intensity, film edge power, glow threshold); then per tier: tier, `LitLight.encodingFields`, the 46 numbers in the
order of the input schema, the stops of all five palettes, all five backdrops (each in the order brass, verdigris,
ember, nocturne, aurora, that of `varietySpec`), and `GlowSetting.encodingFields` (R5). Every line ends in LF.

### Nonfunctional guardrails

- Determinism: no time, randomness, seed or noise; the frame index is the only animation input; equal inputs give equal
  pixels on one runtime and within 2/255 across runtimes; mirrored frames are byte-equal on one runtime.
- Cost: states O(parts + records) per snapshot; coded copies O(vertices) per changed part, kept by `CodedPartCache`; a
  frame of a step changes uniforms only, and the start of a step adds at most one cached snapshot. The draw calls are at
  most 25 parts, 6 panes and the backdrop, 32 (E), against the family's 48 (S).
- Portability: GLSL ES 3.00 through the shared expansion, no new extension, plain uniforms; at most 32 uniform vectors
  per program by the counting rule of R03-G19-05 (the largest declared list here, the dial's, needs 20, C), asserted per
  program and printed as `PROBE uniform-vectors <program> <count>`; loop bounds are constants (6 gates, 8 slots, 3
  sentinels).
- Memory: beside the R03-G20-04 meshes, coded copies of at most 17,688, 11,130, 10,362 and 5,926 vertices on detail rows
  0 … 3 at the rules bound (566,016 bytes on row 0 at 32 bytes per vertex) and, because a split pane keeps its door's
  vertices, at most 291,840 bytes more for the panes (C); the frame, depth and glow targets as in R03-G19-05 (about 57
  MB at 1,290 × 2,796 px, its arithmetic, S). All released on a memory warning.
- Test time: new host suites at most 30 s of test time; Time-Lock Labyrinth runs in CI group e with Pendulum Timeglass
  (last mirror 290.6 s, `R03-G20-04.ci-mirror-e`, S), re-measured at implement, after R03-G19-05's look suites: above
  432 s a warning, past 459 s a game moves to the next free letter (g is taken). No soak, no long replay; one beat
  period (263 frames for tl-015) and two series of 180 frames of opposite steps at 128 × 128, each with a control series
  of 180 frames.

### Key Entities

- **LabyrinthLook / LabyrinthLookTable**: the look of one tier; the four tiers and their digest.
- **LabyrinthPalette / LabyrinthVariety**: the five palettes by curriculum name; the entry's three checked values.
- **LabyrinthPresent**: τ at rest or from a shared `TickBlend`; the closure rule d(p) belongs to the twin.
- **LabyrinthPartCodes**: the coding rules, the band rule and the split of a door into frame and pane.
- **LabyrinthStateUniforms**: every state of FR-008 from one or two snapshots.
- **LabyrinthShading (CPU twin)**: the colour of each class, the pane's blend, the backdrop and the moved vertices.
- **TimeLockLabyrinthLitDrawing** (iOS): draws the snapshots lit through the glow, or falls back to the flat drawing.

## Success Criteria *(mandatory)*

### Measurable Outcomes

- **SC-R03G2005-001**: GPU shading equals its CPU twin within 2/255 per channel over a 64 × 64 grid for each of the 22
  surface classes (bed, tile, walked tile, goal dim, goal lit, rail, glyph, brass, open lintel, pane, open sector,
  closed sector, free hub, locked hub, past, present and future path echo, sweep, traveler, body, ring, contact; the
  cursor shares the free hub's formula) and the backdrop in 5 palettes (27 grids), and for the pane's composite over 8
  known backgrounds, one and two panes deep; moved vertices project within 0.5 px of the twin's at 512 × 512 px; on iOS
  27.2.
- **SC-R03G2005-002**: In 5 of 5 tier-0 still scenes, drawn again at 512 × 512 px with pulse and rhythm 0 and measured
  before the glow over masks of at least 4 px, the class luminance order holds. It holds in the same way on two drawn
  checks of clarification 8, which show the classes no still holds: tl-001's start at tick 4 (dim goal ring, contact
  frame) and tl-063's start in the step 4 → 5 at frame 9 of 18 (unwalked tiles, dim goal ring, contact frame). A class
  with a smaller mask is printed as skipped, and a class skipped in every scene that holds it fails the test. Pixels
  where two classes overlap count for neither.
- **SC-R03G2005-003**: Over the 200 curriculum scenes at their focus ticks and every tick 0 … H of the five still
  levels, 100 % of coded vertices decode to their piece, 100 % of echo vertices to their tick (also `r03-g20-wide`'s
  121), and 100 % of the door, slat, sector, use, tile, goal and verdict states equal the rules' (at the targets: 83 of
  225 doors open, 265 of 760 sectors open, 868 of 868 tiles walked, 100 goals lit, 236 escape rings; at the starts: 105
  of 225, 377 of 760, 533 of 868, 0 goals although 24 travelers stand on the exit, 0 rings, 86 contact frames; C).
- **SC-R03G2005-004**: For every adjacent tick pair of the 100 target runs (1,365 steps, C) at every N in 16 … 20,
  forward frame i and backward frame N − i give bit-equal τ, offsets, rise, pointer shifts and closures; at p = 1 every
  moved vertex of the traveler, sentinels, rail and pointers equals the upper snapshot's within 1e-12; in 209 of 209
  gate passages whose door closes in the next slot (C) the closure is 0 for every p ≤ 0.75; tl-001's step 4 → 5 at N =
  18, frames 9 and 15, is byte-equal in both directions on iOS 27.2.
- **SC-R03G2005-005**: In 5 of 5 tier-0 still scenes at 1,024 × 1,024 px (amended 2026-12-27, P1: 512 px before; there
  the gain is printed and not judged) the glow raises the mean linear luminance of the 4-px band outside the glowing
  silhouettes by at least 0.02 (the bound of the sibling looks, S; 0.0400 … 0.0602 predicted at 512 px, C); backdrop
  pixels farther than 16 px from every part stay below 5 % luminance; at tier 3 the band changes by less than 0.005; in
  the twin every glowing class at rest lies in 0.55 … 0.96 over 5 palettes, the full variety ranges and a beat period,
  and every capped class stays at or below its cap; over the bed a bright slat is at least 1.76 times a dark one, and
  the traveler behind a pane at least 3 times the pane over the bed.
- **SC-R03G2005-006**: At 128 × 128 px, over one beat period (263 frames) at rest on tl-015's target at tick 2, and over
  180 frames of opposite steps at N = 16 with 6 resting frames between them, once on tl-015's target between ticks 2 and
  3 and once on tl-019's target between ticks 1 and 2, no 8 × 8 region shows more than 3 flashes in any 60-frame window
  (WCAG 2.x general flash threshold) by the shared counter; in each series of steps the largest region change is printed
  and at least 0.1 (0.4654 and 0.4566 predicted, C), so the counter had something to count; the same two series without
  a rest are counted and printed as a control (4 flashes predicted, C) and not judged; Reduce Flashing halves the glow
  and runs the flash limit; with Reduce Motion two frames at different indices are byte-equal and a tick cuts.
- **SC-R03G2005-007**: The look-table digest is equal on the host and iOS 27.2; the tier count is 4 and equals
  `LabyrinthSceneDetail.table.count`; at least 12 invalid looks are refused with `r3-g20.look`, each naming its field; a
  forced shader failure draws the flat fallback; 0 leaked GPU objects; 0 changes to the play fingerprint; the five
  R03-G20-04 scene digests are unchanged; each of the 3 counterexamples is caught by a named test.
- **SC-R03G2005-008**: Five lit stills are stored with `SHA256SUMS` on iOS 27.2 and looked at one by one; the drawn
  checks of clarification 8 show the classes they hold (brass and nocturne palettes, red frame, dim goal under a
  traveler, moving pane). The lift passes its tests, grows the API baseline by exactly its contract's 5 lines and the
  window share (A21), leaves
  Pendulum Timeglass's look digest unchanged and passes the reference regression in two chunks. CI group e stays within
  459 s. GPU cost is measured on devices only.

## Model predictions

All (C), from the drafting script over the committed resource; proposals of the look, not measurements. Normals: 256
directions; views: the authored camera, front, side and top.

- **Glowing classes at rest**: open lintel 0.5624 … 0.9324 (openLevel fits 0.724 … 0.761); traveler 0.7121 … 0.9430;
  present path echo 0.7791 … 0.9010; goal ring lit 0.8382 … 0.9100; escape ring 0.7075 … 0.9500. At half presence each
  of the two echoes of a step lies in 0.4409 … 0.5755, the trail pulse at past weight 0.5 included. Ember's lintel has a
  peak channel of 1.47 … 2.43 before the shared fit, so its orange is lightened toward yellow-white at full level; its
  luminance holds.
- **Capped classes, top face / front face at the authored view** (backdrop centres 0.0124 … 0.0251): bed 0.0380 /
  0.0598; tile 0.0822 / 0.2188; walked tile 0.1564 … 0.1736 / 0.25; goal dim 0.1869 … 0.2306 / 0.25; rail 0.0454 …
  0.0821 (top face, all three sentinel colours); brass 0.0415 / 0.2461; steel 0.0465 / 0.25; body 0.0612 … 0.0680 /
  0.25; contact 0.2359 / 0.25; glyphs 0.1438 … 0.25. Open sector 0.0921 … 0.1702, in use 0.1426 … 0.25; closed sector
  0.0270, in use 0.0432; with the closed cap 0.25 · closedShade the open one is at every normal at least 1.13 times the
  closed one, 1.19 in use, and 1.026 at the trough of the door pulse.
- **Ghosts, top face**: path at weight 1 0.1678 … 0.2463, at the floor 0.0715 … 0.0992; sweeps 0.0600 … 0.1267 and
  0.0359 … 0.0585. The weights at trailOpacity 0.85, 1 and 1.15: age 0 0.9025, 1, 1; age 3 0.6230, 0.6712, 0.7193; age 6
  0.4191, 0.4312, 0.4434; 0.35 from age 8.
- **Panes** at opacity 0.55, front and side faces, over the film shares of all tiers: over the bed 0.0439 … 0.1085; a
  bright slat 1.768 … 1.846 times a dark one; the traveler behind a pane 0.2801 … 0.4454, at least 4.09 times the pane
  over the bed.
- **Closure**: with doorHold 0.75 the first moving frame is 11, 12, 13, 13 and 14 of N = 16 … 20; the largest change
  between two frames is 0.303 (N = 16). At N = 18: frame 9 p = 0.5, closure change 0; frame 15 p = 0.9330, change
  0.7321.
- **Flashes**: a door changes at most once per step of at least 16 frames, so at most 4 times in 60 frames: 2 flashes
  from doors alone (E). The traveler and its present echo add swings: of the 1,365 target steps played to and fro at N =
  16, 120 reach 4 flashes in a 60-frame window without a rest, and 57, 2, 0 and 0 with 2, 4, 6 and 8 resting frames;
  none passes 4 (C, a software raster). Played forward without a rest at N = 16, no
  target run shows more than 2 flashes in a window (C). Start patterns were not searched.
- **Runs**: 1,365 steps over the 100 levels; the target runs move the traveler in 768 of them; 225 gate passages, 209 of
  them through a door that is closed again in the next slot. Loops of 2, 3, 4 and 5 slots in 36, 36, 15 and 13 levels.
- **Still levels** (palette; doorGlow, trailOpacity, sweepPace; N): tl-001 aurora (0.9492, 0.9625, 1.0934; 16), tl-021
  verdigris (1.0842, 1.1133, 0.9900; 18), tl-041 verdigris (1.1043, 1.0385, 0.9382; 19), tl-061 ember (1.1527, 0.8509,
  1.0517; 17), tl-081 aurora (1.1850, 0.8814, 0.9530; 19).
- **Predicted since by the plan's model** (research D6, D9 … D11): pixel areas of the classes, the glow band's gain,
  flashes, the uniform counts and the look digest. The simulator run measures them; a prediction is never evidence.

## Lessons applied up front

From the executed looks and the analyze amendments of R03-G17-05 and R03-G19-05:

- **Contract details those gates corrected.** The governor's budget is in seconds (default 1/60). `programSource` does
  not throw; an unknown class leads to the flat fallback. A coding failure is kept per part and its uniform is written
  in that part's own draw, never for the kind. Constants the GLSL writer needs are public, because it lives in another
  module, and are not encoded. Reduce Flashing halves the glow and adds the limiter; the beat runs on. A cap may be
  reached, never passed: no test asks for "below its cap". Digests of floating-point meshes are compared in debug builds
  only. `Package.swift` is edited in two steps (scene, then experience), each with its files.
- **Probes print every promised field**: `PROBE tl-look-digest <hex>`; `PROBE lit-still <id> <runtime> sha256=<hex>`;
  `PROBE lit-order <id> <class> <mean> <pixels>` or `skipped`; `PROBE glow-band <id> <gain>`; `PROBE glow-range <class>
  <palette> <min> <max>`; `PROBE flash <sequence> <max> <largest change>`; `PROBE codes <scenes> <vertices>
  <mismatches>`; `PROBE echo-band …`; `PROBE reversible <pairs> <mismatches> naive=<count>`; `PROBE passages <count>
  <early>`; `PROBE classes <setting> <class> <count>`; `PROBE uniform-vectors <program> <count>`. The probe suite never
  fails; the tests assert.
- **Reasons that cannot fire are listed, each with its owning test**: codes and `VertexCode` "scale", "code", "total" on
  any curriculum scene (largest codes 32 below 64 and 8 below 16; the codes sweep); the refusal of an amplitude sum
  above 0.4, because the two field maxima 0.3 and 0.1 only reach it (`invalidLooksAreRefused`); `ghostFade` refusals,
  `Palette`,
  `RadialGradient`, `LitLight` and `GlowSetting` refusals of the standard table (the table test); the variety refusal of
  a stored entry and N below 16 (18 ÷ 1.1 rounds to 16; the variety sweep); the effect quota at 2,048 × 2,732 px (the
  quota test).
- **Quality tiers declared with the look.** The adapter that a later gate adds must declare four `qualityTiers`; that
  gate adds the test against this table.
- **Scene pins stay.** Nothing here edits `TimeLockLabyrinthScene.swift` or `TimeLockLabyrinthSceneCompiler.swift`.
- **Simulator route.** Package tests on iOS 27.2 run from a `git archive` export outside the Documents folder; built
  once, then tested in runs under 540 s. Run-check argvs are argument lists with relative paths; the still write switch
  lives in the shell environment.
- **Short tests and no clock assertion on CI.**

## Replay, invalid actions, UI and limits

- **Replay**: a replay (R03-G20-02, `TimeLockLabyrinthReplay`) gives a pattern set per toggle; each frame is compiled by
  the cache and drawn with the same look, the beat of its frame index and the blend of its frame, so it looks the same
  on every run and plays backward through the mirrored frames. Tested: the witnesses of the five still levels end on
  their stills' look, and the blend over all steps of the 100 target runs; the rest is bounded by arithmetic, because
  the look is a pure function of records, look, τ and beat. The visual replay golden (seed `3580540ea92d`) is
  R03-G20-09's.
- **Invalid action**: refused by the rule kernel (`ActionRejected`, TimeLockLabyrinthPlay.swift); the picture shows the
  unchanged state. A tick outside the run or a pattern set that is no board is refused by the scene compiler
  (`r3-g20.scene`), an invalid look with `r3-g20.look`, both before any GL call.
- **UI**: no controls. The step request, frame index, Reduce Motion and Reduce Flashing come from the presenter
  (R03-G20-06/07) and are inputs here.
- **Limits**: glow intensity ≤ 1.5; beat period 60 … 720 frames and steps 0 or 16 … 60 frames, both before the pace;
  pulse plus rhythm ≤ 0.4; 6 doors and dials of 8 slots, 3 sentinels, 484 echoes, 7 rings, 33 codes per part; four
  tiers.
- **Accessibility**: §State cues; Reduce Motion cuts and holds the beat; Reduce Flashing halves the glow. The warning
  red appears only on the square frame. Touch, focus and spoken descriptions are R03-G20-06/07's; all system
  accessibility audits wait for device testing.
- **GL-still acceptance, originality and content**: the stored PNGs are read back from the GL framebuffer after the
  final pass (backdrop, parts, panes, tier-0 glow), never mock-ups. Shaders and look are written in code over the shared
  library; no asset, texture, font or third-party shader; no generated or purchased art; no network, purchase, tracking
  or advertising code.

## Counterexamples (real cases the look must catch)

1. **A door that shuts on the traveler.** At tl-001's target `010` (loop 3, gate on the exit) the traveler enters the
   exit in the step 4 → 5: slot 1 is open, and tick 5's slot 2 is closed. A door cross-faded over the step is half shut
   at p = 0.5, while the traveler is still half a cell away: the picture says "blocked" in the one step that solves the
   level. The same holds in 209 of the 225 gate passages of the target runs (C). The door follows doorHold: open until p
   = 0.75, closed at p = 1.
2. **A goal that celebrates a caught run.** At tl-001's start `111` the traveler reaches the exit at tick 3 and sentinel
   0 steps onto it at tick 4: `caught:4:0`. A goal ring lit by "the traveler stands on the exit" would glow under a red
   frame. It does so in 24 of the 100 starts (C). The goal reads the verdict record first.
3. **Two bodies that never meet.** At tl-063's start `0001|0100|0001` the traveler goes 13 → 12 while sentinel 1 goes 12
   → 13 between ticks 4 and 5. A look that cross-fades or snaps the bodies shows no meeting under the red frame; the
   glide brings both to the midpoint at p = 0.5, and the frames there are byte-equal in both directions.

## Impossible states

A tier outside 0 … 3; a glow intensity above 1.5; a step of 1 … 15 frames; τ outside [a, a + 1]; a blend between ticks
that are not adjacent or of two pattern sets; a forward and a mirrored frame that differ; a waiting traveler that moves;
a door that moves before doorHold or shows a third state at rest; a pane in an open gate at rest; a lit lintel on a
closed gate at rest; a bright slat or lit sector whose slot is closed; two glowing echoes at rest; a glowing sweep,
sentinel, pane or contact frame; a goal ring lit in a caught or stranded run or before the traveler reaches it; warning
red elsewhere than the contact frame; an echo below ghostFloor's weight; a code past its part's runs; a lit frame that
changes the play fingerprint or a scene digest; a look digest that differs between platforms; a GPU object kept after
release.

## Rejection as a duplicate

This feature is rejected if it duplicates a shared piece of §Reuse, the R03-G20-04 scene compiler, cache or flat
drawing, or a lit look under a new name; if it defines its own blend, cull, sort, easing or ghost fade; or if it puts a
piece a second game copies into the Time-Lock Labyrinth targets. What it shares with Pendulum Timeglass is named: the
tick blend and the fading echo stack come from the family. Its own are the gate light and door pulse, the barred panes
that roll up after the traveler has passed, the walked stones, the upright time over a floor plan and the goal that
reads the verdict. Not Photon Orchard's hue sweeps, not Wavefront Weaver's field, not Color Vaults' pools.

## Exit gates

- Precondition: R03-G20-04 recorded, and the three pieces of §Reuse's second table in the API baseline.
- Specify, clarify, plan, checklist, tasks, analyze, implement and converge run with their skills; converge repeats
  until nothing is appended.
- Run-checks (exact argvs in the plan), among them: `probe`, `host-look` and `host-look-a2` (two agreeing runs before
  the digest is pinned), `host-look-pin`, `host-look-all` (with the scene suites; the five scene digests unchanged),
  `sim-build-27-x`, `sim-27-look-x` (parity, digest, uniform vectors), `sim-27-safety-x` (flashes, fallback, leaks),
  `stills-27-x` (stills and drawn checks), `stills-copied-27`, `stills-sums-27`, `ci-mirror-e`, `documented-decls`,
  `type-check-scan`, `docs`, `script-tests-a` … `-c`, `catalog` last; for the lift its tests, `api`, `documented-api`,
  Pendulum Timeglass's look and still suites, `reference-1` and `reference-2-x`.
- X-R03-G20 owns every iOS 26.5 run: parity, digest, the `ios26` stills and the comparison within 2/255 per channel.
- Evidence types: exact command exits through `migration_ledger.py run-check`, the pinned look digest, the independent
  model re-measured by the probe, simulator xcresults and GL stills with SHA-256. Nothing here is a device measurement.
- The gate is sealed and recorded; README.md and `docs/automatedtesting.md` are updated with the record.

## Files (built 2026-12-27)

`TL` = `Packages/ExperiencesRound03/TimeLockLabyrinth`.

- `TL/Scene/TimeLockLabyrinthLook.swift`: look, palettes, variety, table, digest, refusals.
- `TL/Scene/LabyrinthPartCodes.swift`: codes, band rule, pane split, present, state uniforms.
- `TL/Scene/LabyrinthShading.swift`: the CPU twin of the classes, blend, backdrop and motion.
- `TL/SceneTests/TimeLockLabyrinthLookTests.swift` and `TimeLockLabyrinthLookProbeTests.swift`.
- `TL/Experience/TimeLockLabyrinthShaders.swift` and `TimeLockLabyrinthLitDrawing.swift`.
- `TL/ExperienceTests/TimeLockLabyrinthLookParityTests.swift`, `TimeLockLabyrinthLitStillTests.swift` and
  `TimeLockLabyrinthLitSafetyTests.swift`.
- `docs/apps/time-lock-labyrinth/stills-lit/ios27/`: five PNGs and `SHA256SUMS`.
- By the clarify answer Q1: `Packages/VisualCore/Sources/VisualCoreShaderSource/GhostTrail.swift`,
  `vc/ghosttrail.glsl` in VisualCoreRendering, their tests, the API baseline, the package READMEs and the forwarding
  edits in Pendulum Timeglass's twin and shaders. By A21: `windowShare` in
  `Packages/VisualCore/Sources/VisualCoreParameters/TickBlend.swift` with its tests.
- Edits: `Packages/ExperiencesRound03/Package.swift` (the scene target gains VisualCoreShaderSource,
  VisualCoreEffectsGraph, VisualCoreParameters and VisualCoreDiagnostics; the experience target the same four and
  VisualCoreEffects, iOS only; the scene tests also VisualCoreTestSupport); `.github/workflows/ci.yml` only if group e
  passes 459 s; README.md and `docs/automatedtesting.md`.

## Assumptions

- The flat colour roles of R03-G20-04 stay for the fallback.
- There is no fog pass: the ghosts' fade toward the night plays the "depth-layer fog" of the round-three recipe.
- The frame budget of the governor is 1/60 s; device thresholds are set in the device campaign.
- A cut (Reduce Motion, a longer jump or a change of the patterns) has nothing that slows a fast back-and-forth, so the
  3-flash limit then rests on the request rate: carried forward to R03-G20-06, whose scrub must leave at least 10 frames
  between two cuts (6 changes, 3 flashes in 60 frames; the rule R03-G19-05 handed to R03-G19-06). Likewise carried
  forward: at least 6 resting frames before a step in the opposite direction, so opposite steps start at least 22 frames
  apart; and a frame index that advances at most 60 times a second, because every count here takes 60 frames as a
  second.
- The design's "snapshot every 120 ticks" is the rules' history bound; the horizon is at most 120, so the look draws the
  whole recorded run and adds no snapshot of its own.
- Stills are simulator evidence only.
