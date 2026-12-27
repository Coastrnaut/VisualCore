# Feature Specification: R03-G22-05 — Moire Observatory: GLSL lighting and post-processing visual signature

**Feature Branch**: `r03-g22-05-glsl-lighting-and-post-processing-v` (spec directory only; work on `main`)

**Created**: 2026-12-27

**Status**: Implemented (2026-12-27; rulings R1 … R11 carried in); the ledger holds the record

**Ledger gate**: R03-G22-05 (migration ledger, game feature of experience R03-G22) · FR-R03G2205-###, SC-R03G2205-###,
T-R03G2205-###

**Input**: the archived R03-G22-05 `/speckit-specify` prompt (round3.md line 23845) with the canonical overrides of the
invocation. Product intent: "Rotate layered lattices until interference reveals hidden constellation points." Feature
contract: "Implement original GLSL ES shader pipeline, real renderer hero scenes, safe bloom, adaptive visual quality."
Hero art: "shimmering 3D grid volumes and projected moiré fringes; Analytic oscillators, Fourier curve meshes,
interference heightfields and emissive color." Math foundation: "u(t)=Σ A_i sin(ω_i t+φ_i) and 3D path sampling;
quantize ω_i ratios and phases." Solver basis: "bounded integer-frequency enumeration + adaptive swept-segment
collision."

**The rules this look portrays** (R03-G22-01, recorded): a sky of W × H integer points under 2 … 4 line gratings. Layer
k has period p, rotation r with the normal (a, b), and offset o; it lights (x, y) exactly when a·x + b·y + o is a
multiple of p. A star is a point that every layer lights. A star on a target belongs to the constellation, one on a
forbidden point is a fault, any other is a stray. The judgement names the first failure: missing target, forbidden star,
too many strays. Nothing in the rules moves with time.

**Source provenance**: the archived specify prompt (`python3 scripts/planning_index.py prompt --feature R03-G22-05
--stage specify --override`); the R03-G22 design in `docs/archive/planning/rounds/round3.md` (heading at line 23468);
`docs/catalog/experience-catalog.json` (R03-G22, family "Wave mathematics", premium); the Moire Observatory targets and
specs of R03-G22-01 … 04, with the hand-overs at the end of R03-G22-04's tasks.md; the look of R03-G16-05 (recorded) and
the specified looks R03-G20-05 and R03-G21-05 as the pattern; the shared code read at commit `659371582` (§Reuse).

**How figures are marked**: **(S)** read from committed source, a record or a spec. **(C)** computed on 2026-12-27 by
the drafting model: Python, no GL and no Swift, over the committed curriculum, with the geometry twins of R03-G22-04.
**(E)** an estimate or a bound by arithmetic. **(M)** the gate's own model `g2205` of the plan step, which re-derived
the (C) figures that a test relies on; where the two differ, the text gives (M). The constants of the look are the
built ones (2026-12-27).

Canonical overrides:

- **Packaging (ADR-0009, Auto-Creator.md §21).** This feature adds sources to the existing `MoireObservatoryScene` and
  `MoireObservatoryExperience` targets of `Packages/ExperiencesRound03`. It adds no app target, bundle identifier,
  XcodeGen scheme, store listing, presenter, registration or `project.yml` link: the game becomes a registered candidate
  at R03-G22-10 and is integrated at X-R03-G22. It is premium; the shared purchase controller decides access and nothing
  here touches it. The source's price, "no IAP" and per-round device text is ignored. No advertising of any kind, no
  network, no tracking.
- **The family text is read through the committed rules.** As R03-G22-04 recorded, this game has no curve, ribbon or
  waypoint. Its "oscillators" are the layers' phases, its "interference heightfield" is the field of posts, and its
  "projected fringes" are the product of the layers' waves drawn on the sky board.
- **No new renderer.** Everything is drawn through the existing OpenGL ES → ANGLE → Metal path with the shared lit part
  drawing, the shared GLSL library under `GLSL/vc/` and the shared emissive pass with its flash limit.
- **Shaders only portray truth.** Gameplay truth is the CPU core, serialised apart from the render snapshots. The look
  reads the records of one settled snapshot, or of two during a change, the level, the curriculum entry's palette and
  variety, the camera, and the presenter's frame index. It decides no lit point, star or verdict and writes nothing
  back.
- **Device-only items:** frame time, heat, memory and the look on D1–D3, after ImplementationLock-100. **Owner-only
  items:** none.
- **Runtimes.** iOS 27.2 is this gate's simulator pass. Every iOS 26.5 run belongs to X-R03-G22.
- **Prior completions (traceability, the last two):**
  - R03-G22-03 (pass 2026-12-27): `MoireObservatoryCurriculum.json`, mo-001 … mo-100, file SHA-256 `b64e96b9…`. Each
    entry carries its level, its `target` setting, its witness edits, a palette (aurora 21, nebula 21, deepfield 21,
    ember 19, dusk 18; C) and three variety values with no meaning written down: `fringeGlow` 0.8 … 1.2, `shimmer` 0.85
    … 1.15 and `driftPace` 0.9 … 1.1 (stored extremes 0.8015 … 1.1998, 0.8502 … 1.1454, 0.9034 … 1.0991; C).
  - R03-G22-04 (pass 2026-12-27): `MoireObservatorySceneCompiler` and `MoireSceneCache` build a `MoireSceneSnapshot` of
    9 … 15 parts in nine kinds (board, frame, marks, field, grating k, dial k, stars, tally, verdict), with `gratings`
    and `dials` as values. `MoireObservatoryGeometryDrawing` draws nine flat colour roles. Five scene digests are pinned
    in debug builds; five flat stills are stored under `docs/apps/moire-observatory/stills/ios27/`. It hands over: line
    width in pixels, fading and bloom; the lost stars of mo-081; a second cue for the raised sector of the offset dial;
    the motion between two settings.

## Reuse (shared pieces, never forked)

Used as they are, read at commit `659371582`:

| Piece | Where | Use here |
|---|---|---|
| `LitLight`, `LitShading.base`, `specular`, `capLuminance`, `fitted`, `encode`; `vc/lighting.glsl`, `vc/fit.glsl` | VisualCoreShaderSource | light, caps, fit, sRGB |
| `LitShading.lamp`; `vc/lamp.glsl` | VisualCoreShaderSource | every lit class |
| `LitShading.levelled`; `vc/level.glsl` | VisualCoreShaderSource (lifted by R03-G17-05) | every class with a set luminance |
| `GlassShading.tint` | VisualCoreShaderSource | every mix of two colours |
| `Palette`, `RadialGradient`, `RadialBackdropFrame`, `TravellingWave.gain`; `vc/radial.glsl`, `vc/wave.glsl` | VisualCoreParameters, VisualCoreRendering | colours, backdrop, shimmer, breathing |
| `TickBlend` | VisualCoreParameters (lifted by R03-G19-05) | the eased, reversible change (clarification 7) |
| `VertexCode.coded`, `uncoded`; `vc/code.glsl` | VisualCoreScenes | which shape a vertex belongs to |
| `LitPartDrawing` with `translucentClasses`; `SphereFraming.farToNear` | VisualCoreRendering, VisualCoreScenes (lifted by R03-G17-05) | the smooth-edged gratings and their order |
| `LitProgramSource`, `LitProgramUniforms`, `LitDrawingLifecycle`, `LitPartRenderScene`, `CodedPartCache`, `LitProgramTable` | VisualCoreRendering | programs, lifecycle, fallback, coded copies |
| `GlowSetting`, `EffectScene.glowWrapped`, `GlowLitScene` | VisualCoreEffectsGraph, VisualCoreEffects | safe bloom and flash limit |
| `LookEncoding`, `LookConstant`, `FieldRangeCheck`, `UniformArrayPadding` | VisualCoreMath, VisualCoreShaderSource | look digest, refusals, uniform arrays |
| `FrameTimeGovernor` | VisualCoreDiagnostics | quality tier with step-down |
| `StillProbe`, `ParityRun`, `ProjectedCoverage`, `FlashCounter` | shared test tools | stills, parity, masks, flashes |

