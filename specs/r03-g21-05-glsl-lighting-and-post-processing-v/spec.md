# Feature Specification: R03-G21-05 — Phase Garden: GLSL lighting and post-processing visual signature

**Feature Branch**: `r03-g21-05-glsl-lighting-and-post-processing-v` (spec directory only; work on `main`)

**Created**: 2026-12-26

**Status**: Implemented (2026-12-27); close pending

**Ledger gate**: R03-G21-05 (migration ledger, game feature of experience R03-G21) · FR-R03G2105-###,
SC-R03G2105-###, T-R03G2105-###

**Input**: the archived R03-G21-05 `/speckit-specify` prompt (round3.md line 22780) with the canonical overrides of the
invocation. Product intent: "Bring three time-shifted flowers into bloom at the same instant." Feature contract:
"Implement original GLSL ES shader pipeline, real renderer hero scenes, safe bloom, adaptive visual quality." Hero art:
"overlapping spectral petal states form temporal mandalas; Deterministic timeline buffers, ghost trails, reversible
deformation shaders." Math foundation: "state[k+1]=F(state[k],actions[k]); snapshot every 120 ticks and hash canonical
state." Solver basis: "bounded time-expanded search with cycle memoization." In this game (R03-G21-01, committed) 2 … 4
flowers grow by one phase per tick, one more when the gust loop's slot t mod L blows on them, and bloom at their period
of 3 … 12; a bloom sends pollen along its links, resets the phase to 0 and, unless every flower bloomed, spends one of
the flower's 0 … 6 lone blooms. The run is `synced(T)` when every flower blooms into tick T and the hold passes, else
`wilted(t, f)` or `unsynced`. The scene of R03-G21-04 turns (level, gust loop, tick, tier) into seven part kinds
(`BloomPartKind`, PhaseGardenSceneTypes.swift:18) with integer records.

**Source provenance**: the archived specify prompt (`python3 scripts/planning_index.py prompt --feature R03-G21-05
--stage specify`); the R03-G21 design in `docs/archive/planning/rounds/round3.md` §21 (heading at line 22403; renderer
line "The renderer consumes immutable snapshots and interpolates between previous and current tick"; geometry "motion
trails, reversible shader deformation and ghost snapshots"); `docs/catalog/experience-catalog.json` (R03-G21, line
14228, family "Temporal puzzles", premium); the Phase Garden targets and specs of R03-G21-01 … 04; the sibling looks
R03-G17-05 … R03-G20-05 (specs with their clarify answers and amendments) as the pattern; the shared code read at HEAD
`4336289df`, the commit that ticks the lifts of R03-G17-05 and R03-G19-05 (§Reuse).

**How figures are marked**: **(S)** read from committed source, a record or a spec; **(C)** computed on 2026-12-26 while
drafting by the two read-only scripts of `drafting-model/`, which import the independent models `g2104` (rules) and
`g1905` (shared lighting terms); **(E)** estimate or bound by arithmetic. A constant of the look is a proposal unless it
is marked (S). The gate's own model (`g2105`) re-derives every (C) at plan before a test relies on it.

Canonical overrides:

- **Packaging (ADR-0009, Auto-Creator.md §21).** This feature adds sources to the existing `PhaseGardenScene` and
  `PhaseGardenExperience` targets of `Packages/ExperiencesRound03`. It adds no app target, bundle identifier, XcodeGen
  scheme, store listing, presenter, registration or `project.yml` link: Phase Garden becomes a registered candidate at
  R03-G21-10 and is integrated at X-R03-G21. The experience is premium; entitlement comes from the shared purchase
  controller, and nothing here touches it. The source's price, "no IAP" and per-round device text is ignored. No
  advertising of any kind, no network, no tracking.
- **No new renderer.** Everything is drawn through the existing OpenGL ES → ANGLE → Metal path with the shared
  adapters: the keyed lit part drawing and its lifecycle, the shared GLSL library under `GLSL/vc/`, and the shared
  emissive pass with its flash limit. Nothing in `Vendor/angle` or `External/projectm-ios` is touched.
- **Maximal reuse (CLAUDE.md rule 13).** Every lit piece the earlier looks lifted is used as it is (§Reuse). One
  formula would become a second copy, the held share of a step; FR-012 says who lifts it. Nothing game-specific moves.
- **Shaders only portray truth.** Gameplay truth is the CPU core (R03-G21-01 … 03), serialised apart from the render
  snapshots (R03-G21-04). The look reads the records of one snapshot, or of two snapshots of adjacent ticks during a
  step, plus the level they were compiled from, the curriculum entry's palette and variety and the presenter's frame
  index. It never grows a flower and never decides a bloom, a wilt or a sync; it never writes back. No gameplay value is
  computed in GLSL.
- **Device-only items:** frame time, thermal behaviour, memory and the look on D1–D3, after ImplementationLock-100.
  **Owner-only items:** none.
- **Runtimes.** iOS 27.2 is this gate's simulator pass. Every iOS 26.5 run (parity, digest, stills, the comparison of
  the two runtimes) belongs to X-R03-G21.
- **Prior completions (traceability, the last two):**
  - R03-G21-03 (pass, commit `3e5732f59`): the stored 100-level curriculum `PhaseGardenCurriculum.json` (pg-001 …
    pg-100, five bands of 20, file SHA-256 `5e8d5e20…`, catalog digest `4bc24892…`). Each entry carries its level, its
    `target` loop, the witness edits, a `palette` (PhaseGardenCurriculum.swift:458) and three `variety` values (:460;
    `PhaseGardenCompiler.varietySpec`, PhaseGardenCompiler.swift:1224, scope "r03-g21": petalGlow 0.8 … 1.2, ghostTrail
    0.85 … 1.15, swayPace 0.9 … 1.1). Palettes: meadow 21, lilac 21, amber 21, nightbloom 19, dawn 18 (C). Stored
    extremes 0.8056 … 1.1983, 0.8503 … 1.1485 and 0.9067 … 1.0999 (C). No entry is `certifiedImpossible` (S).
  - R03-G21-04 (implemented; its record is a precondition of this gate): `PhaseGardenSceneCompiler`
    (PhaseGardenSceneCompiler.swift; `focusTick`, `compile`, `camera`, `tickRadius`, `beadHeight`) and `BloomSceneCache`
    build a `BloomSceneSnapshot` with `parts`, `trails`, `flowers`, `verdict`, `readout` and `judgement`. The parts are
    ground, loop, pollen (with links), flower k, trail k, cursor and verdict (when synced or wilted). The bead of tick t
    lies on flower k's spoke at radius 2.40 + 0.40 t and height 0.24 + 0.06 · phase; a petal stands on y 0.86 and is
    0.12 tall when raised and 0.04 when low; the garden lies in the xz plane with y up. The iOS
    `PhaseGardenGeometryDrawing` draws seven flat colour roles. Five scene digests are pinned (debug builds) and five
    flat stills stored under `docs/apps/phase-garden/stills/ios27/`: pg-001, pg-021, pg-041, pg-061 and pg-081 at their
    targets and sync ticks 3, 4, 6, 10 and 8 (S). That spec hands the ghost translucency, the trails' glow, the
    reversible deformation, the emission and the interpolation between ticks to this gate.

## Reuse (shared pieces, never forked)

Committed pieces of recorded gates, read at HEAD `4336289df`; all are used as they are:

| Piece | Where | Use here |
|---|---|---|
| `LitLight`, `LitShading.base`, `specular`, `capLuminance`, `fitted`, `encode`; `vc/lighting.glsl`, `vc/fit.glsl` | VisualCoreShaderSource/LitShading.swift | key, ambient, specular, caps, fit, sRGB |
| `LitShading.lamp`; `vc/lamp.glsl` | LitShading+Lamp.swift | every lamp class |
| `GlassShading.tint`, `colour`; `vc/glass.glsl`, `vc/glassfilm.glsl` | GlassShading.swift | the petals and their spectral film; every mix of two colours |
| `SurfaceShading.ghostFade`, `thinFilm`; `vc/surface.glsl` | SurfaceShading.swift | inside `GhostTrail` and the glass |
| `Palette` (2 … 8 sRGB stops) | VisualCoreParameters/Palette.swift | four flower colours and the pollen light |
| `TravellingWave.gain`; `vc/wave.glsl` | TravellingWave.swift | wind pulse, trail pulse, breathing |
| `RadialGradient`; `vc/radial.glsl`; `RadialBackdropFrame` | VisualCoreParameters/RadialGradient.swift | the backdrop and the night the ghosts fade into |
| `VertexCode.coded`, `uncoded`; `vc/code.glsl` | VisualCoreScenes/VertexCode.swift | codes at scale 64 |
| `VertexCode.triangles(of:codes:scale:)`, `Mesh.subMesh(triangles:)` | VisualCoreScenes/VertexCode+Triangles.swift, MeshSelection.swift | the petals and the corolla as drawn parts; the petals' triangle order |
| `SpokeLayout.point(around:radius:spoke:of:y:)` | VisualCoreScenes/SpokeLayout.swift | the petal and head centres of the draw order |
| `GlowSetting`, `EffectScene.glowWrapped`, `GlowLitScene` | VisualCoreEffectsGraph, VisualCoreEffects | safe bloom and flash limit |
| `LookEncoding`, `LookConstant`, `FieldRangeCheck`, `UniformArrayPadding` | VisualCoreMath, VisualCoreShaderSource | look digest, refusals, uniform arrays |
| `FrameTimeGovernor` | VisualCoreDiagnostics | adaptive quality tier |
| `LitPartDrawing`, `LitProgramSource`, `LitProgramUniforms`, `LitDrawingLifecycle`, `LitPartRenderScene`, `CodedPartCache`, `LitProgramTable` | VisualCoreRendering | the lit drawing, its lifecycle, fallback and coded-copy cache |
| `StillProbe`, `ParityRun`, `ProjectedCoverage`, `FlashCounter` | as in R03-G19-05 | stills, parity, masks, flashes |