The pieces of R03-G17-05 and R03-G19-05 are committed and in the API baseline, but those two gates are not recorded.
This gate uses them as they are; a change to them before this gate's implement is read again at plan.

**Not used:** `GhostTrail`, `TrailLayer` (no time in this game), `thinFilm` (a film colour would blur which layer a bar
belongs to), `CrossfadeScene` (it mixes whole pictures, so the parts that do not change would be drawn twice).

**Missing shared pieces, and who lifts them** (FR-012):

- **Window share**, clamp((p − from) ÷ (to − from), 0, 1) of a step: `TickBlend.windowShare`, installed by R03-G20-05
  for its doors (ruling R9). R03-G21-05 calls it for blooms, R03-G23-05 for its thirds and this look for its stars.
- **Pixel-width line**, the rule of clarification 1 (widest of world and pixel width, fade, edge share). No other look
  has it, so it stays in the game, written with plain numbers and no game type. The next game that needs it lifts it.
- **Increased contrast.** `SystemAccessibility` holds Reduce Motion and Dim Flashing Lights only. The flag is an input
  here; the shared observer gains it at the gate that wires accessibility, R03-G22-07 (clarify session, last answer).

## Clarifications

### Session 2026-12-27 (specify; decisions recorded autonomously)

Decided under the owner's standing delegation. Camera, gestures, spoken text, saves and the presenter belong to
R03-G22-06 … 08. The clarify session below confirms five of them.

- **Q1: How wide is a bar?** → As wide as its mesh, but at least 1.25 pixels, measured on the screen across the bar.
  - With g the world units that one pixel spans across the bar, the drawn width is d = max(0.09, min(0.30, 1.25 g)).
  - A bar that had to be widened is also dimmed: fade = clamp(0.09 ÷ (1.25 g), 0.6, 1). So gratings grow quiet with
    distance and never thicken into a wall.
  - A ball has the opacity 0.85 · clamp(0.5 + (r − s) ÷ g, 0, 1), with r its drawn radius (FR-R03G2205-003) and s the
    distance from its middle: the same soft edge, without the fade.
  - The two edges are smooth: at distance s from the middle line the opacity is 0.85 · fade · clamp(0.5 + (d ÷ 2 − s) ÷
    g, 0, 1). The drawn strip is one pixel wider than d for this.
  - Why: at mo-081 in a 256-pixel view a bar is 0.55 pixels wide. A hard-edged bar of that width covers no sample or
    one, depending on where it falls (0 … 100 %). With the rule the light per crossed pixel row varies by at most 9.0 %
    over 64 positions and the directions 90°, 63.4°, 45° and 26.6° (C).
  - The vertex shader finds the middle line from the position alone: a·x + b·y is a whole number on every bar, and a
    compiled vertex lies 0.045 from its own line, while the lines of whole numbers lie at least 0.447 apart (S). Bars
    stand only on every p-th line, p at least 2, so at least 0.894 apart; half a drawn strip is at most 0.272 at 256
    pixels (M), so two strips of one layer never touch.
  - In a 1,170 × 2,532 view no bar is widened (least 1.99 pixels, C); in a 390 × 844 view 423 of 909 are (C).
- **Q2: What do the fringes show?** → The product of the layers' waves, on the sky board.
  - F(x, y) = Π over k of (0.5 + 0.5 cos(2π (a x + b y + o) ÷ p)). On a sky point F is 1 exactly when all layers light
    it.
  - Drawn weight: 0.25 · F(x, y) + 0.75 · F(q)⁴ · W(distance to q), with q the nearest sky point and W = 1 up to 0.20,
    falling to 0 at 0.44 by the smoothstep. The first term is the visible moiré; the second is the clue.
  - The fringe is drawn on the front face of the board, over the sky's own cells only: up to 0.5 beyond the outermost
    sky points. The board reaches 1.0 beyond them, and there the lattices would also agree at whole points that are no
    sky points: 228 such places in 120 of the 200 start and target scenes (M). Each would be a pool without a star.
  - So a star has weight 1. Everything nearer to another sky point has at most 0.25 + 0.75 · 0.3164 = 0.487 (E), because
    the nearest miss is one step off in a period of 6: ((1 + cos 60°) ÷ 2)⁴ = 0.3164. Largest found: 0.465 (C).
  - A crossing between the points has at most 0.25: the least distance of a crossing from a sky point is 1 ÷ √5 = 0.447
    (C), outside W. Without W it would shine like a star (counterexample 1).
  - Light: weight × fringeLevel (0.115) × `fringeGlow`, in the palette's star light.
- **Q3: When is a star findable?** → By four numbers, for every level (§Star visibility rule).
- **Q4: How large is a star's cap?** → Its circumradius is the mesh's 0.26, but at least 1 ÷ 64 of the view's short
  side, and never more than 0.40, so that two neighbouring caps stay at least 0.20 apart. Balls and cubes use three
  quarters of both bounds. The size grows in the plane of the sky about the star's own point; depth stays. A mast is at
  least 1.25 pixels thick. No place, record or mesh changes. In a 256-pixel view caps are enlarged at 83 of the 100
  targets, and at 37 of them a star reaches the bound 0.40 (M).
- **Q5: What is the second cue of the offset dial?** → A tooth. The raised sector of the offset dial reaches inward from
  0.24 P to 0.14 P, toward the glyph, like the hand of a clock. It is at least 1.61 times as long as its neighbours and
  the tooth is at least 3.65 points long on a 390 × 844 screen (C), beside the 2.6 … 4.7 points of height (S). The third
  cue is light: 0.20 against 0.08. The rotation dial needs no tooth: its needle shows the direction, and a tooth would
  reach under it.
- **Q6: Which parts glow?** → Star caps on targets and stray caps. The four rods of a solved sky carry the star light at
  a level (0.30) that adds almost no glow, so the frame never outshines what it frames (ruling R1). Fringes, bars,
  balls, marks and dials never glow. A forbidden star is a red cube that does not glow: a fault must not look like a
  prize.
- **Q7: What moves when a dial is turned?** → The changed grating and the stars.
  - The change is a `TickBlend` from 0 (old setting) to 1 (new) of N = round(24 ÷ `driftPace`) frames, clamped to 18 …
    60 (22 … 27 in the levels), with
    share p. Undo plays the same frames backward, bit for bit.
  - Rotation: the old grating turns about the sky's middle by p times the shorter angle θ, the new one by −(1 − p) θ. So
    both are parallel in every frame. Offset: both slide along the normal in the same way, by the shorter way round the
    period, so their lines coincide in every frame. The old one has the weight 1 − p, the new one p. The other gratings
    stay.
  - A star of the new setting that was not there before appears only after p = 0.6; one that goes is gone at p = 0.4. A
    star of both settings stays. So no new star shines while the lattice is still turning. The rods and hoops of the
    verdict follow the same shares when the verdict changes. A verdict that is the same before and after (256 of the 391
    witness edits, M) stays as it is, and so do the rods between two solved skies.
  - Dials, posts, tally, input, records and the judgement show the new setting from the first frame. The fringes mix by
    p.
  - Two settings that differ in more than one layer, another level, tier or detail row, Reduce Motion, N = 0 or a given
    length outside 18 … 60 cut to the snapshot the change was going to; for an undo that is the older one.