Pieces of the sibling gates, adopted here without a change. The first three are committed and in the API baseline, but
their gates are not recorded and the simulator proof of the two R03-G17-05 pieces is open (commit `023c1a8fc`); the
fourth does not exist yet. This gate's implement waits for all four:

| Piece | Owner | Use here |
|---|---|---|
| `LitShading.levelled(_:luminance:)`; `vc/level.glsl` `vc_litLevelled` | R03-G17-05 | every emission: colour ÷ Y(colour) · level |
| `LitPartDrawing.translucentClasses`; `SphereFraming.farToNear(_:eye:)` | R03-G17-05 (contracts/translucent.md) | the glass petals, and their order within and between heads |
| `TickBlend` (`init?(from:to:frame:length:)`, `progress`, `tau`, `restingTick`) | R03-G19-05 (contracts/tick-blend.md) | the reversible motion between two ticks |
| `GhostTrail` (weight, presence, past weight, band rule; its GLSL twin) | R03-G20-05, clarify answer Q1 (contracts/ghost-trail.md) | the beads' weights and ticks, the petals' and the mandala's fade |

**Need on `GhostTrail`.** Its two planned callers read an echo's tick from one world coordinate (z in Pendulum
Timeglass, y in Time-Lock Labyrinth). Here the tick lies on the plan radius √(x² + z²). The band rule must therefore
take a scalar, an origin and a pitch, not a position or an axis. This is handed to the plan of R03-G20-05; if the lift
fixes an axis, this gate changes the contract there in one commit, and never writes a second band rule.

Not used: `TrailLayer` (it decays a frame-feedback image by elapsed time, so a still or a replay would depend on the
frame history; the ghost trail here is the run's own bead stack), `HueWheel` and `vc_hueRotate` (no hue rule in this
game, and a 24-step search per fragment for a colour the film already gives).

## Clarifications

### Session 2026-12-26 (specify; decisions recorded autonomously)

Resolved autonomously (owner rule: no routine questions), recommended option first; rejected alternatives recorded.
Camera, gesture, scrub pace, spoken descriptions, persistence and the presenter belong to R03-G21-06 … 08. Five points
were settled in the clarify session below, as recommended.

- Q1: What is the "present" the look is drawn at, and from which snapshots? → A: a real number τ. At rest it is the
  snapshot's tick s and one snapshot is drawn. A step between adjacent ticks a and b = a + 1, in either direction, is a
  `TickBlend` of N frames: τ = a + p with p = `progress`; a backward frame j is stored as frame N − j, so both
  directions draw the same frames in reverse order, bit for bit. During a step the drawing holds the two snapshots of a
  and b (same level, loop, tier and detail row), both from the R03-G21-04 cache. N = round(transitionFrames ÷ swayPace),
  16 … 20 frames. A jump of more than one tick, an edit of the loop, Reduce Motion or N = 0 cuts to the new snapshot.
  Rejected: elapsed time; a blend that knows its direction (R03-G19-05 showed that its frames differ in the last bits).
- Q2: What moves during a step? → A: only drawn vertices, in the vertex shader, from uniforms the CPU derives from the
  two snapshots: the heights of petals and pips, the corolla's height, the radius of the cursor's ring, and the slot
  pointer, shifted by its centre's turn about the dial's axis (2π p ÷ L clockwise from above, forward through a loop
  wrap; turning the sphere itself would miss the upper mesh by up to 0.1000). Beads, pollen, dial,
  stems, bed and verdict stay as compiled. At p = 1 every moved vertex equals the upper snapshot's within 1e-12.
  Rejected: meshes rebuilt per frame; beads that slide along their trail (a bead is one tick and has one place).
- Q3: In which order does a step show growth and bloom? → A: as the rule does, first growth, then bloom. With
  bloomHold = 0.6, G(p) = clamp(p ÷ bloomHold, 0, 1) and O(p) = clamp((p − bloomHold) ÷ (1 − bloomHold), 0, 1): every
  petal that tick b adds rises with G; in a blooming flower all petals still low rise with G, so the head is full at
  p = 0.6, and then all fall with O while the corolla opens with O. What was true only at tick a (a corolla, its light)
  goes with 1 − G. Settled by clarify Q4.
- Q4: What are the "overlapping spectral petal states"? → A: each raised petal shows one tick of growth. The raised
  petals of a head are the flower's own ghost trail: petal j was born at the tick its phase first passed j since the
  last bloom, which the trail record holds, and it fades with its age τ − birth, the newest brightest. Its film is
  thicker from petal to petal, so a head runs through the spectrum. The petals are glass: near ones overlap far ones,
  and beads, stems and pips stay visible through them. Rejected: a fade by petal number (a gust raises two petals in one
  tick, and 5,760 of the 17,305 raised petals of the 100 starts and targets share their birth with their neighbour, C);
  extra ghost heads at other ticks (up to 121 heads per flower, beyond every budget of R03-G21-04).
- Q5: What is the "temporal mandala"? → A: the trails' tick rings drawn on the bed by its fragment shader: a line per
  tick that passes through every flower's bead of that tick on the spokes and is drawn in by half a tick between them,
  so the lines form a rosette with one leaf per flower. It fades with the distance from τ. It states no rule. Settled
  by clarify Q3.
- Q6: Which parts glow? → A: four classes, each from a record: the bead of the present tick on every trail (presence
  max(0, 1 − |t − τ|)); the petals and the corolla of a common bloom in a run whose verdict record is `synced`; and the
  hold ring once τ has reached T + hold. Everything else is capped at 0.25 or less, below the glow's soft start 0.275. A
  lone bloom opens its corolla without light, because it costs a life. A common bloom in a wilted or unsynced run stays
  dark too: it happens in 2 of the 100 starts and in 7 of the 411 witness loops (the starts among them, C;
  counterexample 2). Rejected: a glowing gust sector, a glowing pollen arc or a glowing red frame.
- Q7: Does the look say which nudge arrived? → A: no. A link's pollen beads brighten, inside their cap, when its source
  bloomed into the shown tick, because the flower record says so. Whether the nudge still found its target open depends
  on the cascade order, which only the readout hash holds. Rejected: a second cascade in the look (a second rule).
- Q8: What does `swayPace` pace? → A: the step length N and the beat period, as `pendulumPace` and `sweepPace` do in the
  siblings. Nothing sways at rest. Rejected: heads that rock by the beat (the picked and the drawn place would differ,
  the play view is touched at R03-G21-06, and a rocking head reads as growth).
- Q9: How does a fragment know its piece? → A: by a coded copy through `VertexCode` at scale 64 with runs in the
  R03-G21-04 merge order and the shared builders' exact vertex counts: the loop (s the sector of slot s, 8 + s its
  badge, 16 a free mark, 17 a locked mark), pollen (2i the arc of link i, 2i + 1 its beads), flower (0 stem, 1 tag, 2
  corolla, 8 + j petal j, 24 + i pip i), cursor (0 ring, 1 pointer) and the synced verdict (0 sync ring, 1 hold ring).
  Ground and trails carry no code: a bead's tick follows from its plan radius by the band rule t = floor((√(x² + z²) −
  2.40) ÷ 0.40 + 0.5); the farthest bead vertex lies 0.4 of a tick from its centre, below 0.5; 0 mismatches over ticks 0
  … 120 and 2 … 4 flowers in single precision (C). Rejected: one part per petal (up to 48 draw calls for the heads
  alone, the family's whole budget) and codes for beads (121 ticks need a scale whose GPU parity is not proved).
- Q10: How is the glass ordered? → A: exactly. A flower is drawn as three parts: plant (stem, tag, pips), corolla and
  petals. The petal parts come last, by `farToNear` of their head centres; inside a head the triangles are kept in the
  petal order `farToNear` gives for the petal centres. Two equal wedges of one ring are mirror images in the vertical
  plane between them, so the farther centre is always behind: 0 errors in 205,200 pairs over 3 … 12 petals and 720
  eye directions (C). Settled by clarify Q1.

### Session 2026-12-26 (clarify)

Decided by the lead under the owner's standing delegation, each as the draft recommended.

- Q1: Are the petals glass, and how are they ordered? → A: translucent at opacity 0.70, exactly ordered: the shared
  `farToNear` over heads and over the petals of a head; the petal part is rebuilt when the order changes. Rejected: no
  order inside a head (wrong by up to 27.7/255 where petals overlap, and it would flicker while the camera orbits);
  opaque petals (overlapping petal states are the hero art).
- Q2: Which verdict rings glow? → A: only the thin hold ring, once reached; the wide sync ring brightens inside its cap,
  so a lit bloom bead stays at least 2.35 times as bright as the ring. Rejected: both rings (the sync ring would be as
  bright as the glyph beads that prove the common bloom); none.
- Q3: Does the bed carry the rosette of tick rings? → A: yes, inside the bed's cap, fading from τ. It is decoration: it
  reads no record, only n and τ. Rejected: plain circles; a plain bed.
- Q4: How does a blooming step run? → A: the ring fills up to p = 0.6 and opens after, in the rule's own order (growth,
  bloom, reset). Rejected: mixing the petals from one phase to the next (counterexample 1); snapping the bloom in at the
  end (no reversible deformation, the hardest change of light).
- Q5: At which ticks are the five stills drawn? → A: pg-001, pg-021 and pg-061 at the sync tick, pg-041 and pg-081 one
  tick before. Rejected: all at the sync tick (every phase is 0 there, so no still would show a raised petal); all one
  tick before (no still of the winning bloom).

## Product meaning

The look is what makes Phase Garden recognisable: a round garden lies in the night, and its rosette of fine lines counts
the ticks outward like rings in a tree. Around a stone dial stand two to four flowers of glass. Every petal that stands
up is one tick of growth; the youngest is the brightest, the older ones fade, and the colours run round the head like
oil on water. The dial shows which flower each slot of the wind loop blows on: a lit sector in the flower's colour with
the flower's glyph on it, or a low grey pebble when the slot is calm; a slow breath of light runs round the windy ones.
Threads of pollen join the heads, and their grains light up when the flower that sends them opens. From each flower a
trail of beads runs outward, past and future of the same run: rising while the flower grows, dropping when it blooms,
the bead of the present bright, the others fading but never gone. Stepping the time does not jump. Petals rise, a flower
that is about to bloom first fills its whole ring, and then it opens: the petals sink and a ring rises around them. If
the others are not ready, that ring stays dark and a life pip is spent. When every flower opens in the same tick and the
garden holds, all heads turn to light at once. That is the moment the game is about, and nothing else in the picture is
allowed to look like it. A wilted flower goes grey, and a red square that never glows marks where. This feature lights
the meshes of R03-G21-04, adds the glass, the ghosts, the bloom light, the reversible steps, the rosette, the backdrop
and the glow, and keeps the picture safe (no flashing) and affordable on every tier. Nothing in the shading changes what
the rules judge.

## User Scenarios & Testing *(mandatory)*

### User Story 1 - A garden of glass flowers in the night (Priority: P1)

The player sees a dark round bed with a fine rosette, a stone dial, stems with glass heads, threads of pollen and trails
of beads, over a palette backdrop that is brightest behind the garden and fades to black at the corners.

**Why this priority**: this is the hero art and the game's identity.

**Independent Test**: draw the five stills through the GL path at tier 0 and measure each class over the pixels where it
is in front; compare the GPU shading with its CPU twin on a parity grid.

**Acceptance Scenarios**:

1. **Given** a compiled scene at tier 0 with pulse and rhythm amplitudes 0, **When** it is drawn lit, **Then** the
   present beads and, at a sync tick, the blooming petals and corollas are each brighter in mean luminance than every
   capped class; raised petals are brighter than low ones, badges brighter than their sectors, gusting sectors brighter
   than calm ones and the bed brighter than the backdrop, over masks of at least 4 pixels; no part is pure black.
2. **Given** a grid of normals, view directions, palettes, ages, codes, states and beats, **When** the GPU shading and
   its CPU twin are evaluated for each class and for the backdrop, **Then** they agree within 2/255 per 8-bit channel.
3. **Given** a head whose near petals cover far petals and a bead, **When** the frame is blended, **Then** each pixel
   equals the twin's `encode(petal) · α + background · (1 − α)`, applied far to near, within 2/255 per channel, and a
   present bead behind one petal is at least twice as luminous as the bed behind the same petal (2.34, C).

### User Story 2 - The whole run as ghost trails and petal ages (Priority: P1)

Every tick of a flower's run is a bead on its spoke; the bead of the present glows, the others fade with their distance
from it but never vanish; the raised petals show the same history on the flower itself.

**Why this priority**: "deterministic timeline buffers, ghost trails" is the signature, and the player plans with it.

**Independent Test**: on the host decode every bead vertex's tick and every petal's birth, derive weight, side and
presence for the start and target loops of every curriculum level, and check them against the records and τ.

**Acceptance Scenarios**:

1. **Given** a trail part, **When** its vertices are decoded, **Then** each vertex's tick by the band rule is the tick
   of the bead it was built for (curriculum, and all 121 ticks of `r03-g21-wide`).
2. **Given** τ and a bead at tick t, **When** its weight is derived, **Then** it is the shared ghost weight, never
   rising with |t − τ| and never below ghostFloor (0.35); its past weight is clamp(τ − t, 0, 1), its presence max(0, 1 −
   |t − τ|), and the presences of the two beads of a step sum to 1.
3. **Given** a flower record of phase q at tick s, **When** the petals' births are derived from its trail record,
   **Then** petals 0 … q − 1 have births that do not fall with j and lie between the last bloom (or tick 0) and s, two
   petals share a birth exactly when one tick raised both, and petals from q on are low.
4. **Given** a present bead at rest, **When** it is shaded in the twin at any palette, variety and beat, **Then** its
   linear luminance lies in 0.55 … 0.96; every bead at presence 0 stays at or below 0.25.

### User Story 3 - Wind, growth, bloom, life and verdict read at a glance, without colour (Priority: P1)

Tall sectors with a glyph blow, low ones are calm; raised petals count the phase; an open corolla is a bloom, and only a
bloom of all flowers in a won run is light; a tall pip is a spent life; rings mark the sync and a square marks the wilt.

**Why this priority**: "bring three time-shifted flowers into bloom at the same instant" is the puzzle.

**Independent Test**: on the host derive every sector, petal, corolla, pip, link, ring and wilt state for the start and
target loops of every level at every tick 0 … H and compare with `PhaseGardenRun.readout` and `physicalJudge`.

**Acceptance Scenarios**:

1. **Given** a loop record, **When** sector states are derived, **Then** sector s carries the colour and the glyph of
   the flower its slot gusts and is grey when the slot is calm; the slot of the step from s to s + 1 is raised by
   slotGain.
2. **Given** a flower record that ends in `c` and a verdict record `synced:…`, **When** it is shaded, **Then** petals
   and corolla carry the bloom light; **when** the record ends in `l`, or the verdict is `wilted:…` or absent, **then**
   the corolla is open and dark and no petal emits.
3. **Given** the verdict record, **When** it is `synced:T+h`, **Then** the sync ring brightens inside its cap once τ
   reaches T and the hold ring glows once τ reaches T + h (h > 0); **when** it is `wilted:t:f`, **then** the frame is
   warning red capped at 0.25 and flower f turns grey from τ = t on; **when** absent, neither rings nor frame are drawn.

### User Story 4 - Reversible motion between ticks and a safe, breathing glow (Priority: P1)

Stepping the time moves everything smoothly to the next tick; stepping back plays the same frames in reverse. The light
breathes, bright parts get a soft halo, and the picture never flashes. Reduce Motion cuts steps and stops the beat;
Reduce Flashing halves the glow.

**Why this priority**: "reversible deformation shaders" is the signature; photosensitive safety is not optional.

**Independent Test**: on the host compute τ and every motion uniform for every adjacent tick pair of the 100 target
runs, forward and backward; on the simulator draw pg-042's step 6 → 7 both ways; animate one beat period and the worst
alternation and count flashes per region.

**Acceptance Scenarios**:

1. **Given** a step of N frames, **When** forward frame i and backward frame N − i are derived, **Then** τ, every petal,
   pip and corolla share, the ring's radius and the pointer's shift are bit-equal, and the two drawn frames are
   byte-equal on one runtime.
2. **Given** a step in which a flower blooms, **When** p = 0.6, **Then** all its petals are fully raised and its new
   corolla is not yet drawn; at p = 1 all are low and the corolla is open; every share is monotone within each of the
   two parts of the step; the drawing at `restingTick` is the resting snapshot itself.
3. **Given** Reduce Motion, **When** the tick changes or frames pass, **Then** the drawing cuts, the beat is held at 0
   and two frames at different frame indices are byte-equal; **given** Reduce Flashing, **then** the glow intensity is
   halved and the shared flash-limit pass runs; in every checked sequence no 8 × 8 region flashes more than 3 times in
   any 60-frame window.

### User Story 5 - Adaptive quality, same picture everywhere, real hero stills (Priority: P2)

On every quality tier the game keeps its identity at a lower cost. The same inputs give the same look everywhere,
drawing never changes the game state, and the project keeps real screenshots of the lit scene from the GL renderer.

**Why this priority**: the same app runs on every supported device; the visual regression (R03-G21-09) depends on it.

**Independent Test**: a look digest pinned on the host and iOS 27.2; one frame per tier; the play fingerprint before
and after drawing; five lit PNGs with their SHA-256.

**Acceptance Scenarios**:

1. **Given** the look table, **When** tiers 0 … 3 are drawn, **Then** tier 0 has full shading, film, pulses and glow;
   tier 3 has no glow, pulse or film, while colours, ghosts, petal ages, glass, rosette, steps and backdrop stay.
2. **Given** the shared governor, **When** frames run over budget or recover, **Then** the drawn tier follows its level
   (shared rule, unchanged); the look table's tier count equals `BloomSceneDetail.table.count` (4), and its digest
   equals the pinned value on the host and iOS 27.2.
3. **Given** the five still settings, **When** the still test runs with the write switch, **Then** five lit PNGs are
   stored with `SHA256SUMS`, and `PhaseGardenPlay.fingerprint` (PhaseGardenPlay.swift:192) is unchanged.

### Edge Cases

- A sync tick: every phase is 0 there, so no petal is raised (0 of 2,255 petals over the 100 targets at their focus
  ticks, C); the heads are low, open and lit. The tick before shows the grown heads.
- The cascade: at pg-042's target `22212` flower 0 reaches 8 of 9 by growth and blooms by a nudge. In the step 6 → 7 its
  last petals rise with G like every other; the step does not show which petal the nudge added (clarification 7).
- A lone bloom: 323 of the 328 blooms of the starts' runs and 139 of the 419 of the targets' runs (C). The corolla opens
  dark, and the next pip rises with O.