- **Q8: What do the three variety values mean?** → `fringeGlow` scales the fringe light, `shimmer` the amplitude of the
  wave that runs along the bars, `driftPace` the pace of the change and of the beat. None touches a star's light or
  size, so a star is as easy to find in every level.
- **Q9: Where does the light come from?** → From above, right and front: (0.35, 0.45, 0.82), normalised. The earlier
  looks use y = −0.45 for scenes that lie flat; this instrument stands upright, and that light would come from below.
- **Q10: How are the smooth edges ordered?** → Gratings are a translucent class, drawn after all opaque parts, layer by
  layer in the order of `farToNear` of the layers' middles. The planes are parallel, so the order is exact for every
  eye. Bars of one layer do not cross.
- **Q11: How does a vertex know its shape?** → By a coded copy (`VertexCode`, scale 64), runs in the merge order of
  R03-G22-04: board (0 sky, 1 console, 2 foot), marks (0 ring, 1 four-cornered frame), field (0 … 4 lighting layers),
  grating (0 bar, 1 ball, 2 tag), dial (0 … 7 rotation sectors, 8 needle, 9 … 14 offset sectors, 15 glyph, 16 lock
  mark), stars (0 mast, 1 target, 2 stray, 3 forbidden, 4 … 7 the same of a star that is coming or going), tally (0 free
  pip, 1 used pip, 2 diamond). Frame and verdict carry no code.

### Session 2026-12-27 (clarify)

The lead ruled the five open points of the specify step under the owner's standing delegation.

- Q: How large may a star's cap be drawn? → A: At least 1 ÷ 64 of the view's short side, at most 0.40 world units (Q4).
  Rejected: the mesh size alone (2 pixels at mo-082); brighter light without size (contrast without area does not help,
  and glow needs area); a fixed number of pixels (a star would shrink on a sharper screen).
- Q: May the shader evaluate the fringe from the layers' phases? → A: Yes; it is a picture of the setting, caps come
  from the records only, and a host sweep proves that both agree. Rejected: a texture of weights made on the CPU (a new
  upload per edit and a second truth to keep in step); pools drawn from the star records alone (the bands between the
  points, the hero art, would be missing).
- Q: Is the tooth the right second cue for the offset? → A: Yes: shape, on the same sector, without new mesh or records.
  Rejected: light alone (fails for low contrast vision); as many dots as the offset (about 1 point each, and none for
  0); a second needle (it would look like the direction needle).
- Q: Does the lattice turn, or does the picture fade, when a dial changes? → A: It turns or slides with two parallel
  gratings, and new stars appear only after p = 0.6 (Q7). Rejected: a plain crossfade (it hides which way the lattice
  went); turning only the old grating (its line distance is wrong at the end); stars that change at frame 0 (they would
  shine over a lattice that does not meet there).
- Q: Who supplies the increased-contrast setting? → A: It is an input flag here; R03-G22-07, which wires accessibility
  for this game, extends the shared `SystemAccessibility` and its observer by this one flag, since every game can use
  it. Rejected: reading the system setting in the drawing (untestable and against the shared observer); lifting it now
  (no presenter would call it); leaving increased contrast out.

## Star visibility rule

Measured before the glow, in the authored view, at 256 × 256 pixels, at rest, with the breathing at its lowest and the
bars at their brightest (shine 1). A front pixel of a shape is one whose centre the shape covers in front of every other
opaque shape. "Within 3 pixels" is the square of 7 × 7 pixels around a pixel. Groups are connected over the 8
neighbours.

1. **Size.** Each cap has at least 8 front pixels on a target and at least 5 otherwise.
2. **Contrast.** With (L1 + 0.05) ÷ (L2 + 0.05), L the linear luminance, L1 the cap's mean and L2 the brightest pixel
   within 3 pixels of it: at least 3.0 for a star on a target, 1.8 for a stray, 1.4 for a forbidden star. Pixels of
   other caps, of the rods and of the backdrop are left out of L2.
3. **Count.** The connected groups of pixels with L ≥ 0.30, rods left out, are exactly as many as the stars that glow.
   So the player who counts the bright points counts the stars.
4. **Increased contrast.** The bounds of 2 become 4.5, 3.0 and 1.8.
5. **Rods** (ruling R1). Against the brightest rod pixel within 3 pixels a star on a target has at least 2.2 and a stray
   at least 1.3, in both contrast modes. Found: 2.206 beside 68 caps and 1.343 beside 15; 1.571 for a stray with
   increased contrast (M).

The rule must hold for every setting of every curriculum witness that shows a star: 333 of the 491 settings with 882
stars, among them all 100 targets (C). The host test evaluates it on the CPU twin; the simulator test measures the five
stills, mo-082's target and mo-004's start. The rule is claimed for all four tiers: their meshes differ (the balls of
the strays have fewer sides from tier to tier), and the least pixels, contrasts and counts are the same on the four
detail rows (M, extra run). The host test therefore runs tiers 0 and 3.

| | Installed flat drawing | This look (C) | Increased contrast (C) |
|---|---|---|---|
| Least front pixels, target cap | 4 (mo-089), 34 of 312 below 8 (C); mo-081's three stars change 18 pixels with their masts (S) | 10 (mo-082) | 10 |
| Least front pixels, stray cap | 2 (mo-082; C) | 6 (mo-082) | 6 |
| Least contrast, target | 1.29, star colour against grating colour (E) | 3.09 | 4.83 |
| Least contrast, stray | 1.29 (E) | 2.24 | 3.55 |
| Least contrast, forbidden (5 cases) | 1.29 (E) | 1.43 | 1.94 |
| Settings where the count is wrong | not measured | 0 of 333 | 0 of 333 |

At 390 × 844 the least cap has 29 pixels on a target and 21 on a stray (C, starts and targets). At 128 × 128 it has 2;
the rule is not claimed below 256 pixels.

## Product meaning

The player looks into an upright window at night. Thin bars of coloured light hang in it, layer behind layer, and a slow
shimmer runs along them. On the board behind them lies the moiré: soft bands of light where the lattices agree a little,
round pools where they agree fully. Where every lattice agrees, a star shines in front of everything, the brightest
thing in the window. Turn a dial and the lattice turns with it, the bands wander over the board, old stars go out, and
when the lattice comes to rest the new ones light up. Each dial has a hand that points at its value. When the
constellation is complete, a bright frame closes around the window.

This feature lights the meshes of R03-G22-04, adds the fringes, the pixel-true lines, the star light, the change between
two settings, the backdrop and the glow, and keeps the picture safe (no flashing) and affordable on every tier. Nothing
in the shading changes what the rules judge.

## User Scenarios & Testing *(mandatory)*

### User Story 1 - The hidden stars can be found in every level (Priority: P1)

Wherever all lattices agree, the player sees a star that stands out from bars, rings and dials, also on the densest sky.

**Why this priority**: revealing hidden points is the goal; at mo-081 the installed drawing loses them.

**Independent Test**: evaluate the star visibility rule on the CPU twin for all 333 witness settings with a star, on
tiers 0 and 3, and on simulator frames for seven scenes.

**Acceptance Scenarios**:

1. **Given** any curriculum level at its target, **When** it is drawn at 256 × 256 at tier 0, **Then** each star on a
   target has at least 8 front pixels and a contrast of at least 3.0, and the bright groups are as many as the glowing
   stars.
2. **Given** a star on a target, a stray and a forbidden star, **When** they are drawn, **Then** they differ in shape
   (star, ball, cube) and in luminance (0.76, 0.42, at most 0.25).
3. **Given** two neighbouring stars, **When** their caps are enlarged, **Then** the caps stay at least 0.20 world units
   apart.

### User Story 2 - The moiré carries the clue (Priority: P1)

Bands of light on the board show where the lattices agree, and they are brightest exactly at the stars. With increased
contrast the board carries no fringe, and the stars alone tell.

**Why this priority**: the projected fringe is the hero art and the player's guide while turning.

**Independent Test**: evaluate the fringe weight on the host at every sky point and on a grid of 16 points per unit for
start and target of all 100 levels; compare the drawn board with its twin on a parity grid.

**Acceptance Scenarios**:

1. **Given** a setting, **When** the weight is taken at a star of the readout, **Then** it is 1 within 1e-9; at any
   place nearer to a point that is no star it is at most 0.487, and beyond 0.5 from the outermost sky points it is 0.
2. **Given** mo-066's target with six crossings between the points, **When** it is drawn, **Then** none of them has a
   weight above 0.25 and none has a cap.
3. **Given** `fringeGlow` from 0.8 to 1.2, **When** the board is shaded, **Then** its luminance never exceeds 0.16.

### User Story 3 - Thin lines stay calm at every size (Priority: P1)

Bars neither break into dots nor flicker when the view is small or the camera moves.

**Why this priority**: thin bars that alias are the known fault of the geometry gate.

**Independent Test**: on the host, sum the opacity across a line for 64 positions and four directions; on the simulator
draw a grating at 16 sub-pixel shifts and compare the summed light.

**Acceptance Scenarios**:

1. **Given** a bar of 0.55 pixels, **When** it is shifted by less than a pixel, **Then** its light per crossed row
   varies by at most 10 % (a hard edge: 100 %).
2. **Given** a view in which a bar is wider than 1.25 pixels, **When** it is drawn, **Then** its width is the mesh's.
3. **Given** a camera that moves away, **When** the bars pass below 1.25 pixels, **Then** the opacity of their middle
   falls without a jump, and to no less than 0.51 (0.85 · 0.6) while a pixel spans at most 0.30 world units.

### User Story 4 - Dials and changes read without colour (Priority: P1)

The player sees the value of every dial by shape, and sees which lattice moved and what came of it.

**Why this priority**: the offset is the one value that nothing repeats; an abrupt change hides cause and effect.

**Independent Test**: on the host derive the raised sector and its tooth for every dial of the 200 scenes; compute all
frames of all 391 witness edits forward and backward; on the simulator draw two edits both ways.

**Acceptance Scenarios**:

1. **Given** an offset dial, **When** it is drawn in one grey, **Then** the sector of the current value is the only one
   that reaches 0.14 P, and on the face to the viewer it is at least 2.4 times as luminous as the others.
2. **Given** an edit, **When** frame i forward and frame N − i backward are computed, **Then** every uniform is
   bit-equal and the two pictures are byte-equal on one runtime, with the dials, field and tally of one setting in both
   (a test seam; Q7 shows the new ones at once; ruling R4).
3. **Given** an edit that makes a star, **When** p ≤ 0.6, **Then** the star is not drawn; at p = 1 the picture is that
   of the new snapshot alone.

### User Story 5 - Safe, adaptive and the same everywhere (Priority: P2)

The light breathes but never flashes. Reduce Motion, Reduce Flashing and increased contrast work, slower devices step
down without losing a clue, and real frames of the lit scene are kept.

**Why this priority**: photosensitive safety is not optional, and later gates compare against these frames.

**Independent Test**: count flashes over one beat period and over 180 frames of the fastest alternation; draw each tier;
compare the look digest on the host and iOS 27.2; store five stills.

**Acceptance Scenarios**:

1. **Given** Reduce Motion, **When** a dial changes or frames pass, **Then** the picture cuts to the new setting, and
   two frames at different indices are byte-equal.
2. **Given** tier 3, **When** a scene is drawn, **Then** it has no glow and no shimmer, and the star visibility rule
   still holds.
3. **Given** the shared governor, **When** 30 frames in a row run over budget, **Then** the drawn tier steps down by one
   (shared rule, unchanged).

### Edge Cases

- **No star** (33 of the 100 starts, S): no cap; the fringes have no weight of 1 on a sky point.
- **Lattices that agree beyond the sky's edge**: nothing is lit there (Q2).
- **A star before the frame, a rod or the console**: rods have their own bound (FR-R03G2205-005); frame and console are
  inside the contrast. A forbidden star near the console could reach 1.200 by the levels alone; no level brings it
  there, and all 5,696 settings that light one near it keep at least 1.429 (model). A moving camera repeats the count.
  The least contrast 3.09 is reached against a console shape at its cap of 0.20 (C), with the breathing at its lowest.
- **Two stars side by side**: at mo-082's target the groups still count right (C).
- **A layer that lights nothing**: no bar; its tag and its dial are drawn; F uses its wave all the same.
- **All layers equal** (rules bound, 72 stars): 72 caps at most 0.40 wide; outside the curriculum the count rule is not
  claimed.
- **Two layers with the same lines**: their bars lie behind one another; the nearer covers 85 % of the farther. Tags and
  dials tell them apart.
- **A turn by the same angle both ways** (90°): the turn goes from the lower to the higher rotation number, so forward
  and backward stay mirrored. The stored witnesses turn by 18.4° or 26.6° only (C).
- **An offset change of half a period**: it slides toward the higher value by the same rule.
- **A locked layer**: it never changes, so it never blends.
- **The view from behind or edge-on** (reached at R03-G22-06): the board covers the stars and its back shows no fringe;
  the order rule still holds; an edge-on bar is at most 0.30 wide.
- **A view smaller than 256 pixels**: drawn by the same rules, without the size claim.
- **A zero-length normal**: the shared base terms guard it.
- **A shader failure**: the drawing falls back to the flat `MoireObservatoryGeometryDrawing` and records the reason. It
  shows the setting a running change was going to, at once. The flat drawing has only its own camera, the authored one
  for a square view, so in a view narrower than high the picture is framed closer than the lit one and may be cut at the
  sides.
- **A setting the scene compiler refuses, also as an end of a change**: the picture stays, the reason is recorded.
- **A tier step while a change runs**: the change ends at once on the setting it was going to, drawn in the new tier.
- **A part whose codes cannot be built**: it is drawn uncoded in its dimmest class, without widening, tooth or
  enlargement; the reason is recorded.
- **A lost context, a resize or a memory warning**: GPU objects are released and rebuilt; nothing partial is drawn.
- **A level outside the curriculum**: palette deepfield, variety 1, 1, 1. A variety value outside its range is refused.
- **A new edit while a change runs**: the caller ends the running change and starts the new one from its end; the
  drawing keeps no queue. How often this may happen is R03-G22-06's (§Assumptions).

## Requirements *(mandatory)*

### Functional Requirements

- **FR-R03G2205-001**: Boards, frame, marks, posts, dials and tally MUST be lit in linear light by one directional key
  light from above (Q9), a hemisphere ambient term and a specular highlight, in GLSL ES 3.00 programs over the shared
  functions of §Reuse. Bars, balls, fringes, caps and rods MUST carry a set luminance (`levelled`), so that their
  contrast does not depend on the view. No shared function may be copied.
- **FR-R03G2205-002**: Each palette (dusk, aurora, nebula, ember, deepfield) MUST be one shared `Palette` of five stops,
  the colours of layers 0 … 3 and the star light, and one `RadialGradient` backdrop with every channel at most 0.05. The
  same layer colour MUST be used for bars, tag, needle, glyph and raised sectors of its layer. No identity or state may
  be told by colour alone (§State cues).
- **FR-R03G2205-003**: Bars MUST follow the width, fade and edge rule of Q1 for every camera. Rings and four-cornered
  frames MUST be at least 1.25 pixels wide, growing inward to at most 0.16 world units. A ball's radius MUST be
  max(0.07, min(0.15, 0.9 g)). The CPU twin MUST be able to compute g from the camera; no result may depend on screen
  derivatives. The drawn disc of a ball MUST show its whole soft edge, whatever number of sides its mesh has.