- Two of three flowers bloom together (pg-022 at its target `2312`, tick 1): both corollas open, both stay dark.
- A common bloom in a lost run (pg-005's start `120`: `wilted:2:0`, all bloom at tick 4): dark (counterexample 2).
- A flower that blooms in two ticks running: possible only through a nudge, since growth and gust add at most 2 and the
  shortest period is 3. Its corolla closes with 1 − G and opens again with O. It is always a lone bloom: after a common
  bloom every phase is 0 and no flower can reach 3 in one tick. It occurs in no start or target run (C).
- Stamina 0: no pip ring. Lone blooms past the stamina: all pips stand; there is no further pip.
- A wilt: flower f greys from its wilt tick on although the run goes on; the others keep their colour.
- Two flowers and no links (band 0): no pollen part; the rosette has two leaves.
- Hold 0 (42 of 100 levels, C): no hold ring; the bloom light is the only sign of light at the sync.
- The tick ring over the sync or hold ring of its tick: it stands 0.03 higher (S) and is capped, so it stays readable.
- `unsynced` (4 starts, C): no verdict part, focus tick the horizon.
- A `certifiedImpossible` fixture: the judgement text is `impossible`; the look follows the verdict record, which stays
  physical.
- A loop wrap (slot L − 1 to 0): the pointer's centre goes forward by 2π ÷ L, never back; the wind pulse passes without
  a jump.
- A step at the ends: none before tick 0 or after the horizon; a tick outside 0 … H is refused by the scene compiler.
- The longest run (`r03-g21-wide`, horizon 120): 121 beads per trail decode by the band rule; ghostFloor keeps them. Its
  bed has radius 51, so a rosette line is thinner than a pixel in a small view; only lines within ghostLife of τ stand
  out. No curriculum level has more than 16 ticks (S).
- An eye straight above a head: all petal centres are equally far, ties go by index, and no petal covers another.
- One petal of a three-petal head covers a sliver of itself across its concave inner edge (at most 0.033 of a unit deep,
  E); back faces are culled, so the sliver blends one front face twice and stays inside the cap.
- An orbiting camera: the petals' triangle order changes at most 2P times per turn and head; only then is that petal
  part rebuilt.
- The two snapshots of a step disagree in level, loop, tier or detail row, or their ticks are not adjacent: the drawing
  cuts to the tick the step was asked to end on.
- A zero-length normal must not produce NaN; the shared base terms guard it. The rosette is 0 inside radius 2.40 − 0.20,
  so its angle is never taken at the centre.
- A view-size change, context loss or memory warning rebuilds or releases programs, GPU buffers and glow targets;
  nothing partial is drawn. The glow graph above its memory quota at a very large view: the shared effect renderer
  passes the scene through without glow and records the error.
- A shader compile failure: the drawing falls back to the flat `PhaseGardenGeometryDrawing` (opaque petals, no motion
  between ticks) and records the reason.
- The codes of a part cannot be built: that part is drawn whole and opaque with `VertexCode.uncoded` and its state
  uniform set to "none", so every vertex takes the part's non-emitting case (a calm dial, an arc, a stem, the cursor's
  ring, a sync ring ahead) and no motion rule applies; the reason is recorded; every other part still draws lit.
- A level outside the curriculum: palette nightbloom and variety 1, 1, 1. A variety value outside its range: neutral
  values are drawn and the throwing initialiser names the refusal (`r3-g21.look`, "variety.<name>").

## Requirements *(mandatory)*

### Functional Requirements

- **FR-R03G2105-001**: The parts MUST be lit with one directional key light, a hemisphere ambient term and a specular
  highlight, in linear light, in GLSL ES 3.00 programs of the experience compiled through the shared shader path; the
  base terms, lamps, glass, film, fade, wave, levelled emission and codes MUST be the shared functions of §Reuse with
  their shared GLSL twins (no game copy).
- **FR-R03G2105-002**: Each curriculum palette (dawn, meadow, lilac, amber, nightbloom) MUST be one shared `Palette` of
  five sRGB stops: the colours of flowers 0, 1, 2 and 3 and the pollen light; and one shared `RadialGradient` backdrop
  with every channel at most 0.05, centred on the projection of the scene's bounds centre. The palette comes from the
  curriculum entry (nightbloom outside it). Colour is never the only signal of an identity or a state (§State cues).
- **FR-R03G2105-003**: The garden MUST be shaded in fixed capped classes: the bed with its rosette (cap 0.07), gusting
  sectors in their flower's colour, calm sectors as grey pebble, badges and tags as glyph lamps, free marks and the
  cursor frosted, locked marks steel, arcs, pollen beads, stems and pips (cap 0.25). The rosette MUST pass through every
  bead's place on the spokes, fade with the shared ghost weight of its tick distance to τ, and MUST NOT read a record.
- **FR-R03G2105-004**: Every trail bead MUST take the shared ghost weight from its tick distance to τ, a tint by its
  past weight, a fade toward the palette's night and the cap 0.25; beads on the past side MUST be modulated by the trail
  pulse; the bead at presence p > 0 MUST add its flower's colour levelled to presentLevel · p · breathing.
- **FR-R03G2105-005**: Petals MUST be a translucent class of spectral glass: film thickness by petal index, a share by
  the petal's age from its birth tick (never below petalFloor) when raised and budShade when low, cap 0.25, opacity
  petalAlpha; drawn after every opaque part, far to near between heads and within a head (clarification 10). Births MUST
  come from the trail records.
- **FR-R03G2105-006**: The bloom light MUST be given to petals and corolla only when the flower record says `c` and the
  verdict record `synced:…`; it MUST replace their colour by the flower's colour levelled to bloomLevel · petalGlow ·
  breathing and raise the petals' opacity to 1 by the same weight. The hold ring MUST glow at holdLevel only from τ =
  T + hold on. The sync ring, lone corollas and the wilt frame MUST NOT emit; the frame MUST be the only red part; the
  wilting flower MUST turn grey from its wilt tick on.
- **FR-R03G2105-007**: Steps MUST follow clarifications 1 … 3 through the shared `TickBlend`: τ from (a, frame, N) only,
  N = round(transitionFrames ÷ swayPace) at least 16 or 0 (cut), only between adjacent ticks of one level, loop, tier
  and detail row; growth MUST be complete before a bloom opens; the vertex shader MUST move only petals, pips, corolla
  and cursor, by uniforms; CPU meshes and records are never changed.
- **FR-R03G2105-008**: Every state (τ, presence, past weight, births, petal, pip and corolla shares, bloom light, grey
  weight, slot in use, released links, reached rings, verdict kind) MUST be derived on the CPU from the records of the
  drawn snapshots, the level they were compiled from, the curriculum entry and the frame index, and MUST reach the
  shader as uniforms; vertices MUST carry the codes of clarification 9, and bead ticks MUST come from the band rule.
- **FR-R03G2105-009**: The shading and the vertex motion MUST have a CPU twin evaluated from the same look settings; GPU
  and twin MUST agree within 2/255 per 8-bit channel on a parity grid for every class, the petals' blend and the
  backdrop, and moved vertices MUST project within 0.5 px of the twin's, on iOS 27.2 here and on iOS 26.5 at X-R03-G21.
- **FR-R03G2105-010**: The frame MUST pass through the shared emissive pass configured from the tier's `GlowSetting`
  with its Reduce Flashing rule; no other post-processing is added. The beat MUST be the frame index modulo
  round(beatPeriod ÷ swayPace) frames, never wall-clock time. No region may flash more than 3 times a second. A look
  table MUST define tiers 0 … 3 (film, pulse and glow per tier; everything else the same on every tier), the tier MUST
  come from the shared `FrameTimeGovernor`, and the table MUST have a SHA-256 digest of its canonical encoding, pinned
  in tests and equal on the host and iOS 27.2 (iOS 26.5 at X-R03-G21).
- **FR-R03G2105-011**: Drawing MUST NOT change the play state and MUST NOT feed back into the rules. GPU objects MUST
  belong to the GL context that made them, be rebuilt after a context loss or resize and released on a memory warning,
  with none leaked; a shader build failure MUST fall back to the flat drawing of R03-G21-04 and record the reason.
  Invalid look settings (non-finite values; a field outside its range; filmMin not below filmMax; budShade not below
  petalFloor; pulse plus rhythm above 0.4 (a guard the field ranges already keep out of reach); a beat period outside 60
  … 720; a transition of 1 … 15 frames; bloomHold outside 0.4 … 0.8; a backdrop channel above 0.05; a glow soft start
  not above 0.25; a tier outside 0 … 3; a variety value outside its range; codes that cannot be built) MUST be refused
  with reason code `r3-g21.look`, the first failure in the refusal order of contracts/look.md §Refusals named. Five lit
  stills MUST be drawn off screen through the GL path and stored as PNG evidence with `SHA256SUMS`.
- **FR-R03G2105-012**: A piece that a second game copies MUST go to VisualCore with a CPU twin where it has GLSL, `///`
  docs, tests, an API baseline update and the seven-step reference regression, and only with two real callers. Adopted
  without a change: the four pieces of §Reuse's second table. One candidate: the held share clamp((p − hold) ÷ (1 −
  hold), 0, 1) of a step, which R03-G20-05 plans for its doors (`doorHold`) and this gate for its blooms (O above). The
  later of the two gates to implement lifts it beside `TickBlend`, and the earlier one forwards bit for bit. The plan's
  copy check compares this look with every round-three look before implement.

### State cues (no state by colour alone)

| State | Cue without colour | Light |
|---|---|---|
| Slot gusts or is calm | tall sector with a glyph, or low and bare | flower colour or grey |
| Slot free or locked | sphere or cube mark | frosted or steel |
| Slot in use | pointer sphere | sector raised by slotGain |
| Flower identity | glyph circle, triangle, square, diamond on tag, badge and common-bloom bead | its colour |
| Phase | number of raised petals | newest petal brightest |
| Flower opened into this tick | corolla present | — |
| All opened, or this one alone | flat glyph bead or box bead | only the winning bloom is light |
| Life spent or left | tall or low pip | dark or frosted |
| Pollen link and its nudge | arc; number of beads near the target | beads brighter after a release |
| Past, present, future tick | inside, on or outside the cursor's ring | only the present bead glows |
| Sync and hold | wide ring and thin ring | sync ring brighter when reached; hold ring glows |
| Wilt | one square frame on a box bead | red and dim; the flower grey |

### Input schema (proposal)

`BloomLook` per tier: `tier` (0 … 3); the shared `LitLight`; `bedAlbedo`, `steelAlbedo` (0 … 1); `bedCore`, `calmCore`,
`gustCore`, `dimLevel`, `steelCore`, `arcCore`, `nudgeCore`, `stemCore`, `spentCore`, `petalCore`, `corollaCore`,
`syncCore`, `trailCore` (0 … 1); `mandalaShare` (0 … 0.5), `scallop` (0 … 1 tick), `lineSharp` (1 … 16); `slotGain` (1
… 2), `releaseGain`, `syncGain` (1 … 3); `arcTint`, `petalTint`, `ashShare`, `pastTint`, `futureTint` (0 … 1);
`petalFloor` (0.1 … 0.9), `budShade` (0 … 0.8, below petalFloor), `petalAlpha` (0.3 … 1); `trailShare` (0 … 1);
`ghostLife` (1 … 24 ticks); `ghostCurve` (0.5 … 4); `ghostFloor` (0.1 … 0.8); `presentLevel`, `bloomLevel`, `holdLevel`
(0 … 1.5); `filmMin`, `filmMax` (nm, 100 … 1,000, min < max); `filmIndex` (1.2 … 2.0); `filmShare` (0 … 1);
`pulseLength` (0.05 … 1 of the run); `pulseAmplitude` (0 … 0.3); `rhythmAmplitude` (0 … 0.1); `beatPeriod` (60 … 720
frames); `transitionFrames` (0 or 16 … 60); `bloomHold` (0.4 … 0.8); five palettes and five backdrops; the shared glow
setting or nil. Drawing inputs, not look fields: one snapshot, or two of adjacent ticks with a `TickBlend`; the level;
the palette name and three variety values; the frame index; the eye; Reduce Motion and Reduce Flashing.

Constants of the twin (one owner, read by the GLSL): frosted (0.90, 0.92, 0.95), steel (0.78, 0.80, 0.85), slate (0.10,
0.11, 0.13) and red (1.0, 0.20, 0.15), all as in R03-G19-05 (S); pebble (0.26, 0.27, 0.28), sap (0.34, 0.52, 0.26), ash
(0.42, 0.40, 0.38); lamp albedo 0.30, cap 0.25, bed cap 0.07, glass rim power 2.5 and intensity 0.35, film edge power 0,
glow threshold 0.55. Read from the scene compiler and not encoded: tick origin 2.40, tick pitch 0.40, head radius 1.60,
petal base 0.86, petal heights 0.12 and 0.04, pip base 0.10, pip heights 0.10 and 0.04 (S).

Values: the shared light of the earlier looks (key (0.35, −0.45, 0.82) normalised, intensity 0.9, sky (0.10,
0.11, 0.14), ground (0.03, 0.03, 0.04), specular 48 / 0.35; S). bedAlbedo 0.25, steelAlbedo 0.40; bedCore 0.33, calmCore
0.10, gustCore 0.10, dimLevel 0.5, steelCore 0.03, arcCore 0.25, nudgeCore 0.12, stemCore 0.22, spentCore 0.10,
petalCore 0.10, corollaCore 0.20, syncCore 0.10, trailCore 0.30; mandalaShare 0.10, scallop 0.5, lineSharp 4; slotGain
1.6, releaseGain 1.8, syncGain 1.8; arcTint 0.35, petalTint 0.65, ashShare 0.8, pastTint 0.35, futureTint 0.35;
petalFloor 0.55, budShade 0.30, petalAlpha 0.70; trailShare 0.8; ghostLife 8, ghostCurve 1.5, ghostFloor 0.35;
presentLevel 0.62, bloomLevel 0.74, holdLevel 0.66; film 240 … 480 nm at index 1.45; pulseLength 0.5; beat period 240
frames; transitionFrames 18; bloomHold 0.6. Backdrop inners dawn (0.034, 0.018, 0.018), meadow (0.010, 0.026, 0.012),
lilac (0.022, 0.014, 0.034), amber (0.034, 0.022, 0.008), nightbloom (0.006, 0.012, 0.034); outer (0.002, 0.002, 0.004),
radius 1, falloff 1.5.

| Palette | Flower 0 | Flower 1 | Flower 2 | Flower 3 | Pollen light | Linear luminance (C) |
|---|---|---|---|---|---|---|
| dawn | 1.00, 0.62, 0.66 | 1.00, 0.80, 0.52 | 0.56, 0.76, 1.00 | 0.84, 0.70, 1.00 | 1.00, 0.94, 0.78 | 0.486, 0.661, 0.515, 0.536, 0.875 |
| meadow | 0.98, 0.86, 0.40 | 0.96, 0.60, 0.78 | 0.64, 0.80, 1.00 | 0.62, 0.94, 0.78 | 0.96, 1.00, 0.82 | 0.721, 0.463, 0.582, 0.735, 0.955 |
| lilac | 0.80, 0.66, 1.00 | 1.00, 0.68, 0.90 | 0.62, 0.86, 0.96 | 0.98, 0.86, 0.66 | 0.96, 0.92, 1.00 | 0.482, 0.570, 0.647, 0.740, 0.858 |
| amber | 1.00, 0.76, 0.34 | 1.00, 0.56, 0.40 | 0.96, 0.90, 0.62 | 0.66, 0.80, 0.92 | 1.00, 0.92, 0.70 | 0.604, 0.418, 0.782, 0.575, 0.837 |
| nightbloom | 0.56, 0.70, 1.00 | 0.86, 0.62, 1.00 | 0.50, 0.92, 0.88 | 1.00, 0.72, 0.80 | 0.90, 0.96, 1.00 | 0.451, 0.468, 0.691, 0.597, 0.891 |

| Tier | Film share | Pulse amplitude | Rhythm | Glow (threshold, knee, intensity, radius, quality) |
|---|---|---|---|---|
| 0 | 0.40 | 0.20 | 0.05 | 0.55, 0.5, 1.0, 8, half |
| 1 | 0.40 | 0.20 | 0.05 | 0.55, 0.5, 0.9, 6, half |
| 2 | 0.25 | 0.12 | 0.05 | 0.55, 0.5, 0.8, 4, quarter |
| 3 | 0 (none) | 0 (none) | 0.05 | none |

The tier rows are those of R03-G19-05 (S). With the variety applied: bloom light 0.8 … 1.2 times its level; the fading
part of the beads' weight 0.85 … 1.15 times, the weight staying in 0.35 … 1; steps 16 … 20 frames (stored paces give N =
16, 17, 18, 19 and 20 in 5, 32, 31, 22 and 10 levels, C) and beat periods 218 … 267 frames (stored 218 … 265, C).

### Surface classes (proposal)

With base = `LitShading.base`, spec = `LitShading.specular` as a grey, lamp(c, a, k) = `LitShading.lamp`, cap(x, m) =
`LitShading.capLuminance`, tint = `GlassShading.tint`, lev(c, l) = `LitShading.levelled`, night = the backdrop's inner
colour, c_k flower k's stop, light the fifth stop, w(d, f, o) = the shared ghost weight min(1, f + (1 − f) ·
`ghostFade`(d, ghostLife, ghostCurve) · o), and breath = `TravellingWave.gain`(1, 0, pulseLength, rhythmAmplitude, 0,
beat, period):

| Part | Class | Colour before fit and encode |
|---|---|---|
| ground | bed | cap(lamp(tint(slate, light, mandalaShare · line), bedAlbedo, bedCore), 0.07) |
| dial sector, gusting flower k | gust | cap(lamp(c_k, 0.30, gustCore · use · wind), 0.25) |
| dial sector, calm | calm | cap(lamp(pebble, 0.30, calmCore · use), 0.25) |
| badge, tag | glyph | cap(lamp(c_k, 0.30, dimLevel), 0.25) |
| mark, free; cursor ring and pointer | frosted | cap(lamp(frosted, 0.30, dimLevel), 0.25) |
| mark, locked | steel | cap(lamp(steel, steelAlbedo, steelCore), 0.25) |
| pollen arc of a link from k | arc | cap(lamp(tint(slate, c_k, arcTint), 0.30, arcCore), 0.25) |
| pollen beads of that link | nudge, released weight ρ | cap(lamp(light, 0.30, nudgeCore · (1 + (releaseGain − 1) ρ)), 0.25) |
| stem | stem | cap(lamp(sap, 0.30, stemCore), 0.25) |
| pip i | pip, spent share u_i | cap(lamp(tint(frosted, ash, u_i), 0.30, dimLevel + (spentCore − dimLevel) u_i), 0.25) |
| corolla | corolla, bloom light β | tint(cap(lamp(m_k, 0.30, corollaCore), 0.25), lev(c_k, bloomLevel · petalGlow · breath), β) |
| petal j | petal (translucent) | tint(share_j · cap(glass_j, 0.25), lev(c_k, bloomLevel · petalGlow · breath), β), opacity petalAlpha + (1 − petalAlpha) β |
| bead of tick t | past, present, future | cap(tint(night, lamp(h, 0.30, trailCore), w(\|t − τ\|, ghostFloor, ghostTrail) · trailShare · pulse), 0.25) + lev(c_k, presentLevel · presence · breath) |
| sync ring | sync, reached weight y | cap(lamp(light, 0.30, syncCore · (1 + (syncGain − 1) y)), 0.25) |
| hold ring | hold, reached weight h | cap(lamp(light, 0.30, syncCore), 0.25) + lev(light, holdLevel · h) |
| wilt frame | contact | cap(lamp(tint(steel, red, 0.8), 0.30, dimLevel), 0.25) |
| backdrop | backdrop | `RadialGradient.color(at: q)` |

- **Rosette.** With ρ the plan radius, x = (ρ − 2.40) ÷ 0.40 and θ the angle clockwise from −z, x′ = x − scallop · (1 −
  cos(nθ)) ÷ 2 and line = (0.5 + 0.5 cos(2π x′))^lineSharp · w(|x′ − τ|, ghostFloor, 1) for x ≥ −0.5, else 0. On a spoke
  cos(nθ) = 1, so the line of tick t passes through every bead of tick t; at whole ticks it is 1 there and halfway 0
  (C).