- **FR-R03G2205-004**: The sky board MUST show the fringe weight of Q2 from the drawn setting's rotations, offsets and
  periods. It MUST be 0 beyond 0.5 from the outermost sky points and off the front face, and it is left out with
  increased contrast. The shader MUST NOT derive a star, count or verdict from it. A host test MUST prove that, over the
  whole board, weight 1 occurs exactly at `readout.stars`.
- **FR-R03G2205-005**: Stars MUST come only from the records of the `stars` part. Cap sizes MUST follow Q4, levels the
  surface table. The star visibility rule MUST hold for every curriculum witness setting with a star, at tiers 0 … 3,
  with and without increased contrast. A look whose constants cannot reach the rule's contrast MUST be refused. Beside a
  rod a target star MUST keep a contrast of at least 2.2 and a stray at least 1.3 (ruling R1, point 5 of the rule).
- **FR-R03G2205-006**: The raised sector of an offset dial MUST carry the tooth of Q5 and the light of a raised sector;
  the raised sector of a rotation dial the light only. A post MUST grow brighter with the square of its share of
  lighting layers, from the board's own light at 0. Rods are drawn, in the star light, only when the verdict record is
  `solved`; hoops, diamond
  and forbidden cubes MUST NOT glow. Red MUST appear on forbidden marks, forbidden stars, the four-cornered hoop and the
  diamond only.
- **FR-R03G2205-007**: A change between two settings MUST follow Q7 through the shared `TickBlend`, only between
  snapshots of one level, tier and detail row that differ in one layer. N is the look's length for the level's pace; a
  caller may give another length of 18 … 60, and any other length cuts. Only drawn vertices, weights and uniforms may
  change; CPU meshes, records, the dials and the judgement MUST show the new setting from the first frame. At p = 1 the
  picture MUST be the new snapshot's.
- **FR-R03G2205-008**: Every state MUST be derived on the CPU from the records of the drawn snapshots, the level, the
  curriculum entry, the camera and the frame index, and reach the shader as uniforms or as the codes of Q11.
- **FR-R03G2205-009**: Shading, edge opacity, fringe weight and vertex rules MUST have a CPU twin evaluated from the
  same settings. GPU and twin MUST agree within 2/255 per 8-bit channel and moved vertices within 0.5 pixels
  (SC-R03G2205-006 names the view sizes), on iOS 27.2 here and on iOS 26.5 at X-R03-G22.
- **FR-R03G2205-010**: The frame MUST pass through the shared emissive pass with the tier's `GlowSetting` and its Reduce
  Flashing rule; no other post-processing is added. The beat MUST be the frame index modulo round(240 ÷ `driftPace`),
  never clock time. No region may flash more than 3 times a second. Tiers 0 … 3 MUST come from the shared
  `FrameTimeGovernor`; of the look only glow and shimmer may differ between them; the meshes follow the detail row of
  R03-G22-04. The look table MUST have a pinned SHA-256 digest, equal on the host and iOS 27.2.
- **FR-R03G2205-011**: Drawing MUST NOT change the play state. GPU objects MUST belong to the context that made them, be
  rebuilt after a loss or resize and released on a memory warning, with none leaked. A shader failure MUST fall back to
  the flat drawing with a recorded reason. An invalid look (§Input schema) MUST be refused with the reason code
  `r3-g22.look`, naming the first bad field in the refusal order of §Input schema. Without a given camera every frame
  MUST use the shared authored camera for the level's bounds and the view's aspect. Five lit stills MUST be drawn off
  screen through the GL path and stored as PNG with `SHA256SUMS`.
- **FR-R03G2205-012**: A piece that a second game copies MUST go to VisualCore with a CPU twin where it has GLSL, `///`
  docs, tests, an API baseline update and the seven-step reference regression. The window share is installed by
  R03-G20-05 (R9); this gate calls it. The pixel-width line stays local with one caller. The plan's copy check compares
  this look with every round-three look before implement and reopens this requirement if a second caller of the line
  rule is found.

### State cues (no state by colour alone)

| State | Cue without colour | Light |
|---|---|---|
| Star on target, stray, forbidden | star, ball, cube on a mast | 0.76 glowing; 0.42 glowing; at most 0.25 |
| Mere crossing | nothing stands there | fringe weight at most 0.25 |
| Target, forbidden point | round ring, four-cornered frame | star light, red; at most 0.16 |
| Layers that light a point | height of the post | brighter with the count |
| Layer identity | glyph on tag and dial | its colour |
| Direction | needle; raised sector | raised sector 0.20 |
| Offset | tooth and height of the raised sector | raised sector 0.20 |
| Free or locked | ball or cube | same |
| Strays used, too many | tall pips; a diamond | used pips brighter; diamond red |
| Solved, missing, forbidden | four rods; round hoop; four-cornered hoop | rods carry the star light (0.30); hoops at most 0.16 |
| Lattice in change | it turns or slides | its two weights add up to 1 |

### Input schema

`MoireLook` per tier, in this order: `tier` (0 … 3); the shared `LitLight`; `boardAlbedo` (0 … 1); `boardCap` (0.005 …
0.05); `frameCap`, `postCap`, `mastCap` (0.02 … 0.16); `skyCap` (0.05 … 0.20); `consoleCap` (0.05 … 0.25); `sectorLow`
(0.02 … 0.12); `barLevel`, `ballLevel` (0.02 … skyCap); `barAlpha` (0.5 … 1); `linePixels` (1 … 3); `lineLimit` (0.09 …
0.40); `fadeFloor` (0.3 … 1); `capShare` (0 … 1 ÷ 16 of the short side); `capLimit` (0.26 … 0.40); `toothInner` (0.13 …
0.24, in P); `fringeLevel` (0 … 0.13); `fringeVeil` (0 … 0.5); `fringePower` (1 … 8, whole); `windowInner`,
`windowOuter` (0 … 0.447, inner < outer); `starLevel` (0.55 … 0.96); `strayLevel` (0.28 … 0.60); `faultCap` (0.10 …
0.27); `rodLevel` (0.28 … 0.60); `shimmerAmplitude` (0 … 0.2); `rhythmAmplitude` (0 … 0.1); `beatPeriod` (60 … 720
frames); `changeFrames` (0 or 18 … 60); `starOut` (0.2 … 0.5), `starIn` (0.5 … 0.8); five palettes and backdrops; the
shared glow setting or nil; and the same caps, levels and fringe level once more for increased contrast.

Refusal order: the tier; non-finite values; the ranges in the order above; `windowInner` below `windowOuter`; `starOut`
+ `starIn` = 1 (an undo plays the mirror, R5); every backdrop channel at most 0.05; glow soft start above `faultCap`;
the ranges for increased contrast; then the visibility bounds, normal before increased contrast. With low = starLevel ·
(1 − rhythm), near the largest of the frame, post, mast and sky caps, top the largest of near, `consoleCap` and
`sectorLow`, and ratio(a, b) = (a + 0.05) ÷ (b + 0.05), these are: ratio(low, top) at least 3.0 (4.5); ratio(strayLevel,
top) at least 1.8 (3.0); ratio(faultCap, near) at least 1.4 (1.8); ratio(low, rodLevel) at least 2.2 and
ratio(strayLevel, rodLevel) at least 1.3 (the same, R1); 1.2 · `fringeLevel` + `boardCap` at most `skyCap`. `LitLight`,
`Palette` and `GlowSetting` check their own values when they are made.

Drawing inputs, not look fields: one snapshot, or two with a `TickBlend`; the level; palette name and variety; frame
index; an optional camera (none: the authored camera for the aspect) and the view size; Reduce Motion, Reduce Flashing,
increased contrast.

Values:

| Field | Normal | Increased contrast |
|---|---|---|
| board / frame / post / mast cap | 0.02 / 0.08 / 0.10 / 0.12 | 0.01 / 0.08 / 0.10 / 0.105 |
| sky cap, console cap, low sector | 0.16, 0.20, 0.08 | 0.105, 0.11, 0.04 |
| bar, ball level | 0.12, 0.16 | 0.10, 0.105 |
| fringe level | 0.115 | 0 (no fringe) |
| star, stray, fault, rod | 0.76, 0.42, 0.25, 0.30 | 0.76, 0.50, 0.25, 0.30 |
| backdrop | palette | black |

Same in both: light intensity 0.9, sky (0.10, 0.11, 0.14), ground (0.03, 0.03, 0.04), specular 48 / 0.35 (S, the earlier
looks); boardAlbedo 0.25; barAlpha 0.85; linePixels 1.25; lineLimit 0.30; fadeFloor 0.6; capShare 1 ÷ 64; capLimit 0.40;
toothInner 0.14; veil 0.25; power 4; window 0.20 … 0.44; rhythm 0.05; beat 240; changeFrames 24; starOut 0.4; starIn
0.6. Constants of the twin: frosted (0.90, 0.92, 0.95), steel (0.78, 0.80, 0.85), slate (0.10, 0.11, 0.13), red (1.0,
0.20, 0.15) (S, the earlier looks), brass (0.72, 0.58, 0.36).

| Palette (sRGB) | Layer 0 | Layer 1 | Layer 2 | Layer 3 | Star light | Backdrop centre (linear) |
|---|---|---|---|---|---|---|
| dusk | 1.00, 0.70, 0.52 | 0.66, 0.72, 1.00 | 1.00, 0.62, 0.80 | 0.62, 0.90, 0.86 | 1.00, 0.94, 0.78 | 0.030, 0.018, 0.022 |
| aurora | 0.52, 0.96, 0.72 | 0.52, 0.80, 1.00 | 0.84, 0.70, 1.00 | 0.94, 0.92, 0.54 | 0.92, 1.00, 0.92 | 0.006, 0.026, 0.020 |
| nebula | 0.84, 0.64, 1.00 | 1.00, 0.64, 0.82 | 0.56, 0.86, 1.00 | 1.00, 0.84, 0.60 | 1.00, 0.92, 0.98 | 0.024, 0.012, 0.034 |
| ember | 1.00, 0.72, 0.36 | 1.00, 0.60, 0.48 | 0.98, 0.90, 0.60 | 0.64, 0.82, 0.96 | 1.00, 0.92, 0.72 | 0.034, 0.018, 0.008 |
| deepfield | 0.56, 0.74, 1.00 | 0.52, 0.92, 0.92 | 0.80, 0.78, 1.00 | 1.00, 0.80, 0.70 | 0.92, 0.96, 1.00 | 0.006, 0.012, 0.032 |

Outer backdrop colour (0.002, 0.002, 0.004), radius 1, falloff 1.5.

| Tier | Shimmer amplitude | Rhythm | Glow (threshold, knee, intensity, radius, quality) |
|---|---|---|---|
| 0 | 0.12 | 0.05 | 0.55, 0.5, 1.0, 8, half |
| 1 | 0.12 | 0.05 | 0.55, 0.5, 0.9, 6, half |
| 2 | 0.08 | 0.05 | 0.55, 0.5, 0.8, 4, quarter |
| 3 | 0 | 0.05 | none |

The glow rows are those of the earlier looks (S). Step-down changes only these columns, so no tier loses a clue.

### Surface classes

base, lamp, cap, lev and tint are the shared functions; c_k is layer k's colour; light the star light; breath =
`TravellingWave.gain`(1, 0, 1, 0.05, 0, beat, period).

| Part | Linear colour before fit and encode |
|---|---|
| sky board, front face | cap(cap(lamp(slate, 0.25, 0), boardCap) + lev(light, fringeLevel · fringeGlow · weight), skyCap), weight 0 outside the sky's cells |
| console, foot | cap(lamp(slate, 0.25, 0), boardCap) |
| posts and rails of the frame | cap(lamp(brass, 0.30, 0), frameCap) |
| target ring; forbidden frame | cap(lamp(light, 0.30, 0.10), skyCap); cap(lamp(red, 0.30, 0.50), skyCap) |
| field post of c among n layers | cap(lamp(frosted, 0.30, 0), boardCap + (postCap − boardCap)(c ÷ n)²) |
| bar, ball of layer k | lev(c_k, barLevel · shine) and lev(c_k, ballLevel), with the opacities of Q1 times the weight in a change |
| tag, needle, dial glyph of layer k | cap(lamp(c_k, 0.30, 0.50), skyCap for the tag, else consoleCap) |
| raised sector; other sectors | cap(lamp(tint(frosted, c_k, 0.35), 0.30, 0.10), consoleCap); cap(lamp(steel, 0.30, 0), sectorLow) |
| lock ball; lock cube | cap(lamp(frosted, 0.30, 0.50), consoleCap); cap(lamp(steel, 0.40, 0.03), consoleCap) |
| mast | cap(lamp(frosted, 0.30, 0.20), mastCap) |
| cap on a target | lev(light, starLevel · breath) |
| cap of a stray | lev(tint(frosted, c_0, 0.20), strayLevel) |
| cap of a forbidden star | cap(lamp(red, 0.30, 0.90), faultCap) |
| pip free, used; diamond | cap(lamp(frosted, 0.30, 0.10), sectorLow), cap(lamp(frosted, 0.30, 0.30), consoleCap); cap(lamp(red, 0.30, 0.30), consoleCap) |
| rods; round hoop; four-cornered hoop | lev(light, rodLevel); cap(lamp(frosted, 0.30, 0.50), skyCap); the same in red |
| backdrop | `RadialGradient.color(at:)` |

- shine = `TravellingWave.gain`(1 ÷ (1 + w), w, 0.5, 0, u, beat, period) with w = shimmerAmplitude · shimmer and u the
  place along the bar divided by the sky's longer side. It lies in (1 − w) ÷ (1 + w) … 1, at least 0.757 (E), and only
  dims, so no cap is passed.
- With the breathing a star lies in 0.722 … 0.798. No channel of a star passes 1 (largest 0.951, ember; C), so the fit
  leaves its colour as it is.
- During a change a coming or going star has its size and luminance multiplied by its share; below 0.02 it is not drawn.
  The changing verdict does the same; a hoop also changes its size, a rod only its light.
- **Draw order.** Backdrop; opaque parts in scene order with depth writes; then the gratings, far to near, blended with
  premultiplied opacity after the encode (the shared contract). The changing layer's old and new grating are drawn one
  after the other at its place in the order. A cap stands in front of all gratings and hides them.

**Canonical encoding.** Line "mo-look 1", the constants line, then per tier the fields in schema order; every
line ends in LF; the digest is the SHA-256 of the text.

### Nonfunctional guardrails

- **Determinism.** No time, randomness, seed or noise. The clocks are the frame of the change and the beat, both counted
  in frames. The golden seed of the archive stays with R03-G22-09.
- **Cost.** At rest at most 15 parts and the backdrop, during a change three parts more (the old grating, stars and
  verdict): 19 draw calls (E) against the family's 48 (S). A frame of a change writes uniforms only. The fringe costs 8
  cosines per board pixel, 16 during a change (E). Bars overdraw at most five strips deep (E).
- **Portability.** GLSL ES 3.00 without extensions; constant loop bounds; at most 32 uniform vectors per program,
  counted as in R03-G19-05 without the matrix, printed and asserted.
- **Memory.** Coded copies of at most the scene's 38,257 vertices at row 0 (S), 1,224,224 bytes at 32 bytes per vertex
  (E), and at most 541,696 bytes more during a change (M), beside the frame, depth and glow targets of the shared path.
  All are released on a memory warning.