- **Dial.** use = 1 + (slotGain − 1) · u_s, u_s the mix by p of "s is the slot of a" and "s is the slot of b"; wind =
  `TravellingWave.gain`(1, pulseAmplitude, 1, 0, s ÷ L, beat, period).
- **Step shares.** At rest at tick s: a petal's height share r_j is 1 for j < phase and 0 else; a pip's u_i is 1 for i <
  lone; the corolla's o is 1 when the record has a bloom code. In a step: r_j = 1 for j < phase_a, G for every other
  petal that b raises or, when the flower blooms into b, for every other petal; in the blooming flower r_j is then
  multiplied by 1 − O. u_i mixes a and b by O. o = max(o_a (1 − G), o_b O); β and ρ mix the same way from the common
  bloom of a synced run and from the source's bloom. y, h and the grey weight A mix a and b by O. Drawn heights are
  0.04 + 0.08 r_j above 0.86 (petals), 0.04 + 0.06 u_i above 0.10 (pips) and 0.06 o above 0.86 (corolla, not drawn at o
  = 0); the shader scales the compiled height of the lower snapshot's vertex, and the corolla comes from whichever
  snapshot holds it.
- **Petals.** m_k = tint(c_k, ash, ashShare · A). glass_j = `GlassShading.colour`(tint(frosted, m_k, petalTint), 0.30,
  base + petalCore ÷ 0.30, spec, film thickness filmMin + (filmMax − filmMin)(j + 0.5) ÷ P, share filmShare · (1 − A)).
  share_j = budShade + (w(max(0, τ − birth_j), petalFloor, 1) − budShade) · r_j; birth_j comes from the trail record of
  a, and is b for a petal that rises in the step. The factor follows the cap: inside it the film would fill every petal
  up to the cap, and age would vanish (the lesson of Time-Lock Labyrinth's slats).
- **Beads.** h = tint(tint(c_k, frosted, futureTint), tint(c_k, light, pastTint), past), past = clamp(τ − t, 0, 1);
  pulse = `TravellingWave.gain`(1, pulseAmplitude · past, pulseLength, 0, t ÷ H, beat, period).
- Every class is then `LitShading.fitted` and `LitShading.encode`; a petal is multiplied by its opacity after the encode
  (contracts/translucent.md of R03-G17-05). A petal adds no light: a composite is at most as luminous as the larger of
  petal and background (S). At β = 1 its opacity is 1, so the bloom light is not thinned by the night behind it.

**Glow table.** At rest every glowing class lies in 0.55 … 0.96, every other one at or below its cap:

| Class | Lit when | Luminance at rest (C) | Cap when unlit |
|---|---|---|---|
| present bead | its tick is τ | 0.7281 … 0.9010 | 0.25 |
| petals of the winning bloom | record `c`, verdict `synced` | 0.5624 … 0.9324 | 0.25 |
| corolla of the winning bloom | record `c`, verdict `synced` | 0.5624 … 0.9324 | 0.25 |
| hold ring | τ ≥ T + hold, hold > 0 | 0.7517 … 0.9100 | 0.25 |
| bed | never | — | 0.07 |
| every other class | never | — | 0.25 |

**Class luminance order** (pulse and rhythm 0, before the glow): the glowing classes above every capped one; then badge
above its sector, gusting above calm sector at the same normal and use (equal only where both reach the cap, 220 of
10,300 checked pairs, M), a raised petal of any age above a low petal at the same normal and film, a left pip above a
spent one, the reached sync ring above the unreached one; everything above the backdrop centre. The glowing classes have
no order among themselves; they are told by shape and place.

**Draw order.** Backdrop (depth writes off); opaque parts in the order ground, loop, pollen, plants, corollas, trails,
cursor, verdict (depth tested, so the order changes overdraw only); then the petal parts, translucent, far to near.
Blending is the shared class's: premultiplied, depth test on, depth writes off, back faces culled.

**Canonical encoding (proposal).** Line "pg-look 1"; the constants line (`LookEncoding.constantsLine`: frosted, steel,
slate, red, pebble, sap, ash, lamp albedo, cap, bed cap, rim power, rim intensity, film edge power, glow threshold);
then per tier the fields in the order of the input schema with `LitLight.encodingFields` after the tier, the five
palettes' stops and backdrops in the order dawn, meadow, lilac, amber, nightbloom (the order of `varietySpec`), and
`GlowSetting.encodingFields`. Every line ends in LF. The digest is the SHA-256 of the text.

### Nonfunctional guardrails

- Determinism: no time, randomness, seed or noise; the only clocks are the step's frame (`TickBlend`) and the beat, both
  counted in presenter frames; equal inputs give equal pixels on one runtime and within 2/255 across runtimes; mirrored
  frames are byte-equal on one runtime.
- Cost: states O(parts + records) per snapshot; coded copies O(vertices) per changed part, kept by `CodedPartCache`; a
  frame of a step changes uniforms only. The draw calls are at most 13 parts, 8 for the split flowers and the backdrop,
  22 (E), against the family's 48 (S).
- Portability: GLSL ES 3.00 through the shared expansion, no new extension, plain uniforms; at most 32 uniform vectors
  per program by the counting rule of R03-G19-05 (without `u_mvp`), asserted per program and printed as `PROBE
  uniform-vectors <program> <count>`; the largest lists are petals with 18 and loop and pollen with 17 each (M). Loop
  bounds are constants (4 flowers, 8 slots, 12 links, 12 petals, 6 pips).
- Memory: beside the R03-G21-04 meshes, coded copies of at most 30,907, 22,683, 17,199 and 12,607 vertices on detail
  rows 0 … 3 at the rules bound (989,024 bytes on row 0 at 32 bytes per vertex; a flower counts three times, because a
  split part keeps its vertices; C); the frame, depth and glow targets as in R03-G19-05 (about 57 MB at 1,290 × 2,796
  px, its arithmetic, S). All released on a memory warning.
- Test time: new host suites at most 30 s of test time; Phase Garden runs in CI group g with Moire Observatory (last
  mirror 149.2 s, `R03-G22-03.ci-mirror-g`, S), re-measured at implement: above 432 s a warning, past 459 s a game moves
  to the next free letter. No soak, no long replay; one beat period (255 frames) and one 60-frame alternation at 128 ×
  128.

### Key Entities

- **BloomLook / BloomLookTable**: the look of one tier; the four tiers and their digest.
- **BloomPalette / BloomVariety**: the five palettes by curriculum name; the entry's three checked values.
- **BloomPresent**: τ at rest or a shared `TickBlend`, with G and O on top.
- **BloomPartCodes**: the coding rules, the split of a flower into plant, corolla and petals, and the petal order.
- **BloomStateUniforms**: every state of FR-008 from one or two snapshots, the petals' births among them.
- **BloomShading (CPU twin)**: the colour of each class, the petals' blend, the backdrop and the moved vertices.
- **PhaseGardenLitDrawing** (iOS): draws the snapshots lit through the glow, or falls back to the flat drawing.

## Success Criteria *(mandatory)*

### Measurable Outcomes

- **SC-R03G2105-001**: GPU shading equals its CPU twin within 2/255 per channel over a 64 × 64 grid for each of the 23
  surface cases (bed, rosette line, gust, calm, glyph, frosted, steel, arc, nudge, stem, pip, dark corolla, lit corolla,
  raised petal, low petal, grey petal, lit petal, past, present and future bead, sync ring, reached hold ring, contact)
  and the backdrop in 5 palettes (28 grids), and for the petals' composite over 8 known backgrounds, one and two petals
  deep; moved vertices project within 0.5 px of the twin's; on iOS 27.2.
- **SC-R03G2105-002**: In 5 of 5 tier-0 still scenes, drawn again at 512 × 512 px with pulse and rhythm 0 and measured
  before the glow over masks of at least 4 px, the class luminance order holds. A class with a smaller mask is printed
  as skipped, and a class skipped in every scene that holds it fails the test. A pixel belongs to the opaque class in
  front there (depth tested, because every part stands over the bed), a petal pixel counts only under exactly one petal,
  and the opaque classes are measured in the frame without the petal parts.
- **SC-R03G2105-003**: Over the 200 curriculum scenes at their focus ticks and every tick 0 … H of the five still
  levels, 100 % of coded vertices decode to their piece, 100 % of bead vertices to their tick (also `r03-g21-wide`'s
  121), and 100 % of the sector, petal, birth, corolla, light, pip, link, ring and wilt states equal the rules' (at the
  targets: 485 of 540 slots gust, 0 of 2,255 petals raised, 280 of 280 corollas open and lit, 91 of 91 links released,
  139 of 139 pips spent; at the starts: 392 of 540, 771 of 2,255, 126 open and 0 lit, 35 of 91, 139 of 139, 96 frames;
  C).
- **SC-R03G2105-004**: For every adjacent tick pair of the 100 target runs (748 steps, 14,235 frame pairs at the stored
  paces, C) and for N in 16 … 20, forward frame i and backward frame N − i give bit-equal τ, shares, radius and shift;
  at p = 1 every moved vertex equals the upper snapshot's within 1e-12; in 419 of 419 blooms (C) all petals are fully
  raised at p = 0.6 and the new corolla's share is 0 for every p ≤ 0.6; pg-042's step 6 → 7 at N = 18, frames 9 and 15,
  is byte-equal in both directions on iOS 27.2.
- **SC-R03G2105-005**: In 5 of 5 tier-0 still scenes the glow raises the mean linear luminance of the 4-px band outside
  the glowing silhouettes by at least 0.02 (the bound of the sibling looks, S), measured at 1,024 × 1,024 px
  (amended before implementation: R03-G19-05's emitters missed at 512 px); backdrop pixels
  farther than 16 px from every part stay below 5 % luminance; at tier 3, at the same sizes, the band changes by less
  than 0.005; in the twin every glowing class at rest lies in 0.55 … 0.96 over 5 palettes, the full variety ranges and a
  beat period, and every capped class stays at or below its cap.
- **SC-R03G2105-006**: Over one beat period at 128 × 128 px of pg-021's target at tick 4 (three lit heads and the
  largest petalGlow of the still levels, 255 frames) and over 60 frames alternating between ticks 2 and 3 of pg-001's
  target at N = 16 (both heads turn to light in that step, and it is the smallest bed of the stills, so the largest
  heads), no 8 × 8 region shows more than 3 flashes in any 60-frame window (WCAG 2.x general flash threshold) by the
  shared counter; the alternation's largest region change is printed and at least 0.1, so the counter had something to
  count (a smaller one is explained in the evidence and the scene enlarged); breathing alone changes luminance by at
  most 0.089 (E), so the beat sequence is expected to count 0; Reduce Flashing runs the flash limit and leaves 0.3 … 0.7
  of the band gain of pg-021 at 512 px (the bounds of the sibling looks, S); with Reduce Motion two frames at different
  indices are byte-equal and a tick cuts.
- **SC-R03G2105-007**: The look-table digest is equal on the host and iOS 27.2; the tier count is 4 and equals
  `BloomSceneDetail.table.count`; at least 12 invalid looks are refused with `r3-g21.look`, each naming its field; a
  forced shader failure draws the flat fallback; 0 leaked GPU objects; 0 changes to the play fingerprint; the five
  R03-G21-04 scene digests are unchanged; each of the 3 counterexamples is caught by a named test.
- **SC-R03G2105-008**: Five lit stills of 256 × 256 px are stored with `SHA256SUMS` on iOS 27.2 and looked at one by
  one; the drawn checks of §GL-still acceptance show the cases they hold. No line is added to the API baseline unless
  this gate makes the lift of FR-012; then the lift passes its tests, grows the baseline by exactly its contract's
  lines, leaves the other caller's look digest unchanged and passes the reference regression in two chunks. CI group g
  stays within 459 s. GPU cost is measured on devices only.

## Model predictions

All (C), from the drafting scripts over the committed resource; proposals of the look, not measurements. Normals: 256
directions; views: the authored camera, front, side and top.

- **Capped classes, top face / front face at the authored view** (backdrop centres 0.0123 … 0.0235): bed 0.0380 /
  0.0598, its rosette line 0.0633 … 0.0674 at full weight and 0.0469 … 0.0483 at the floor; gusting sector 0.0503 …
  0.0944, in use 0.0754 … 0.1413; calm sector 0.0325, in use 0.0487; badges and tags 0.2175 … 0.25; frosted 0.25; steel
  0.0465 / 0.25; arc 0.0588 … 0.0934; pollen beads 0.1179 … 0.1346, released 0.1982 … 0.2263; stem 0.1116; spent pip
  0.0488, left pip 0.25; dark corolla 0.0921 … 0.1726; sync ring 0.1011 … 0.1155, reached 0.1681 … 0.1920; wilt frame
  0.2359. A badge is at least 2.64 times its sector, and 1.50 times when that sector is in use at the pulse's crest.
- **Petals** at film 0.40, all normals and three thicknesses: the newest 0.1356 … 0.25, the oldest 0.0746 … 0.1375, a
  low one 0.0407 … 0.0750; the oldest raised petal is 1.83 times a low one at the same normal and film. A grey petal is
  at most 0.0750. Facing the camera, dawn's flower 0 runs from (119, 141, 146) over (178, 124, 112) and (191, 107, 180)
  to (110, 147, 97) in 8-bit sRGB over a head of 12.
- **Glass** at opacity 0.70: a present bead behind one petal is 2.34 … 3.73 times as luminous as the bed behind it.
  Drawn without an order, two petals would differ by up to 27.7/255 from the right blend (31.6 at opacity 0.60, 21.1 at
  0.80).
- **Trail beads, top face**: weight 1 0.1495 … 0.2176, at the floor 0.0633 … 0.0915. The weights at ghostTrail 0.85, 1
  and 1.15: age 0 0.9025, 1, 1; age 3 0.6230, 0.6712, 0.7193; age 6 0.4191, 0.4312, 0.4434; 0.35 from age 8. At half
  presence each of the two beads of a step lies in 0.4241 … 0.5755. A lit bead is at least 2.35 times the reached sync
  ring under it.
- **Bloom light**: 0.5624 … 0.9324. Its peak channel passes 1 for the saturated flowers (at most 2.23, amber's flower 1
  at full level), so the shared fit lightens them toward white; the luminance holds.
- **Steps**: the head is full at frame 10, 10, 11, 11 and 12 of N = 16 … 20, and the opening takes the rest; the largest
  change between two frames is 0.163 while growing and 0.228 while opening (N = 16). At N = 18: frame 9 p = 0.5, G
  0.8333, O 0; frame 15 p = 0.9330, G 1, O 0.8325.
- **Runs**: 748 steps over the 100 levels. In the target runs 214 steps hold a bloom, 419 flowers bloom (280 in the
  common bloom, 139 alone), 669 petals are still low when their flower's blooming step begins, and a step adds 1, 2, 3,
  4 or 5 petals to a flower that does not bloom in 1,192, 534, 16, 7 and 1 cases. No run of a start, a target or a
  witness loop holds two common blooms.
- **Flash bound (E)**: a bloom light needs one step to come and one to go, each of at least 16 frames, so 60 frames hold
  at most 4 changes: 2 flashes. Two common blooms are at least 2 ticks apart under the rules, so a run played forward
  stays inside the same bound.
- **Still levels** (palette; petalGlow, ghostTrail, swayPace; N): pg-001 nightbloom (0.8850, 0.9579, 0.9610; 19), pg-021
  meadow (1.1967, 0.8948, 0.9399; 19), pg-041 dawn (1.1876, 1.0014, 0.9722; 19), pg-061 meadow (1.0936, 0.9565, 0.9981;
  18), pg-081 lilac (1.0663, 1.1185, 0.9422; 19).
- **Not predicted**: pixel areas of the classes (in the flat stills a bead is 2 … 4 px and a corolla about 1 px wide at
  256 px), the glow band's gain, flashes measured on pixels, the uniform counts and the look digest. The plan's model
  predicts them (research D0, D6 … D9), and the simulator run measures them.

## Lessons applied up front

From the executed looks and the amendments of R03-G16-05 … R03-G20-05:

- **Class order and glow band need pixels.** They are measured on unstored draws, the class order at 512 px, the glow
  band at 1,024 px; the stored stills stay at 256 px. A class skipped in every scene that holds it fails.
- **A flash check needs something that can flash**, and it prints the largest region change. State changes without a
  step have no brake: the cut rate is handed on (§Assumptions).
- **Factors after the cap** where a pattern or an age must stay readable (petal ages here).
- **Marks and beads must not be veiled.** Everything that carries a state other than the phase is opaque and drawn
  before the glass; only what stands behind a head is seen through it.
- **Contract details those gates corrected.** The governor's budget is in seconds (default 1/60). `programSource` does
  not throw; an unknown class leads to the flat fallback. A coding failure is kept per part and its uniform is written
  in that part's own draw, never for the kind. Constants the GLSL writer needs are public, because it lives in another
  module, and are not encoded. Reduce Flashing halves the glow and adds the limiter; the beat runs on. A cap may be
  reached, never passed: no test asks for "below its cap". Digests of floating-point meshes are compared in debug builds
  only. `Package.swift` is edited in two steps (scene, then experience), each with its files.
- **Probes print every promised field**: `PROBE pg-look-digest <hex>`; `PROBE lit-still <id> <runtime> sha256=<hex>`;
  `PROBE lit-order <id> <class> <mean> <pixels>` or `skipped`; `PROBE glow-band <id> <tier> <px> <gain>`; `PROBE
  glow-range <class> <palette> <min> <max>`; `PROBE flash <sequence> <max> <largest change>`; `PROBE codes <scenes>
  <vertices> <mismatches>`; `PROBE bead-band <ticks> <trails> <mismatches>`; `PROBE births <petals> <mismatches>`;
  `PROBE petal-order <pairs> <mismatches>`; `PROBE reversible <pairs> <mismatches>`; `PROBE blooms <count> <early>`;
  `PROBE classes <setting> <class> <count>`; `PROBE uniform-vectors <program> <count>`. The probe suite never fails; the
  tests assert.
- **Reasons that cannot fire are listed, each with its owning test**: codes and `VertexCode` "scale", "code", "total" on
  any legal scene (largest code 29 below 64; the codes sweep); `ghostFade` refusals, `Palette`, `RadialGradient`,
  `LitLight` and `GlowSetting` refusals of the standard table (the table test); the variety refusal of a stored entry
  and N below 16 (18 ÷ 1.1 rounds to 16; the variety sweep); the effect quota at 2,048 × 2,732 px (the quota test).
- **Quality tiers declared with the look.** The adapter that a later gate adds must declare four `qualityTiers`; that
  gate adds the test against this table.
- **Scene pins stay.** Nothing here edits the three files of `PhaseGarden/Scene` of R03-G21-04.
- **Simulator route.** Package tests on iOS 27.2 run from a `git archive` export outside the Documents folder; built
  once, then tested in runs under 540 s. Run-check argvs are argument lists with relative paths; the still write switch
  lives in the shell environment.
- **Short tests and no clock assertion on CI.**

## Replay, invalid actions, UI and limits