- **Tests stay short.** New host suites about 45 s (drafted 30 s; measured 42 … 44 s on 2026-12-27, reason in
  T-R03G2205-033); the 333-setting sweep evaluates caps and their surroundings, not
  whole frames. CI group g took 277.5 s with the scene suites (S); above 432 s is a warning, above 459 s a game moves to
  a group of its own. No soak and no long replay.

### Key Entities

- **Look and look table**: the checked look of a tier; four tiers and their digest.
- **Palette and variety**: five palettes by curriculum name; three checked values.
- **Line rule**: width, fade and edge opacity from a world width and g; free of game types.
- **Fringe**: the layers' phases and the weight at a place.
- **Change**: two snapshots, the changed layer, its turn or slide, and the shares of gratings and stars.
- **Shading twin**: colour, opacity and vertex rules on the CPU.
- **Lit drawing** (iOS): draws snapshots through the glow or falls back to the flat drawing.

## Success Criteria *(mandatory)*

### Measurable Outcomes

- **SC-R03G2205-001**: The star visibility rule holds for 333 of 333 witness settings with a star (882 stars) on the CPU
  twin at 256 × 256, for tiers 0 and 3 and both contrast modes, with the rod bounds of its point 5, and on iOS 27.2
  frames for the targets of the five still levels and mo-082 and for mo-004's start. Least figures are printed.
- **SC-R03G2205-002**: Over the 200 start and target scenes the fringe weight is 1 within 1e-9 at 510 of 510 stars and
  at most 0.487 at every grid place (16 per unit over the whole board) nearer to another whole point, and 0 beyond 0.5
  from the outermost sky points; at all crossings of the five targets and 16 starts that have them it is at most 0.25.
- **SC-R03G2205-003**: For line widths of 0.55, 0.75, 1.0 and 1.33 pixels, four directions and 64 positions the summed
  opacity varies by at most 10 % on the host; on iOS 27.2 a grating at 0.55 pixels, shifted 16 times by 1/16 pixel,
  varies by at most 12 % in summed encoded light.
- **SC-R03G2205-004**: In 100 % of the offset dials of the 200 scenes the raised sector alone reaches 0.14 P, is at
  least 1.6 times as long and, on the face to the viewer, 2.4 times as luminous as the others; the tooth is at least 3.5
  points long on 390 × 844.
- **SC-R03G2205-005**: For all 391 witness edits and N in 22 … 27, forward frame i and backward frame N − i give
  bit-equal uniforms (dials, field and tally aside); no new star is drawn at p ≤ 0.6 and no lost one at p ≥ 0.4; one
  rotation and one offset edit are byte-equal both ways on iOS 27.2 with the dials, field and tally of one setting in
  both (R4); every dial, record and judgement is the new setting's at frame 0.
- **SC-R03G2205-006**: GPU and twin agree within 2/255 per channel over a 64 × 64 grid for each surface row, the edge
  opacity, the fringe and the backdrops of five palettes, and within 0.5 pixels for moved vertices in views of 256 × 256
  pixels, where the rules widen, and 1,024 × 1,024. In the targets of the five still levels, drawn at 1,024 × 1,024, the
  glow raises the mean luminance of the 4-pixel band around target caps by at least 0.02 at tier 0 and by less than
  0.005 at tier 3 (the bounds of the earlier looks, S; 0.0364 … 0.0498 and 0 predicted, M). The band is every pixel at
  most 4 columns and rows from a front pixel of a target cap, without the pixels of stars and verdict. A miss is
  explained and the bound ruled anew; no level is raised (R10).
- **SC-R03G2205-007**: Over one beat period of mo-061's target (three kinds of light; every 6th frame, so 10 samples a
  window) and over 180 frames that alternate mo-001's one edit at N = 22 without rest, at 128 × 128, no 8 × 8 region
  flashes more than 3 times in any 60-frame window; the largest region change of the alternation is printed and at least
  0.1 (0.1281 and 1 flash predicted, M). The 180 frames repeat the 23 distinct ones; Reduce Flashing leaves 0.3 … 0.7 of
  the glow band's gain; with Reduce Motion two frames at different indices are byte-equal.
- **SC-R03G2205-008**: The look digest is equal on the host and iOS 27.2; the table has four tiers, as the scene's
  detail table; at least 12 bad looks are refused, each naming its field; a forced shader failure draws the flat
  fallback; 0 GPU objects leak; the play fingerprint and the five scene digests are unchanged; five lit stills are
  stored with `SHA256SUMS` and looked at one by one; the three counterexamples are caught by named tests.

## Model predictions

All (C) unless marked, with (M) from the plan step's model. They are predictions of CPU models, not measurements of a GL
frame.

- **Check of the model.** With the flat look it gives 180, 124, 116, 101 and 19 front pixels for `stars` in the five
  stills; the R03-G22-04 record holds 177, 122, 114, 99 and 18. The small difference comes from the sample row.
- **View scale** at 256 pixels: 5.88 … 19.34 pixels per world unit over the 100 targets. Bars are 0.37 … 1.94 pixels
  wide before the rule; 761 of 909 are widened (pixel size at the bar's
  middle on the front plane; on the middle plane, where the shader measures it, 762), 1 reaches the limit 0.30.
- **Flat drawing:** 99 of the 382 caps at the targets have fewer than 10 front pixels, the least 2 (mo-082, mo-089).
- **Stars over the witnesses:** 395 on targets, 482 strays, 5 forbidden. Median front pixels 33, 24 and 24. Least mean
  contrast against the 3-pixel band 5.04, 3.31 and 2.58.
- **Edits:** 204 rotations (62 by 18.4°, 142 by 26.6°) and 187 offsets; 674 stars come, 420 go, 80 stay.
- **Change:** stored paces give N = 22, 23, 24, 25, 26 and 27 in 21, 28, 16, 15, 18 and 2 levels. At N = 22 lost stars
  are gone at frame 10 and new ones start at frame 13; the largest step of a star's share is 0.167. In a slide the two
  gratings coincide and together have at least 0.669 opacity instead of 0.85, a fifth less at most. In a turn they are
  parallel, but their line distances differ (all 204 turns, M), so each stands alone and has 0.425 at the middle.
- **Flash bound (E):** a star needs one change to come and one to go, 44 frames at least, so 60 frames hold fewer than
  two full flashes. A cut has no such bound (§Assumptions).
- **Predicted by the plan's model (M):** glow band 0.0364 … 0.0498 at tier 0 and 1,024 pixels; at most 2 flashes in 60
  frames of a change to and fro, 3 with cuts 10 frames apart; at most 20 uniform vectors; the look digest of
  data-model.md.
- **Not predicted:** parity, and what any of these reads on a GL frame.

## Replay, invalid actions, UI and limits

- **Replay strategy.** A replay (R03-G22-02) is a list of settings; each step is one edit, drawn by the same change at
  the same frames, and backward by the mirrored frames. Tested: the witnesses of the five still levels as settled
  pictures, and all 391 edits as uniforms. The rest is an argument: the look is a pure function of its inputs.
- **Response to an invalid action.** The rule kernel refuses it; the setting and the picture stay. A setting that is no
  board is refused by the scene compiler (`r3-g22.scene`), an invalid look by `r3-g22.look`, both before any GL call.
- **UI behaviour.** No controls, text or sound. Frame index, view size and the three accessibility flags are inputs.
- **Limits.** 4 layers, 144 posts, 68 bars, 72 stars, 8 pips; glow intensity at most 1.5; change 0 or 18 … 60 frames;
  four tiers.