- **Replay**: a replay (R03-G21-02, `PhaseGardenReplay`) gives a gust loop per edit; each frame is compiled by the cache
  and drawn with the same look, the beat of its frame index and the blend of its frame, so it looks the same on every
  run and plays backward through the mirrored frames. Tested: the stored moves of the five still levels, as
  `PhaseGardenReplay.actions(for:in:)` on a new `PhaseGardenPlay`, reach the loops that draw their stills byte for byte
  at the still's tick (`litStillsShowTheLook`), and the blend over all steps of the 100 target runs; the rest is bounded
  by arithmetic, because the look is a pure function of records, look, τ, beat and eye. The visual replay golden (seed
  `a59ecfd09dcd`) is R03-G21-09's.
- **Invalid action**: refused by the rule kernel (`ActionRejected`, PhaseGardenPlay.swift:53); the picture shows the
  unchanged state. A tick outside the run or a loop that is no board is refused by the scene compiler (`r3-g21.scene`),
  an invalid look with `r3-g21.look`, both before any GL call.
- **UI**: no controls. The step request, frame index, Reduce Motion and Reduce Flashing come from the presenter
  (R03-G21-06/07) and are inputs here.
- **Limits**: glow intensity ≤ 1.5; beat period 60 … 720 frames; steps 0 or 16 … 60 frames; pulse plus rhythm ≤ 0.4; 4
  flowers of 12 petals and 6 pips, 8 slots, 12 links, 484 beads, 2 rings or 1 frame; four tiers.
- **Accessibility**: §State cues; Reduce Motion cuts and holds the beat; Reduce Flashing halves the glow. The warning
  red appears only on the square frame. Touch, focus and spoken descriptions are R03-G21-06/07's; all system
  accessibility audits wait for device testing.

## GL-still acceptance (code-only procedural art)

- **Stored (five, tier 0, at rest, beat 0, 256 × 256, `docs/apps/phase-garden/stills-lit/ios27/` with `SHA256SUMS`)**,
  at the target loops of R03-G21-04's still levels: pg-001, pg-021 and pg-061 at their sync ticks 3, 4 and 10, where
  every head is light; pg-041 and pg-081 one tick before theirs, 5 and 7, with 17 of 21 and 26 of 30 petals raised (C).
  They hold the palettes nightbloom, meadow, dawn and lilac. The ticks are settled by clarify Q5.
- **Drawn and measured but not stored**: every measuring draw, at 512 × 512 or, for the glow band,
  at 1,024 × 1,024; pg-042's target in the step 6 → 7 at a fixed N = 18 (frames 9 and 15, forward and backward; the
  cascade); pg-022's target at tick 1 (amber; two of three open, both dark); pg-005's start at tick 4 (all open after a
  wilt, dark); pg-061's start at tick 6 (`wilted:6:2`, red frame, grey flower); pg-001's target at tick 4 (hold ring
  lit).
- The PNGs are read back from the GL framebuffer after the final pass (backdrop, parts, petals, tier-0 glow), never
  mock-ups. Simulator frames are never device evidence. Byte equality across runtimes is not asked for, because the
  blur's rounding is not guaranteed equal.
- **Originality and content**: shaders and look are written in code over the shared library; no asset, texture, font or
  third-party shader; no generated or purchased art; no network, purchase, tracking or advertising code.

## Counterexamples (real cases the look must catch)

1. **A flower that shrinks into its bloom.** At pg-042's target `22212` flower 0 stands at 7 of 9 petals at tick 6 and
   blooms into tick 7 with phase 0. A look that mixes the two heads directly lets its petals sink from 7 to 0: the
   player sees a flower give up in the very step that wins the level, and never sees a full ring. The same holds for all
   419 blooms of the target runs, whose heads still lack 669 petals when the step begins (C). The step fills the ring
   first, to p = 0.6, and opens it then.
2. **A celebration of a lost garden.** At pg-005's start `120` flower 0 wilts at tick 2, and at tick 4 all flowers bloom
   together. A bloom light lit by "all flowers bloomed" would turn every head to light in a lost run. The same happens
   in 7 of the 411 witness loops (C), among them pg-091's `31222020`, where the common bloom comes at the horizon and
   the hold cannot pass. The light reads the verdict record first.
3. **A head that fades by petal number.** At pg-061's target, tick 9, flower 0's ten raised petals were born at ticks 4,
   5, 5, 6, 6, 7, 7, 8, 9 and 9 (C): in four of those ticks the wind or a nudge raised a second petal. A fade by index
   would draw ten ages where there are six, and would hide exactly the ticks in which the flower was helped. The look
   reads births from the trail record.

## Impossible states

A tier outside 0 … 3; a glow intensity above 1.5; a step of 1 … 15 frames; τ outside [a, a + 1]; a blend between ticks
that are not adjacent or of two loops; a forward and a mirrored frame that differ; a corolla that opens before its ring
is full; a petal between low and raised at rest; a raised petal older than the flower's last bloom; an older petal
brighter than a younger one at the same normal and film; a glowing corolla or petal in a wilted or unsynced run or on a
lone bloom; two glowing beads on one trail at rest; a lit hold ring before T + hold; a glowing sync ring, sector, arc or
frame; red elsewhere than the wilt frame; a grey flower other than the one the verdict names or before its tick; a bead
below ghostFloor's weight; a code past its part's runs; a near petal drawn before a far one; a lit frame that changes
the play fingerprint or a scene digest; a look digest that differs between platforms; a GPU object kept after release.

## Rejection as a duplicate

This feature is rejected if it duplicates a shared piece of §Reuse, the R03-G21-04 scene compiler, cache or flat
drawing, or a lit look under a new name; if it defines its own blend, cull, sort, easing, ghost weight or band rule; or
if it puts a piece a second game copies into the Phase Garden targets. What it shares with Pendulum Timeglass and
Time-Lock Labyrinth is named: the tick blend and the fading echo stack come from the family. Its own are the glass heads
whose petals are their own ghost trail, the ring that fills before it opens, the light that only the winning bloom
gives, and the rosette of tick rings on a round bed. Not Pendulum Timeglass's straight stack of swinging bobs, not
Time-Lock Labyrinth's doors on a path, not Color Vaults' pools, not Wavefront Weaver's shells.

## Exit gates

- Preconditions: before the first install, the four pieces of §Reuse's second table are committed and in the API
  baseline (`GhostTrail` is the one that is missing); before the close, R03-G21-04 is recorded and the proofs of those
  pieces are green.
- Specify, clarify, plan, checklist, tasks, analyze, implement and converge run with their skills; converge repeats
  until nothing is appended.
- Run-checks (exact argvs in the plan), among them: `probe`, `host-look` and `host-look-a2` (two agreeing runs before
  the digest is pinned), `host-look-pin`, `host-look-all` (with the scene suites; the five scene digests unchanged),
  `sim-build-27-x`, `sim-27-look-x` (parity, digest, uniform vectors), `sim-27-safety-x` (flashes, fallback, leaks),
  `stills-27-x` (stills, glow band and drawn checks), `stills-copied-27`, `ci-mirror-g`, `documented-decls`,
  `type-check-scan`, `docs`, `script-tests-a` … `-c`, `catalog` last; for a lift the rows of the plan's lift window,
  `reference-1` and `reference-2-x` among them.
- X-R03-G21 owns every iOS 26.5 run: parity, digest, the `ios26` stills and the comparison within 2/255 per channel.
- Evidence types: exact command exits through `migration_ledger.py run-check`, the pinned look digest, the independent
  model re-measured by the probe, simulator xcresults and GL stills with SHA-256. Nothing here is a device measurement,
  and no device is used before ImplementationLock-100.
- The gate is sealed and recorded; README.md and `docs/automatedtesting.md` are updated with the record.

## Files

`PG` = `Packages/ExperiencesRound03/PhaseGarden`.

- `PG/Scene/PhaseGardenLook.swift`: look, palettes, variety, table, digest, refusals.
- `PG/Scene/BloomPartCodes.swift`: codes, flower split, petal order, present, state uniforms.
- `PG/Scene/BloomShading.swift`: the CPU twin of the classes, blend, backdrop and motion.
- `PG/SceneTests/PhaseGardenLookTests.swift` and `PhaseGardenLookProbeTests.swift`.
- `PG/Experience/PhaseGardenShaders.swift` and `PhaseGardenLitDrawing.swift`.
- `PG/ExperienceTests/PhaseGardenLookParityTests.swift`, `PhaseGardenLitStillTests.swift` and
  `PhaseGardenLitSafetyTests.swift`.
- `docs/apps/phase-garden/stills-lit/ios27/`: five PNGs and `SHA256SUMS`.
- Only if this gate makes the lift of FR-012: its VisualCoreParameters source and test, the API baseline, the package
  README and the forwarding edit in the other caller.
- Edits: `Packages/ExperiencesRound03/Package.swift` (the scene target gains VisualCoreShaderSource,
  VisualCoreEffectsGraph, VisualCoreParameters and VisualCoreDiagnostics, the scene tests the same four and
  VisualCoreTestSupport; the experience target and its tests the same four and VisualCoreEffects, iOS only);
  `.github/workflows/ci.yml` only if group g passes 459 s; README.md and `docs/automatedtesting.md`.

## Assumptions

- The flat colour roles of R03-G21-04 stay for the fallback.
- There is no fog pass: the ghosts' fade toward the night plays the "depth-layer fog" of the round-three recipe.
- The frame budget of the governor is 1/60 s; device thresholds are set in the device campaign.
- A cut (Reduce Motion, a longer jump or an edit) has nothing that slows a fast back-and-forth, so the 3-flash limit
  then rests on the request rate: carried forward to R03-G21-06, whose scrub and edits must leave at least 10 frames
  between two cuts (6 changes, 3 flashes in 60 frames; the rule R03-G19-05 handed to R03-G19-06).
- The design's "snapshot every 120 ticks" is the rules' history bound; the horizon is at most 120, so the look draws the
  whole recorded run and adds no snapshot of its own.
- The names `petalGlow`, `ghostTrail` and `swayPace` came with the curriculum without a description; this spec gives
  them their meaning (bloom light, fading part of the beads' weight, pace of steps and beat).
- Stills are simulator evidence only.