- **Accessibility.** §State cues; Reduce Motion cuts and holds the beat at 0; Reduce Flashing halves the glow and adds
  the shared limiter; increased contrast raises a star to at least 4.5 : 1, blackens the backdrop and removes the
  fringes. System audits wait for device testing.

## GL-still acceptance (code-only procedural art)

- **Stored:** mo-001, mo-021, mo-041, mo-061 and mo-081 at their targets, tier 0, at rest, beat 0, 256 × 256, under
  `docs/apps/moire-observatory/stills-lit/ios27/` with `SHA256SUMS`. Their palettes are dusk, deepfield, aurora, aurora
  and aurora (C); nebula and ember are shown by the parity grids and by mo-066's target (ember).
- **Drawn and measured, not stored:** the 1,024-pixel glow frames; mo-082's target; mo-004's start (strays); mo-061 at
  `0/0,0/0,6/2` (forbidden star and four-cornered hoop); mo-019 at `2/1,0/0` (too many strays); mo-066's target
  (crossings); mo-081 with increased contrast and at tier 3; two edits in change.
- The lead looks at each still for four things: every star is seen at once; no crossing looks like a star; bars are
  unbroken; each offset dial shows its hand.
- The PNGs are read back from the GL framebuffer after the final pass, never mock-ups. Simulator frames are never device
  evidence. Byte equality across runtimes is not asked for.
- **Originality:** all shaders are written in code over the shared library; no asset, font, texture, third-party shader,
  generated or purchased art.

## Counterexamples (real cases the look must catch)

1. **A pool of light where no star is.** At mo-066's target `6/3,2/3,2/3` the lines of all three layers meet at six
   places between the sky points, for example (1/2, 3/2). The plain product F is 1 there, as at the seven stars. A look
   that draws F as it is shows thirteen equal pools. With the window the six have a weight of at most 0.25.
2. **Stars that are drawn but not seen.** At mo-082's target (12 × 12, four layers) four stray caps have 2 pixels each
   in the flat 256-pixel view, and at mo-081 three stars with masts change 18 pixels, in a colour only 1.29 times as
   luminous as the bars'. A test that asks whether the part is drawn passes. The visibility rule fails it on size and on
   contrast.
3. **A line that is there or not there.** At 0.55 pixels a hard-edged bar covers one sample or none; a shift of half a
   pixel removes a whole row of it, so a turning lattice sparkles and its fringes are the sampling's, not the puzzle's.
   The smooth edge keeps the light within 9.0 %.

## Impossible states

A fringe weight of 1 at a place that is no star; fringe light beyond the sky's cells; a cap without a record; a crossing
with a cap; a glowing bar, ball, hoop, dial, fringe, rod or forbidden cube; rods on an unsolved sky; an unchanged
verdict that shrinks or fades in a change; a stray brighter than a star on a target; two touching caps; an offset dial
with no tooth or two; a tooth on a sector other than the recorded offset; a new star while its lattice turns before p =
0.6; a dial, record or judgement that lags behind the setting; a grating other than the edited one in motion; two
gratings of one change that are not parallel; a forward and a mirrored frame that differ in more than dials, field and
tally; motion under Reduce Motion; a tier that loses a star, tooth, width rule or fringe; red on a target; a frame that
changes the play fingerprint or a scene digest; a look digest that differs between platforms; a GPU object kept after
release.

## Rejection as a duplicate

This feature is rejected if it copies a shared piece of §Reuse, writes its own blend, sort, easing, level or beat, puts
a rule that a second game already has into this game, evaluates the lattice rule to decide a star, or replaces the scene
compiler, cache or flat drawing of R03-G22-04. It is also rejected if `MoireObservatory` already holds a lit look (it
does not: Scene and Experience hold the four files of R03-G22-04, read 2026-12-27). Its own are the product fringes on a
board behind real gratings, the pixel-true lattice lines, and stars that light when the lattice comes to rest. Not
Wavefront Weaver's shells, not Polar Waveglass's disc, not Interference Orchard's light routes.

## Exit gates

- Preconditions: R03-G22-04 is recorded (it is); the shared pieces of §Reuse stand in the API baseline (they do); before
  the close the open proofs of R03-G17-05 and R03-G19-05 for those pieces are green.
- Specify, clarify, plan, checklist, tasks, analyze, implement and converge run with their skills; converge repeats
  until it appends nothing.
- Run-checks (exact argument lists in the plan), among them: `probe`, `host-look` and `host-look-a2` (two agreeing runs
  before the digest is pinned), `host-look-pin`, `host-look-all` (with the scene suites), `sim-27-look-x` (parity,
  digest, uniforms), `sim-27-safety-x` (flashes, fallback, leaks), `stills-27-x`, `stills-copied-27`, `ci-mirror-g`,
  `documented-decls`, `type-check-scan`, `docs`, `script-tests-a` … `-c`, `catalog` last; only if this gate had to lift
  the window share (plan, branch B) also the API baseline and the reference regression in two chunks.
- Simulator package tests run from an export of the commit outside the documents folder, each under 540 s.
- X-R03-G22 owns every iOS 26.5 run and the comparison of both runtimes. No device before ImplementationLock-100.
- Evidence: command exits through `migration_ledger.py run-check`, the pinned digest, the model re-measured by the
  probe, simulator results and stills with SHA-256. The gate is sealed and recorded with README.md and
  `docs/automatedtesting.md` updated.

## Files

`MO` = `Packages/ExperiencesRound03/MoireObservatory`.

- `MO/Scene/MoireObservatoryLook.swift`: look, palettes, variety, table, digest, refusals.
- `MO/Scene/MoireLineRule.swift`: width, fade and edge opacity, free of game types.
- `MO/Scene/MoirePartCodes.swift`: codes, states, the change between two settings.
- `MO/Scene/MoireShading.swift`: the CPU twin of colours, fringe and vertex rules.
- `MO/Scene/MoireFootprint.swift`: a depth-tested CPU footprint for the tests only.
- `MO/SceneTests/MoireObservatoryLookTests.swift` and `MoireObservatoryLookProbeTests.swift`.
- `MO/Experience/MoireObservatoryShaders.swift` and `MoireObservatoryLitDrawing.swift`.
- `MO/ExperienceTests/MoireObservatoryLookParityTests.swift`, `MoireObservatoryLitStillTests.swift` and
  `MoireObservatoryLitSafetyTests.swift`.
- `docs/apps/moire-observatory/stills-lit/ios27/`: five PNGs and `SHA256SUMS`.
- Edits: `Packages/ExperiencesRound03/Package.swift` (the scene and experience targets and their tests gain the
  VisualCore products of §Reuse); `.github/workflows/ci.yml` only by the rule of the guardrails; README.md and
  `docs/automatedtesting.md`. The window share is R03-G20-05's change (R9); this gate edits VisualCoreParameters only in
  branch B of the plan.

## Assumptions

- The flat drawing of R03-G22-04 stays as the fallback.
- The authored first view, for the aspect of the view, is the view of all visibility claims. R03-G22-06 adds zoom and
  orbit; the rules follow the camera, but the numbers are proved for the first view only.
- A cut, or an edit that interrupts a change, has nothing that slows a fast back-and-forth. R03-G22-06 must leave at
  least 10 frames between two such cuts (six changes, three flashes in 60 frames), the rule its sibling games received.
- R03-G22-06 decides whether the verdict is drawn before a commit; the look follows the parts it is given.
- The frame budget of the governor is 1/60 s; device thresholds are set in the device campaign. A frame index counts
  sixtieths of a second: R03-G22-06 hands over at most 60 indices a second, also on a faster display, or change, beat
  and flash figures would not hold.
- The variety names came without a description; Q8 gives them their meaning, outside every rules digest.
- A 256-pixel view is the smallest that carries the visibility claim; a phone's view has at least four times as many
  pixels across.
