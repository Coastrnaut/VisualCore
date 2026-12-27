# Feature Specification: R03-G23-05 — Aurora Geode: GLSL lighting and post-processing visual signature

**Feature Branch**: `r03-g23-05-glsl-lighting-and-post-processing-v` (spec directory only; work on `main`)

**Created**: 2026-12-26

**Status**: Clarified and planned (O1 … O5 and R1 … R6 ruled on 2026-12-27, §Clarifications); corrected at the checklist
step; ready for the tasks

**Ledger gate**: R03-G23-05 (migration ledger, game feature of experience R03-G23) · FR-R03G2305-###,
SC-R03G2305-###, T-R03G2305-###

**Input**: the archived R03-G23-05 `/speckit-specify` prompt (round3.md line 24910) with the canonical overrides of the
invocation. Product intent: "Tune internal light sources to project a matching aurora outside crystal." Feature
contract: "Implement original GLSL ES shader pipeline, real renderer hero scenes, safe bloom, adaptive visual quality."
Hero art: "refraction-style caustics across faceted shells; Beveled polyhedra, faceted signed-distance fields, instanced
lattices and faux dispersion." Math foundation: "vertex planes n·x<=d; polytope clipping with epsilon-scaled robust
predicates." Solver basis: "exact discrete state BFS + convex clipping check on candidate action." In this game
(R03-G23-01, committed) 1 … 4 lights stand on lattice points inside a crystal of 4 … 8 facets. Each light sends three
bands along neighbouring compass directions; a band leaves through the facet it meets first, at a corner through two. A
facet's aurora is the set of bands it receives. The judgement is `solved`, `dark(facet, band)` or `stray(facet, band)`.

**Source provenance**: the archived specify prompt (`python3 scripts/planning_index.py prompt --feature R03-G23-05
--stage specify`); the R03-G23 design in `docs/archive/planning/rounds/round3.md` (heading at line 24536; renderer line
"The renderer consumes immutable snapshots and interpolates between previous and current tick"; geometry "generated
bevel prisms, layered facet reflection and gradient interiors"); `docs/catalog/experience-catalog.json` (R03-G23, line
14526, family "Crystal solids", premium); the Aurora Geode targets and specs of R03-G23-01 … 04; the sibling looks
R03-G16-05 (recorded) and R03-G21-05 (specified) as the pattern; the shared code read at HEAD `03ce89613` (§Reuse).

**How figures are marked**: **(S)** read from committed source, a record or a spec; **(C)** computed on 2026-12-26 while
drafting by a light Python model that reads the stored curriculum and follows the rules, the layout and the shading
formulas below; **(E)** estimate or bound by arithmetic. A constant of the look is a proposal unless it is marked (S).
The drafting model is not a file of this directory. The plan step wrote the gate's own model (`g2305`, research.md) and
derived every accepted (C) again; **(M)** marks a figure of that model. Where the two differ, the (M) figure counts and
stands beside the (C) one.

Canonical overrides:

- **Packaging (ADR-0009, Auto-Creator.md §21).** This feature adds sources to the existing `AuroraGeodeScene` and
  `AuroraGeodeExperience` targets of `Packages/ExperiencesRound03` (Package.swift:161 and :175). It adds no app target,
  bundle identifier, XcodeGen scheme, store listing, presenter, registration or `project.yml` link: Aurora Geode becomes
  a registered candidate at R03-G23-10 and is integrated at X-R03-G23. The experience is premium; entitlement comes from
  the shared purchase controller, and nothing here touches it. The source's price, "no IAP" and per-round device text is
  ignored. No advertising of any kind, no network, no tracking.
- **No new renderer.** Everything is drawn through the existing OpenGL ES → ANGLE → Metal path with the shared adapters:
  the keyed lit part drawing and its lifecycle, the shared GLSL library under `GLSL/vc/`, and the shared emissive pass
  with its flash limit. Nothing in `Vendor/angle` or `External/projectm-ios` is touched.
- **Maximal reuse (CLAUDE.md rule 13).** Every piece the earlier looks lifted is used as it is (§Reuse). One piece, the
  red-flash count, is a lift candidate (FR-R03G2305-012). Nothing game-specific moves.
- **Shaders only portray truth.** Gameplay truth is the exact CPU core (R03-G23-01 … 03), serialised apart from the
  render snapshots (R03-G23-04). The look reads the records of one snapshot, or of two snapshots during a step, plus the
  level, the curriculum entry's palette and variety and the presenter's frame index. It never decides an exit, an aurora
  or a judgement and never writes back. No gameplay value is computed in GLSL.
- **Device-only items:** frame time, thermal behaviour, memory and the look on D1 … D3, after ImplementationLock-100.
  **Owner-only items:** none.
- **Runtimes.** iOS 27.2 is this gate's one simulator pass. Every iOS 26.5 run belongs to X-R03-G23.
- **Prior completions (traceability, the last two):**
  - R03-G23-03 (pass, commit `cb09cb5ca`): the stored 100-level curriculum (ag-001 … ag-100). Each entry carries its
    level, its `target` setting, the witness edits, a `palette` (AuroraGeodeCurriculum.swift:320) and three `variety`
    values (:322; `AuroraGeodeCompiler.varietySpec`, AuroraGeodeCompiler.swift:203: causticGlow 0.8 … 1.2, facetSheen
    0.85 … 1.15, shimmerPace 0.9 … 1.1). Palettes: amethyst 26, tourmaline 20, citrine 19, obsidian 18, quartz 17 (C).
    Stored extremes 0.8003 … 1.1976, 0.8520 … 1.1437 and 0.9019 … 1.0985 (C).
  - R03-G23-04 (pass, commit `4add7c198`): `AuroraGeodeSceneCompiler` and `AuroraGeodeSceneCache` build an
    `AuroraGeodeSceneSnapshot` (AuroraGeodeScene.swift:166) with `parts`, `sources`, `verdict`, `readout` and
    `judgement`. The nine part kinds are ground, crystal, panes, lattice, target, source i, fan i, aurora k and verdict
    (:15). The iOS `AuroraGeodeGeometryDrawing` (:39) draws nine flat colour roles. Five scene digests are pinned (debug
    builds) and five flat stills are stored under `docs/apps/aurora-geode/stills/ios27/`.

**The hand-over of R03-G23-04** (its tasks.md, §Hand-overs) and where this spec answers it:

| Handed over | Answered by |
|---|---|
| translucent curtains, with a readability check on ag-021, ag-061, ag-081 and the starts of ag-001 and ag-082 | FR-004, FR-005, SC-003 |
| the pips over the sources, which cannot be read at 256 px | ruling O3, FR-006 |
| the diamond's height | ruling O2, FR-006 |
| the moving fan (clarify Q5, C8 there) | ruling O5, FR-007 |
| the bed's flat top lit with the normal (0, 1, 0) (amendment A2 there) | clarification 2, FR-001 |

FR and SC numbers in tables and running text are short for the full ids.

## Reuse (shared pieces, never forked)

Read at HEAD `03ce89613`; all are used as they are:

| Piece | Where | Use here |
|---|---|---|
| `LitLight`, `LitShading.base`, `specular`, `capLuminance`, `fitted`, `encode`; `vc/lighting.glsl`, `vc/fit.glsl` | VisualCoreShaderSource/LitShading.swift:32, :97, :113, :156, :170, :187 | key, ambient, specular, caps, fit, sRGB |
| `LitShading.lamp`; `vc/lamp.glsl` | LitShading+Lamp.swift:24 | bed, pins, dots |
| `LitShading.levelled(_:luminance:)`; `vc/level.glsl` `vc_litLevelled` | LitShading+Levelled.swift:22 | every colour with a fixed luminance: badges, marks, rods, curtains, lights |
| `GlassShading.tint`, `colour`; `vc/glass.glsl`, `vc/glassfilm.glsl` | GlassShading.swift:55, :65 | slab and panes; every mix of two colours |
| `SurfaceShading.thinFilm`; `vc/surface.glsl` | SurfaceShading.swift:70 | the faux dispersion on the panes, inside the glass |
| `Palette` (sRGB stops, `linearStops`) | VisualCoreParameters/Palette.swift:6, :41 | three band colours, the light and the crystal tint |
| `TravellingWave.gain`; `vc/wave.glsl` | TravellingWave.swift:30 | shimmer of the curtains, drift of the caustics, breathing |
| `RadialGradient`; `vc/radial.glsl`; `RadialBackdropFrame` | RadialGradient.swift:39; RadialBackdropFrame.swift:12 | the backdrop |
| `TickBlend` (`progress`, `restingTick`; `windowShare` once R03-G20-05 has lifted it) | VisualCoreParameters/TickBlend.swift:8 | the reversible step between two settings and its three windows |
| `VertexCode.coded`, `uncoded`, `triangles(of:codes:scale:)`; `Mesh.subMesh(triangles:)`, `Mesh.merged`; `vc/code.glsl` | VertexCode.swift:71, :47; VertexCode+Triangles.swift:26; MeshSelection.swift:14; CurveMeshes.swift:145 | part codes, the curtains and marks as drawn parts, the curtains' triangle order |
| `LitPartDrawing.translucentClasses`; `SphereFraming.farToNear(_:eye:)` | LitPartDrawing.swift:117; SphereFraming+DrawOrder.swift:21 | the translucent curtains and their order |
| `GlowSetting`, `graph(reduceFlashing:)`; `EffectScene.glowWrapped`; `GlowLitScene` | GlowSetting.swift:28, :119; EffectSceneGlow.swift; GlowLitScene.swift | safe bloom and flash limit |
| `LookEncoding`, `LookConstant`, `FieldRangeCheck`, `UniformArrayPadding` | VisualCoreMath, VisualCoreShaderSource | look digest, refusals, uniform arrays |
| `FrameTimeGovernor` | VisualCoreDiagnostics/FrameTimeGovernor.swift:30 | adaptive quality tier |
| `LitProgramSource`, `LitProgramUniforms`, `LitDrawingLifecycle`, `LitPartRenderScene`, `CodedPartCache`, `LitProgramTable` | VisualCoreRendering | programs, uniforms, lifecycle, fallback, cache of coded copies |
| `StillProbe`, `ParityRun`, `ProjectedCoverage`, `FlashCounter` | StillProbe.swift:23; ParityRun.swift:57; ProjectedCoverage.swift:21; FlashCounter.swift:8 | stills, parity, masks, flashes |

`translucentClasses`, `farToNear` and `levelled` (R03-G17-05) and `TickBlend` (R03-G19-05) are committed and stand in
the API baseline. The `far-to-near` and `translucent-27` checks of R03-G17-05 have passed (S). Both lifting gates are
still pending in the ledger on 2026-12-26. This gate's implement re-reads the four contracts at its baseline.

Not used, with the reason: `GhostTrail` of R03-G20-05 (this game has no time line), `HueWheel` and `vc_hueRotate` (the
bands are told by palette colour and glyph, no hue rule), `PolytopeMeshes.edgeTubes` (open tubes, and a glowing edge
would look like a lit facet), the instanced mesh renderer (the pins are one merged part; a second path saves nothing).

## Clarifications

### Session 2026-12-26 (specify; decisions recorded autonomously)

Resolved under the owner's standing delegation. Camera limits, gestures, spoken words, persistence and the presenter
belong to R03-G23-06 … 08. Five further points were ruled at clarify (O1 … O5, session 2026-12-27).

- **C1: Which parts are drawn?** → The snapshot's parts, with one change: the aurora parts are merged and split into two
  drawn parts, `marks` (every curtain's glyph, opaque) and `curtains` (every curtain, translucent). At rest a frame
  holds ground, crystal, panes, lattice, target, 1 … 4 sources, 1 … 4 fans, marks, curtains, verdict and the backdrop:
  at most 17 draw calls. A step adds none, because one fan per light is drawn at any share (§Step shares). The family's
  budget is 32 on every tier (BatchPlanner.swift:122 … :125, S). Rejected: one part per curtain (up to 24 more calls,
  over the budget at the rules bound); translucent parts per facet (curtains of two facets can overlap, so their order
  must be common).
- **C2: How is the scene lit?** → By a key light from above and from the viewer's side: direction (0.35, 0.82, 0.45),
  normalised by `LitLight`. This world has y up (AuroraGeodeSceneCompiler.swift:3). The standard key of the sibling
  looks is (0.35, −0.45, 0.82) (for example ColorVaultsLook.swift:387); with y up it shines from below, and a flat top
  gets the ambient light alone: 0.070 instead of 0.809 (C). The bed is shaded with the normal (0, 1, 0) where the world
  height is at least 0.0999, and with the horizontal direction away from the axis below that, because `Mesh.band`
  smooths its normals across the rim (amendment A2 of R03-G23-04). `LitShading.base` weighs sky against ground by n.z,
  not by height; this stays as it is, since the two ambient colours differ by at most 0.10. Rejected: a second base
  term for y-up worlds; new bed geometry (it would break five pinned digests).
- **C3: How are matched, stray and dark told apart?** → By what stands there, then by pattern, then by light. Matched:
  badge and curtain, both bright. Dark: a badge alone, dim. Stray: a curtain alone, dim and broken into five bars. A
  curtain is matched exactly when its bit is set in the snapshot's aurora mask and in the level's target mask of that
  facet. This adds no secret: badge and curtain already show it by place. Rejected: a red stray curtain (three or more
  stray curtains at once would fill the picture with red); no pattern (brightness alone would carry the state).
- **C4: How opaque is a curtain?** → Like light: dense at the foot, thin at the top. With v = (y − 0.12) ÷ 0.90 the
  opacity is alphaTop + (alphaFoot − alphaTop) · (1 − v)^alphaPower with 0.90, 0.06 (R12) and 2.5. The line of sight to
  a
  badge crosses its own N curtain in its upper half, where the opacity is below 0.35. Rejected: one opacity for the
  whole curtain (0.45 leaves about 1.8 : 1 between badge and bed, E); lower curtains (it changes C2 of R03-G23-04).
- **C5: In which order are curtains drawn?** → By `farToNear` of the curtain centres, over all curtains of the frame.
  The curtains are equal small convex boxes that never touch. The model found 0 wrong orders in 35,367 overlaps, over
  the 100 crystals with every lane occupied, 12 yaws and the pitches 0.35, 0.70, 1.00 and 1.20 (C). The part is rebuilt
  only when the order or the set of curtains changes.
- **C6: What are the "refraction-style caustics"?** → Lines of equal distance to the nearest facet, drawn on the slab
  by its fragment shader, and only where light passes: within traceWidth of a band's path from its source to its exit
  point. The distance is min over the present facets of (d − n · x) ÷ |n|, the level's own planes; it is the "faceted
  signed-distance field" of the prompt. The lines fold at the crystal's inner ridges, as a caustic does. They state no
  rule. The paths come from the records; the lines are decoration and are absent on tier 3, where the soft trace stays.
  Rejected: traced refraction (rays that bend would contradict the straight rays of the rules).
- **C7: What is the "faux dispersion"?** → Two things. A rod starts in the light's colour and turns into its band's
  colour towards the exit, as white light splits into colours. The panes carry the shared thin film, with another
  thickness on each facet. Neither states a rule; the band's glyph does.
- **C8: Which parts glow?** → Five classes, each from a record: a matched curtain, a matched badge, a light source, a
  corner bead, and the ring of a `solved` verdict. All others stay at or below luminance 0.25, below the glow's soft
  start 0.275. Rejected: glowing rods (nine bright lines would hide their own marks).
- **C9: Is red used?** → Only as the shared warning tint on the stray diamond, `tint(steel, red, 0.8)`, whose red share
  R ÷ (R + G + B) is 0.61 in linear light (C). No colour of this look may reach a red share of 0.80, the limit of
  saturated red in WCAG 2.x. So a red flash cannot occur. The largest share of any class colour is 0.68 (C).
- **C10: How does a fragment know its piece?** → By a coded copy through `VertexCode` at scale 64, with runs in the
  merge order of R03-G23-04 and the shared builders' exact vertex counts: panes (the facet k), target (3k + b), source
  (0 the mark, 1 + j pip j), fan (b the rod, 4 + b its glyph, 8 + b its corner bead), curtains and marks (3k + b).
  Ground, crystal, lattice and verdict carry no code; the verdict's kind is a uniform. The largest code is 23.
- **C11: Who shows the verdict?** → `showsVerdict` is a drawing input, true by default, because the snapshot always
  holds the verdict part and R03-G23-07 decides when a player sees it. When it is false, the verdict part is not drawn
  and the mark of the named stray band is an ordinary mark.
- **C12: What does the variety do?** → causticGlow scales the matched curtains' light and the caustics, facetSheen the
  film's share, shimmerPace the length of a step and the beat period, as the pace values of the sibling looks do.

### Session 2026-12-27 (clarify; ruled by the lead under the owner's standing delegation)

Every point is ruled as option A. The other options stay here as rejected alternatives. The requirements state the
result.

- **O1: Where does a curtain's mark stand?** The marks are opaque glyphs at height 1.05. On the E and W facets the lanes
  lie one behind the other as seen by the player, and a mark hides the badge two lanes further away. In the authored
  view 68 of 1,289 matched and 21 of 343 dark badges of the 200 start and target scenes are more than half covered this
  way (C), also when every curtain is translucent. The first level has one: ag-001's target, badge 0 on W.
  - A (ruled): the vertex shader lifts the marks by 0.40 to 1.45. Then 0 badges are more than half covered (C).
  - B: marks at opacity 0.35. No geometry moves, but 16 dark badges stay below 2 : 1 (C), and the marks become faint.
  - C: change the height in the scene compiler. This breaks five pinned digests and stored stills of a recorded gate.
  - *Reason:* only A meets the readability numbers of SC-003, and it leaves meshes, records and pins alone.
- **O2: How does the stray diamond leave its curtain's mark readable?** At its height 1.20 it covers about 54 % of the
  mark (S), and at a stray curtain of the 200 scenes it would hide a badge in 13 of 224 places (C).
  - A (ruled): the diamond becomes a plate under the mark: 1.6 times as wide, its centre at 1.39. The mark on it is
    drawn dark. It hides a badge in 1 of 224 places (C, a flat outline; with its thickness 6, M). Its tips reach under
    the neighbouring lanes' marks, which stay in front.
  - B: lift the diamond over the mark. Even at 2.00 it touches the lifted mark's outline in 28 of 224 places (C; 42, M).
  - C: draw only the diamond's outline. The outline is about 2 px wide at 256 px and is lost at phone distance.
  - *Reason:* A shows "this band is stray" as one sign, and it needs no new shape.
- **O3: How is a light's number read?** The i + 1 pips stand over each other, 0.10 apart; seen from above that is about
  1.3 px at 256 px in ag-001 (E).
  - A (ruled): the vertex shader sets the pips on top of the light as the dots of a die (1, 2, 3 or 4), dark on the
    bright light, on a lattice of 0.09 and 1.25 times as large. The dots of a two and a four stand at least 0.18 apart,
    those of a three, on a diagonal, 0.127. A spacing of 0.18 is 4.2 px in ag-001 and 3.1 px in ag-081 at 256 px, 13 …
    17 pixels on a phone of 390 points at 3 pixels per point (E).
  - B: leave the pips and let R03-G23-06 and 07 name the light when it is selected. The picture alone then fails.
  - C: paint the dots in the fragment shader and hide the pips. This needs a second rule for the same fact.
  - *Reason:* A uses the meshes that exist and keeps the number readable without colour or text.
- **O4: Does the crystal get a translucent upper shell?** Clarify Q1 of R03-G23-04 allows one as a part of this gate.
  - A (ruled): no. The panes stay the low rim (0.55), with film and rim light; the geode stays open.
  - B: a clear shell to 1.02 with opacity 0.15. It lies in front of rods, lights and badges on every line of sight, it
    is not a small convex box, so the exact order of C5 is lost, and it adds a part with new geometry.
  - *Reason:* every fact stands inside or behind that shell, and the order proof is worth more than one reflection.
- **O5: What does a step look like?** C8 of R03-G23-04 rules that an in-between picture shows the aurora of one of its
  two snapshots.
  - A (ruled): three thirds. The changed light's rods draw in to a short stub while the curtains that end fade;
    then the light turns or walks; then the new rods grow while the new curtains rise. The first half shows only
    curtains of the older snapshot, the second half only curtains of the newer one. 22 … 27 frames.
  - B: a cross-fade of both pictures. Two fans of one light would stand there at once, up to six rays.
  - C: turn the whole fan with a matrix. Its rods would end inside or outside the crystal, at no exit point.
  - *Reason:* only A never draws a ray that the rules do not know. Counterexample 2 needs the kept curtains to stay.

### Session 2026-12-27 (plan; six points of the plan and its model, ruled by the lead)

Figures marked "model" or (M) come from the stand-alone model of the plan (research.md). They are predictions.

- **R1: The verdict's frame hides its own badge.** At its built height it covers 3 to 5 of a badge's 9 sample points,
  and 83 of 343 dark badges fall below 2.4 : 1 (model). Ruled: the vertex shader lowers the frame by 0.10 onto the bed,
  like the ring; then none misses (least 2.43 dark, 3.24 matched, model). Meshes and pins stay. Rejected: a frame 1.4
  times as wide (35 still miss) and an exception in SC-003, which would excuse the one badge the player needs most.
- **R2: The caustic lines are flattened by their own cap.** At the centre of a trace both sides of a line reach the cap.
  Ruled: the cap follows the line, 0.04 + 0.06 · t · line; line contrast 1.24 … 1.40 on tiers 0 and 1, 1.15 … 1.24 on
  tier 2 (model), caps of FR-003 kept.
- **R3: The authored camera follows the snapshot's height.** A stray verdict that comes or goes would move kept
  curtains by up to 4.4 px at 1,024 px (model). Ruled: play, steps and safety draws use one camera per level; the
  authored camera stays for stills and SC-003.
- **R4: Window share of a step.** Replaced on 2026-12-27: R03-G20-05 lifts it once as
  `TickBlend.windowShare(_:from:to:)`; this look calls it and has no local form.
- **R5: Albedo of the glass.** 0.30 for slab and panes, the lamp albedo of the sibling looks.
- **R6: The plate** is scaled in width only and keeps its depth of 0.05, so its top (1.415) stays below the mark
  (1.435). At 6 of the 224 stray places it would cover a badge on more than 4 points; the plates of the 200 scenes cover
  none (model).
- **R12: The triangle badge is measured on its own area, and the curtain's top is fainter** (found on iOS 27.2,
  `sim-27-readable-x`: 3 of 48 badges missed). The badge of band 1 is a triangle with inner radius 0.06, so 5 of the 9
  sample points at 0.072 lie beside it. The model counted them as badge; the picture shows the bed there. Measured on
  1,600 equal parts of the triangle the least dark badge (ag-061's start, facet 3) had 2.400 : 1, no margin at all.
  Ruled: a
  triangle is sampled at the centres of its 64 equal sub-triangles, disc and square keep their nine points, "4 of 9
  points" means four ninths; and alphaTop falls from 0.10 to 0.06, which gives at least 2.50 dark and 3.46 matched in
  every view and over a beat (M). Rejected: a softer limit; a smaller ring in the triangle, which measures its middle
  only; signLevel above 0.25, where a sign would begin to glow. The look digest changes.

## Product meaning

The player looks down on an open crystal in the night. Its floor is dark glass inside a low shimmering rim. In it stand
small bright lights, balls that can be moved and blocks that cannot, each with its number on top like a die. Every light
throws three straight rays. They leave it white and take their colour on the way, and under them the floor fills with
fine folded lines, as sunlight does under a glass of water. Where a ray leaves the crystal, an aurora stands outside:
dense and bright at its foot, thinning upwards, with the ray's circle, triangle or square above it. The same signs lie
on the ground where light is wanted. A sign that got its light shines through the curtain in front of it. A sign without
light stays dim. A curtain that nobody asked for is pale and broken into bars. Turning a light does not jump: its rays
draw in, the light turns, and the rays reach out again, while every aurora that does not change stands still. When each
sign shines and no curtain is broken, a ring of light closes around the bed. This feature lights the meshes of
R03-G23-04, adds the translucent aurora, the caustics, the dispersion, the glow and the reversible step, and keeps the
picture safe (no flashing) and affordable on every tier. Nothing in the shading changes what the rules judge.

## User Scenarios & Testing *(mandatory)*

### User Story 1 - A lit geode with an aurora outside it (Priority: P1)

The player sees a dark bed, a glass slab with caustics along the rays, a rim with a spectral film, bright lights with
thin rays, and curtains of light outside the facets, over a palette backdrop that fades to black at the corners.

**Why this priority**: this is the hero art and the game's identity.

**Independent Test**: draw the five stills through the GL path at tier 0 and measure each class over the pixels where it
is in front; compare the GPU shading with its CPU twin on a parity grid.

**Acceptance Scenarios**:

1. **Given** a compiled target scene at tier 0 with shimmer and rhythm 0, **When** it is drawn lit, **Then** lights and
   matched badges in free sight are each brighter in mean luminance than every capped class, rods are brighter than the
   slab, the slab under a ray brighter than the bare slab, and no part is pure black.
2. **Given** a grid of normals, view directions, palettes, codes, states, heights and beats, **When** the GPU shading
   and its CPU twin are evaluated for each class and for the backdrop, **Then** they agree within 2/255 per 8-bit
   channel.
3. **Given** the bed, **When** it is drawn, **Then** its top has one luminance from the near to the far edge (within
   2/255 per channel), where the flat stills of R03-G23-04 show a dome.

### User Story 2 - Every sign is readable through the aurora (Priority: P1)

A lit curtain no longer hides the badge behind it, a mark no longer hides the badge beyond it, and the player can tell
matched, dark and stray on every side of the crystal.

**Why this priority**: without it a match and a stray look alike on the north side (plan R1 of R03-G23-04), and the
puzzle cannot be read.

**Independent Test**: on the host trace every target badge of the 200 start and target scenes to the eye through all
curtains and every opaque piece (rods, marks, lights, dots, beads, pins, panes, slab, plate and frame) and compute its
contrast; on the simulator draw the five check scenes and measure the same badges.

**Acceptance Scenarios**:

1. **Given** any of the 200 scenes in the authored view or with the level camera, **When** a matched badge is composited
   behind its curtains, **Then** its contrast against the bed seen through the same curtains is at least 3 : 1; a dark
   badge has at least 2.4 : 1, and exactly 3 : 1 when nothing stands before it.
2. **Given** two or more curtains on one line of sight, **When** they are drawn, **Then** the farther one is drawn
   first, and the pixel equals the twin's far-to-near composite within 2/255 per channel.
3. **Given** the start of ag-082 (nine matched, two stray), **When** it is drawn in grey, **Then** each stray curtain
   shows its bars, no badge lies in its lane, and the named band's mark is dark on the plate.
4. **Given** any quality tier 0 … 3, **When** scenario 1 is evaluated, **Then** the same numbers hold.

### User Story 3 - Lights, rays, corners and the judgement at a glance, without colour (Priority: P1)

Ball or block, number, three rays with their signs, a bead at a corner spill, and ring, frame or diamond are all read by
shape, count or place.

**Why this priority**: "tune internal light sources" needs the player to see which light sends what where.

**Independent Test**: on the host derive every curtain, badge, rod, bead, dot and verdict state for the start and target
settings of every level and compare them with `AuroraGeodeCrystal.readout` and `physicalJudge`.

**Acceptance Scenarios**:

1. **Given** a snapshot, **When** the states are derived, **Then** the curtain of facet k and band b is present exactly
   when the readout's aurora has that bit, and matched exactly when the level's target has it too.
2. **Given** light i, **When** it is drawn, **Then** i + 1 separate dark dots lie on its top, a locked light is a block,
   and both kinds emit the same light, since a locked light sends its bands too.
3. **Given** the verdict text, **When** it is `solved`, **Then** the ring glows; **when** it is `dark:<k>.<b>`, **then**
   the hollow frame lies on the bed around that badge without glow, and the badge keeps the limits of FR-005; **when**
   it is `stray:<k>.<b>`, **then** the plate lies under that curtain's mark without glow.

### User Story 4 - A reversible step and a safe, breathing light (Priority: P1)

An edit plays as rays drawing in, the light turning or walking, and rays growing. Undo plays the same frames backwards.
The aurora shimmers slowly and never flashes. Reduce Motion cuts steps and stops the beat; Reduce Flashing halves the
glow.

**Why this priority**: the player must see which light changed and what followed; photosensitive safety is not optional.

**Independent Test**: on the host derive every motion uniform for all 311 witness edits, forward and backward; on the
simulator draw one edit both ways, one beat period and the worst alternation, and count flashes per region.

**Acceptance Scenarios**:

1. **Given** a step of N frames, **When** forward frame i and the frame N − i of its undo are derived, **Then** every
   uniform is bit-equal, and the two drawn frames are byte-equal on one runtime.
2. **Given** any frame of a step, **When** it is drawn, **Then** every curtain belongs to the older snapshot in the
   first half and to the newer one in the second half, a curtain that both hold does not change, no rod ends beyond its
   exit point, and the stub stays inside the crystal.
3. **Given** Reduce Motion, **When** the setting changes or frames pass, **Then** the drawing cuts, the beat is held at
   0 and two frames at different frame indices are byte-equal; **given** Reduce Flashing, **then** the glow intensity is
   halved and the shared flash-limit pass runs.
4. **Given** back-to-back edits at the shortest legal step, **When** 180 frames play, **Then** no 8 × 8 region shows
   more than 3 general flashes in any 60 of them, and no pixel is saturated red, so the count of red flashes is 0.

### User Story 5 - Adaptive quality, same picture everywhere, real hero stills (Priority: P2)

On every tier the game keeps its identity and all its facts at a lower cost. The same inputs give the same look, drawing
never changes the game state, and the project keeps real screenshots of the lit scene from the GL renderer.

**Why this priority**: the same app runs on every supported device; the visual regression (R03-G23-09) depends on it.

**Independent Test**: a look digest pinned on the host and iOS 27.2; one frame per tier; the play fingerprint before and
after drawing; five lit PNGs with their SHA-256.

**Acceptance Scenarios**:

1. **Given** the look table, **When** tiers 0 … 3 are drawn, **Then** tier 0 has film, caustic lines, shimmer and glow;
   tier 3 has none of the four, while curtains, opacity, bars, marks, dots, traces, steps and backdrop stay.
2. **Given** the shared governor, **When** frames run over budget or recover, **Then** the drawn tier follows its level
   (shared rule, unchanged); the table's tier count equals `AuroraGeodeSceneDetail.table.count` (4).
3. **Given** the five still settings, **When** the still test runs with the write switch, **Then** five lit PNGs are
   stored with `SHA256SUMS`, and `AuroraGeodePlay.fingerprint` (AuroraGeodePlay.swift:203) is unchanged.

### Edge Cases

- A crystal without cuts (40 levels): four facets; the caustic lines are nested rectangles.
- A side of length 1 (N of ag-061): its three curtains stand 0.08 apart and may overlap those of the next facet in the
  picture; the common order of C5 covers it.
- Two lights send the same band to the same facet: one curtain. When one of them turns away, the curtain stays
  (counterexample 2).
- A band that leaves through a corner: two curtains, one bead, one trace. When it goes, each curtain fades unless
  another light also lights it; the bead and the trace go with their light.
- A turn by one or two steps (53 of 311 witness edits, C): a new ray lies where another ray of the same light was. It
  goes out and comes back with another sign; this is why a step has at least 20 frames (FR-007).
- A half turn (19 edits, C): counter-clockwise, as C8 of R03-G23-04 rules.
- An edit that changes no curtain (21 of 311, C): the rods still draw in and grow.
- Undo, redo and restart: a step between two snapshots like any other; with a restart several lights move at once, each
  on its own straight line.
- A new request while a step runs: the running step jumps to the snapshot it was going to (the newer one, or the older
  one in an undo), then the new step starts. How often this may happen is R03-G23-06's rule (§Assumptions).
- Two snapshots of different level, tier or detail row, N = 0, a given step length of 1 … 19, or Reduce Motion: the
  drawing cuts to the snapshot the step was going to (the newer one, or the older one in an undo).
- Four lights (`r03-g23-wide`), 24 curtains (rules bound): inside the budget of C1 and the uniform bound.
- A certified-impossible level: the judgement line reads `impossible`; the look follows the verdict record, which stays
  physical.
- `showsVerdict` false: no ring, frame or plate; curtains and badges stay as they are.
- A setting without any curtain cannot occur: every light's bands leave somewhere.
- A level outside the curriculum: palette obsidian and variety 1, 1, 1. A variety value outside its range: neutral
  values are drawn, and the throwing initialiser names the refusal.
- An orbited camera (R03-G23-06): the order of C5 holds at the pitches checked; the contrast numbers of SC-003 are
  claimed for the authored view and the level camera only.
- The governor changes the tier while a step runs: both snapshots are taken again at the new detail row and the step
  goes on at its frame. N and the beat stay, because `transitionFrames` and `beatPeriod` are equal on every tier.
- A zero-length normal must not produce NaN; the shared base terms guard it. The bed's side takes (0, 1, 0) on the axis.
- A view-size change, context loss or memory warning rebuilds or releases programs, buffers and glow targets; nothing
  partial is drawn. A glow graph above its memory quota passes the scene through without glow and records the error.
- A shader compile failure: the drawing falls back to the flat `AuroraGeodeGeometryDrawing` (opaque, no step) and
  records the reason. That drawing is not edited here and keeps its own authored camera, so its picture may stand up to
  4.4 px (at 1,024 px) beside the level camera's.
- The codes of a part cannot be built: that part is drawn with `VertexCode.uncoded` and its state set to "none", its
  dimmest case; an aurora that cannot be coded is drawn opaque at 0.22 without bars. The reason is recorded.

## Requirements *(mandatory)*

### Functional Requirements

- **FR-R03G2305-001**: The parts MUST be lit with one directional key light from above (C2), a hemisphere ambient term
  and a specular highlight, in linear light, in GLSL ES 3.00 programs of the experience compiled through the shared
  shader path. Base terms, lamps, levelled colours, glass, film, wave and codes MUST be the shared functions of §Reuse
  with their shared GLSL twins (no game copy). The bed's top MUST be shaded with the normal (0, 1, 0).
- **FR-R03G2305-002**: Each curriculum palette (amethyst, citrine, quartz, tourmaline, obsidian) MUST be one shared
  `Palette` of five sRGB stops: the colours of bands 0, 1 and 2, the light and the crystal tint; and one shared
  `RadialGradient` backdrop with every channel at most 0.05, centred on the projection of the drawing camera's target:
  the snapshot's bounds centre in the authored view, a fixed point of the level in play (R3). Colour is never the only
  signal of an identity or a state (§State cues). No drawn colour may have a linear red share R ÷ (R + G + B) of 0.80 or
  more.
- **FR-R03G2305-003**: The crystal MUST be shaded in fixed capped classes: bed at most 0.05, bare slab at most 0.04,
  slab under a band at most 0.10, panes at most 0.15, pins at most 0.12. The caustic lines MUST lie inside the traces,
  MUST come from the level's facet planes and the records' paths (C6), and MUST be absent on tier 3; the traces stay on
  every tier. The slab's cap MUST follow the line (R2), so that a line stays visible inside a trace: at a trace's centre
  the contrast (L1 + 0.05) ÷ (L2 + 0.05) between a line's brightest and darkest point MUST be at least 1.2 on tiers 0
  and 1 and at least 1.1 on tier 2.
- **FR-R03G2305-004**: Curtains MUST be a translucent class of the shared part drawing with the opacity profile of C4 on
  every tier, drawn after every opaque part, far to near over all curtains of the frame (C5). A matched curtain MUST
  have its band's colour levelled to auroraLevel · causticGlow · breathing; a stray curtain MUST have it levelled to
  strayLevel and be broken into strayBars bars. The shimmer MUST change the opacity only, and by at most 15 %.
- **FR-R03G2305-005**: In the authored view at tiers 0 … 3 and at rest, a matched badge MUST have a contrast of at least
  3 : 1 and a dark badge of at least 2.4 : 1 against the bed seen through the same curtains, (L1 + 0.05) ÷ (L2 + 0.05)
  before the glow, and no badge may be covered by a mark on more than 4 of its 9 sample points, on a triangle four
  ninths of its 64 (R12). In the 200 start and
  target scenes this MUST also hold for the frame and the plate; in another setting the plate, which stands only at a
  stray verdict, may cover a badge (at 6 of 224 stray places, M). The same limits MUST hold with the level camera of
  FR-007 and in a view of 390 × 844. Marks MUST be drawn at height 1.45 (O1) and the verdict's frame on the bed, 0.10
  below its built height (R1).
- **FR-R03G2305-006**: Lights MUST emit at sourceLevel with i + 1 dark dots on top (O3), locked and free alike. A rod
  MUST turn from the light's colour into its band's colour by its arc share and keep the luminance rodLevel. Rod marks,
  curtain marks and dark badges MUST have signLevel. A corner bead MUST exist and glow exactly where the record names
  two facets. The verdict MUST follow its record and `showsVerdict`: ring glowing, frame and plate at signLevel, and the
  mark on the plate at most 0.04 (O2).
- **FR-R03G2305-007**: A step MUST be a shared `TickBlend` between an older snapshot (0) and a newer one (1) of one
  level, tier and detail row (O5), with N = round(transitionFrames ÷ shimmerPace), at least 20, or 0 for a cut; a length
  given by the caller that is 1 … 19 also cuts. An undo runs the same two snapshots from 1 to 0. With p = `progress`:
  rods of a changed light are drawn in for p ≤ 0.25, the light moves or turns the shorter way for 0.25 < p < 0.75, and
  the new rods grow for p ≥ 0.75. Curtains, badges' light, beads, traces and the verdict MUST follow §Step shares. CPU
  meshes and records are never changed. A step, a cut and play MUST use one camera per level, the **level camera** (R3):
  the authored view (yaw 0, pitch 1.0) of the sphere with centre (0, top ÷ 2, 0) and radius hypot(bed radius, top ÷ 2)
  at the view's aspect, with top = max(1.225, 0.99 + 0.10 · (lights − 1)). It depends on no snapshot.
- **FR-R03G2305-008**: Every state (matched, stray, dark, lit weight, rod share, pose, exit points, verdict kind, named
  band) MUST be derived on the CPU from the records of the drawn snapshots, the level, the curriculum entry and the
  frame index, and MUST reach the shader as uniforms; vertices MUST carry the codes of C10.
- **FR-R03G2305-009**: The shading and the vertex motion MUST have a CPU twin evaluated from the same look settings; GPU
  and twin MUST agree within 2/255 per 8-bit channel on a parity grid for every class, the curtains' composite and the
  backdrop, and moved vertices MUST project within 0.5 px of the twin's, on iOS 27.2 here and on iOS 26.5 at X-R03-G23.
- **FR-R03G2305-010**: The frame MUST pass through the shared emissive pass configured from the tier's `GlowSetting`
  with its Reduce Flashing rule; no other post-processing is added. The beat MUST be the frame index modulo
  round(beatPeriod ÷ shimmerPace) frames, never wall-clock time. No region may show more than 3 general flashes or any
  red flash in one second. Reduce Motion MUST cut steps and hold the beat at 0. The tier MUST come from the shared
  `FrameTimeGovernor`. A look table MUST define tiers 0 … 3 and have a SHA-256 digest of its canonical encoding, pinned
  in tests and equal on the host and iOS 27.2.
- **FR-R03G2305-011**: Drawing MUST NOT change the play state and MUST NOT feed back into the rules. GPU objects MUST
  belong to the GL context that made them, be rebuilt after a context loss or resize and released on a memory warning,
  with none leaked; a shader build failure MUST fall back to the flat drawing of R03-G23-04 and record the reason.
  Invalid look settings (§Input schema) MUST be refused with reason code `r3-g23.look`, naming the first bad field in
  the order of the schema. Five lit stills MUST be drawn off screen through the GL path and stored as PNG evidence with
  `SHA256SUMS`.
- **FR-R03G2305-012**: A piece that a second game copies MUST go to VisualCore with a CPU twin where it has GLSL, `///`
  docs, tests, an API baseline update and the seven-step reference regression. The **window share** of a step is
  `TickBlend.windowShare(_:from:to:)`, lifted by R03-G20-05 and called here. Candidate: a **red-flash count** beside
  `FlashCounter`, which counts luminance only (FlashCounter.swift:22); every look needs it, and this gate lifts it when
  a second look asks for the number, until then its test checks the red share of pixels. The plan's copy check compares
  this look with every round-three look before implement.

### State cues (no state by colour alone)

| State | Cue without colour | Light |
|---|---|---|
| Band 0, 1, 2 | circle, triangle, square on ray, curtain and ground; lanes in the order of the fan | its colour |
| Wanted and lit | badge and whole curtain in one lane | both glow |
| Wanted and dark | badge alone | dim |
| Lit and not wanted | curtain alone, broken into five bars | dim |
| Free or locked light | ball or block | equal |
| Number of a light | 1 … 4 dots | dark on bright |
| Where a ray leaves | rod's end and trace; bead at a corner | bead glows |
| Solved | ring around the bed | glows |
| First dark band | hollow square frame on the bed around its badge | no glow |
| First stray band | diamond plate under its mark, mark dark | red tint, no glow |

### Input schema (proposal)

`AuroraGeodeLook` per tier: `tier` (0 … 3); the shared `LitLight`; `bedAlbedo` (0 … 1), `bedCore` (0 … 1), `slabTint` (0
… 1), `traceCore` (0 … 1), `traceWidth` (0.05 … 0.5), `causticPitch` (0.05 … 0.5), `causticSharp` (1 … 16),
`causticShare` (0 … 1), `filmMin` and `filmMax` (nm, 100 … 1,000, min < max), `filmIndex` (1.2 … 2.0), `filmShare` (0 …
1), `signLevel`, `rodLevel`, `strayLevel` (0.1 … 0.25), `badgeLevel`, `sourceLevel`, `beadLevel`, `ringLevel`,
`auroraLevel` (0.55 … 0.80), `alphaFoot` (0.5 … 1), `alphaTop` (0 … 0.4, below alphaFoot), `alphaPower` (1 … 4),
`strayBars` (3 … 8), `barShare` (0.3 … 0.7), `shimmer` (0 … 0.15), `rhythm` (0 … 0.05), `beatPeriod` (60 … 720 frames),
`transitionFrames` (0 or 22 … 60), five palettes, five backdrops, the shared glow setting or nil. Each refusal names the
field: a non-finite value, a value outside its range, filmMin not below filmMax, alphaTop not below alphaFoot, a wrong
number of palettes, stops or backdrops, a palette with a red share of 0.80 or more ("palette.<name>.<stop>"), a backdrop
channel above 0.05 ("backdrop.<name>.<channel>"), a glow soft start not above 0.25 ("glow.softStart"), a variety value
outside its range ("variety.<name>"), codes that cannot be built ("codes.<part>").

Drawing inputs, not look fields: one snapshot, or two with a `TickBlend`; the level; the palette name and the three
variety values; the frame index; the eye; `showsVerdict`; Reduce Motion and Reduce Flashing.

Constants of the twin (one owner, read by the GLSL, linear light): frosted (0.90, 0.92, 0.95), steel (0.78, 0.80, 0.85),
slate (0.10, 0.11, 0.13) and red (1.0, 0.20, 0.15), as in the sibling looks (S); caps: bed 0.05, slab 0.04, trace 0.10,
panes 0.15, pins 0.12, dark 0.04, signs 0.25; glass albedo 0.30 (R5), rim power 2.5 and rim intensity 0.35; film edge
power 0; glow threshold 0.55. Motion: mark lift 0.40, plate lift 0.19 and plate scale 1.6 (width only, R6), dot height
0.84, dot offset 0.09, dot scale 1.25, stub radius 0.45, frame drop 0.10 (R1). These 24 constants are encoded in this
order. The lamp albedo 0.30 and core of pins and dots and the tint shares 0.35, 0.5 and 0.8 stand in §Surface classes
and are not encoded, so a change of one does not change the digest; `palettesMatchTheSpec` compares them. Read from the
scene compiler and not encoded: curtain foot 0.12 and height 0.90, light height 0.65, rod start 0.28, bed top 0.10 (S).

Proposed values: light key (0.35, 0.82, 0.45), intensity 0.9, sky (0.10, 0.11, 0.14), ground (0.03, 0.03, 0.04),
specular 48 / 0.35 (all but the key as in the sibling looks, S). bedAlbedo 0.25, bedCore 0.33, slabTint 0.5, traceCore
0.6, traceWidth 0.18, causticPitch 0.16, causticSharp 4, causticShare 0.6; film 240 … 480 nm at index 1.45; signLevel
0.25, rodLevel 0.25, strayLevel 0.22; badgeLevel 0.70, sourceLevel 0.62, beadLevel 0.62, ringLevel 0.66, auroraLevel
0.74; alphaFoot 0.90, alphaTop 0.06, alphaPower 2.5; strayBars 5, barShare 0.5; beatPeriod 240; transitionFrames 24.
Backdrop inners: amethyst (0.022, 0.012, 0.034), citrine (0.034, 0.024, 0.008), quartz (0.018, 0.022, 0.028), tourmaline
(0.006, 0.028, 0.018), obsidian (0.010, 0.012, 0.022); outer (0.002, 0.002, 0.004), radius 1, falloff 1.5.

| Palette (sRGB) | Band 0 | Band 1 | Band 2 | Light | Crystal | Linear luminance (C) |
|---|---|---|---|---|---|---|
| amethyst | 0.72, 0.56, 1.00 | 1.00, 0.62, 0.86 | 0.56, 0.80, 1.00 | 1.00, 0.95, 0.88 | 0.62, 0.48, 0.86 | 0.369, 0.509, 0.562, 0.903, 0.264 |
| citrine | 1.00, 0.82, 0.36 | 1.00, 0.60, 0.42 | 0.78, 0.94, 0.52 | 1.00, 0.97, 0.86 | 0.90, 0.72, 0.36 | 0.677, 0.451, 0.760, 0.931, 0.516 |
| quartz | 0.70, 0.88, 1.00 | 1.00, 0.76, 0.80 | 0.80, 1.00, 0.84 | 1.00, 1.00, 0.96 | 0.78, 0.82, 0.90 | 0.703, 0.641, 0.892, 0.994, 0.635 |
| tourmaline | 0.42, 0.94, 0.70 | 1.00, 0.56, 0.70 | 0.98, 0.86, 0.48 | 0.96, 1.00, 0.92 | 0.36, 0.74, 0.60 | 0.685, 0.441, 0.725, 0.969, 0.408 |
| obsidian | 0.50, 0.70, 1.00 | 0.46, 0.92, 0.86 | 1.00, 0.70, 0.52 | 0.92, 0.96, 1.00 | 0.42, 0.46, 0.60 | 0.438, 0.681, 0.550, 0.900, 0.182 |

| Tier | Film share | Caustic share | Shimmer | Rhythm | Glow (threshold, knee, intensity, radius, quality) |
|---|---|---|---|---|---|
| 0 | 0.40 | 0.60 | 0.15 | 0.05 | 0.55, 0.5, 1.0, 8, half |
| 1 | 0.40 | 0.60 | 0.15 | 0.05 | 0.55, 0.5, 0.9, 6, half |
| 2 | 0.25 | 0.40 | 0.10 | 0.05 | 0.55, 0.5, 0.8, 4, quarter |
| 3 | 0 (none) | 0 (none) | 0 (none) | 0.05 | none |

The glow column is that of the sibling looks (S); half and quarter are the shared setting's quality 0 and 1. With the
variety applied, a step has 22 … 27 frames (stored paces give 22, 23, 24, 25, 26 and 27 in 12, 18, 24, 20, 24 and 2
levels) and a beat period 218 … 267 frames (stored 218 … 266) (C).

### Surface classes (proposal)

With base = `LitShading.base`, spec = `LitShading.specular` as a grey, lamp(c, a, k) = `LitShading.lamp`, glass(c) =
`GlassShading.colour` of the tint c with albedo 0.30 (R5), the glass rim and no film, cap(x, m) =
`LitShading.capLuminance`, tint = `GlassShading.tint`, lev(c, l) = `LitShading.levelled`, c_b band b's stop, light and
crystal the fourth and fifth stop, and breath = `TravellingWave.gain`(1, 0, 1, rhythm, 0, beat, period):

| Part | Class | Colour before fit and encode |
|---|---|---|
| ground | bed | cap(lamp(slate, bedAlbedo, bedCore), 0.05) |
| crystal | slab, trace weight t | cap(glass(tint(slate, crystal, slabTint)) + t · line · traceCore · trace colour, 0.04 + 0.06 · t · line) |
| pane of facet k | pane | cap(`GlassShading.colour`(crystal, albedo 0.30, film of filmMin + (filmMax − filmMin) · k ÷ 7 nm with the share filmShare · facetSheen), 0.15) |
| pin | pin | cap(lamp(frosted, 0.30, 0.10), 0.12) |
| badge, lit weight w | badge | lev(c_b, signLevel + (badgeLevel · breath − signLevel) w) |
| source mark | light | lev(light, sourceLevel · breath) |
| source dot | dot | cap(lamp(slate, 0.30, 0), 0.04) |
| rod at arc share s | rod | lev(tint(light, c_b, s), rodLevel) |
| rod mark, curtain mark | sign | lev(c_b, signLevel); on the plate cap(lamp(slate, 0.30, 0), 0.04) |
| corner bead | bead | lev(tint(light, c_b, 0.5), beadLevel · breath) |
| curtain, matched | aurora (translucent) | lev(tint(c_b, light, 0.35 v), auroraLevel · causticGlow · breath) |
| curtain, stray | stray (translucent) | lev(c_b, strayLevel), opacity 0 in the gaps |
| verdict ring, share q | ring | lev(light, 0.05 + (ringLevel · breath − 0.05) q) |
| verdict frame | frame | lev(frosted, signLevel) |
| verdict diamond | plate | lev(tint(steel, red, 0.8), signLevel) |
| backdrop | backdrop | `RadialGradient.color(at: q)` |

- **Trace and lines.** For a slab point x, t is the largest over the bands of clamp(1 − dist(x, path) ÷ traceWidth, 0,
  1) squared, and the trace colour is that band's rod colour at the nearest point. With e the distance to the nearest
  facet (C6), line = 1 − causticShare · causticGlow′ · (1 − (0.5 + 0.5 cos(2π (e ÷ causticPitch −
  drift)))^causticSharp), where drift = beat ÷ period and causticGlow′ = min(causticGlow, 1 ÷ causticShare). At
  causticShare 0 line is 1.
- **Curtain opacity.** α(v) of C4 times `TravellingWave.gain`(1 − shimmer ÷ 2, shimmer ÷ 2, 1, 0, lane position, beat,
  period), which stays in (1 − shimmer) … 1. At rest with beat 0 the test scenes use shimmer 0 where a number is claimed
  for the profile alone. Bars of a stray curtain: fract(v · strayBars) < barShare is drawn, the rest has opacity 0.
- **Opacity after encode.** A curtain's fragment is fitted, encoded and then multiplied by its opacity
  (contracts/translucent.md of R03-G17-05, semantics 4). It adds no light: a composite is at most as luminous as the
  brighter of curtain and background (S). So a curtain glows at its foot and not at its top (§Model predictions).
- **Step shares.** With r = 1 − clamp(p ÷ 0.25, 0, 1), m = clamp((p − 0.25) ÷ 0.5, 0, 1) and g = clamp((p − 0.75) ÷
  0.25, 0, 1): a changed light stands at older + (newer − older) · m, its aim angle turned by m times the shorter turn.
  Its older rods are drawn to the length stub + (full − stub) · r while p < 0.5, its newer ones with g from p = 0.5 on;
  the stub reaches 0.45 from the light's centre. Curtains and marks that only the older snapshot has are weighted by r,
  those that only the newer one has by g, those of both by 1. Corner beads and traces belong to a light: those of a
  changed light are weighted by r while p < 0.5 and by g from there on, those of an unchanged light by 1. A weight
  multiplies a curtain's opacity, and a trace's t before the largest is taken; marks and beads scale about their centre.
  A badge's light w is the weight of its curtain. The verdict is the older snapshot's for p < 0.5, then the newer one's,
  with the share r and g; a verdict that is equal in both snapshots stays with share 1. Frame and plate scale about
  their centre by the share. The ring keeps its size, and its luminance rises with the share out of the bed's 0.05
  (class table). At share 0 no verdict is drawn, and a mark is dark only while its plate is drawn.
- Every class is then `LitShading.fitted` and `LitShading.encode`.

**Glow table.** At rest every glowing class lies in 0.55 … 0.96, every other one at or below its cap:

| Class | Lit when | Luminance over a beat (C) | Otherwise |
|---|---|---|---|
| matched curtain (before opacity) | aurora bit and target bit | 0.5624 … 0.9324 | stray 0.22 |
| matched badge | the same | 0.665 … 0.735 | dark 0.25 |
| light source, corner bead | always; a spill in the record | 0.589 … 0.651 | absent |
| verdict ring | record `solved` | 0.627 … 0.693 | absent |
| every other class | never | — | at most 0.25 |

**Draw order.** Backdrop (depth writes off); opaque parts in the order ground, crystal, panes, lattice, target, sources,
fans, marks, verdict; then the curtains, translucent, far to near. Blending is the shared class's: premultiplied, depth
test on, depth writes off, back faces culled.

**Canonical encoding (proposal).** Six lines (contracts/look.md §Canonical encoding): "ag-look 1"; the word `constants`
and the 24 constants of §Input schema (`LookEncoding`); then one line per tier: the tier, the light's fields, the 29
fields in the order of the input schema, all stops of the five palettes, then all five backdrops, both in the order
amethyst, citrine, quartz, tourmaline, obsidian (the order of `varietySpec`), and the glow's fields, or the word `none`
on tier 3. Every line ends in LF. The digest is the SHA-256 of the text; the model predicts `605423a7…0ad07d` (M).

### Nonfunctional guardrails

- Determinism: no time, randomness, seed or noise; the only clocks are the step's frame (`TickBlend`) and the beat, both
  counted in presenter frames; equal inputs give equal pixels on one runtime.
- Cost: states O(sources + facets) per snapshot; a frame of a step changes uniforms only; the merged aurora is rebuilt
  when its set or its order changes. At most 17 draw calls of 32, at rest and in a step (C1).
- Portability: GLSL ES 3.00 through the shared expansion, no new extension, plain uniforms, at most 32 uniform vectors
  per program without `u_mvp`; the slab's program is the largest at 25 by hand count (contracts/shaders.md), and a test
  counts them all. Loop bounds are constants (12 bands, 8 facets, 24 curtains, 4 lights).
- Memory: beside the R03-G23-04 meshes, coded copies of at most 30,441 vertices on row 0 at the rules bound: the scene's
  18,981 (S), the aurora a second time (10,032) and four more fans (1,428); 974 kB at 32 bytes each (E). All released on
  a memory warning.
- Test time: new host suites at most 30 s; CI group h holds Aurora Geode alone (last mirror 132 s, S) and stays below
  the 432 s warning line. No soak, no long replay.

### Key Entities

- **AuroraGeodeLook / AuroraGeodeLookTable**: the look of one tier; the four tiers and their digest.
- **AuroraGeodePalette / AuroraGeodeVariety**: the five palettes by curriculum name; the entry's three checked values.
- **AuroraGeodePartCodes**: the coding rules, the split of the aurora into marks and curtains, and the curtains' order.
- **AuroraGeodeStep**: a shared `TickBlend` with the three window shares and the pose of each light.
- **AuroraGeodeStateUniforms**: every state of FR-008 from one or two snapshots.
- **AuroraGeodeShading (CPU twin)**: each class's colour, the curtains' composite, the backdrop and the moved vertices.
- **AuroraGeodeLitDrawing** (iOS): draws the snapshots lit through the glow, or falls back to the flat drawing.

## Success Criteria *(mandatory)*

### Measurable Outcomes

- **SC-R03G2305-001**: GPU shading equals its CPU twin within 2/255 per channel over a 64 × 64 grid for each of the 19
  surface cases (bed, bare slab, slab under a band, pane, pin, dark badge, matched badge, light, dot, rod, sign, bead,
  matched curtain, stray bar, stray gap, dark mark, ring, frame, plate) and the backdrop in 5 palettes (24 grids), and
  for the composite of one and two curtains over 8 known backgrounds; moved vertices project within 0.5 px of the twin's
  in a view of 1,024 × 1,024 px; on iOS 27.2.
- **SC-R03G2305-002**: In 5 of 5 tier-0 still scenes, drawn again at 1,024 × 1,024 px with shimmer and rhythm 0 and
  measured before the glow over masks of at least 4 px outside every curtain, lights, beads, ring and matched badges
  each have a higher mean luminance than rods and signs, these than the slab under a ray, and this than the bare slab,
  where "under a ray" means a trace weight t above 0.25; no opaque part has a pure black pixel; the bed's top differs by
  at most 2/255 per channel between its nearest and farthest pixel. A class with a smaller mask is printed as skipped; a
  class skipped in all five scenes fails the test. In the twin the line contrast of FR-003 holds for the 5 palettes at
  causticGlow 0.8, 1.0 and 1.2.
- **SC-R03G2305-003**: Readability. In the twin, with every opaque piece as an occluder (a hidden sample point counts as
  1 : 1), over the 200 start and target scenes and tiers 0 … 3 at causticGlow 0.8 and 1.2, 1,289 of 1,289 matched badges
  reach at least 3.0 : 1 and 343 of 343 dark badges at least 2.4 : 1 (mean of the sample points of R12), and 0 badges
  are covered
  on more than 4 points by a mark, the frame or the plate. At tier 0 the same holds with the level camera, over 12
  phases of a beat with shimmer and rhythm on, and in a view of 390 × 844. On iOS 27.2, in the authored view at 1,024 ×
  1,024 px, the targets of ag-021, ag-061 and ag-081 and the starts of ag-001 and ag-082, before the glow and with
  shimmer and rhythm 0, meet the same two limits for every badge, measured against the same frame drawn without the
  target part. They hold 9, 14 and 13 matched, 3 dark and 9 matched badges, in this order (C).
- **SC-R03G2305-004**: 100 % of the coded vertices of the 200 scenes decode to their piece; 100 % of the curtain, badge,
  bead, dot and verdict states equal the rules' (targets: 816 matched, 0 dark, 0 stray; starts: 473, 343, 224; C); in
  every sampled overlap of two curtains (35,367 in the drafting model, C5) the drawn order is far to near.
- **SC-R03G2305-005**: For all 311 witness edits and N in 20 … 27, forward frame i and the undo's frame N − i give
  bit-equal uniforms; 2,274 kept curtains have weight 1 in every frame, 350 ending ones are 0 from p = 0.25 on and 469
  new ones are 0 up to p = 0.75 (counts C); no stub vertex leaves the crystal; at p = 1 every moved vertex equals the
  resting drawing of the newer snapshot within 1e-12; the level camera is equal for every setting of a level, so a kept
  curtain projects to the same place in every frame. ag-021's second edit at N = 22, drawn with the level camera, is
  byte-equal in both directions at frames 4, 11 and 18 on iOS 27.2.
- **SC-R03G2305-006**: Safety. Over one beat period at 128 × 128 px of ag-021's target, and over 180 frames alternating
  without a rest between the settings before and after ag-021's second edit at N = 20 with the level camera (2 curtains
  end, 5 begin, 4 stay; C), no 8 × 8 region shows more than 3 flashes in any 60-frame window by the shared counter, and
  0 pixels with a linear luminance of at least 0.01 have a red share of 0.80 or more. The 180 frames repeat the 21
  frames of the step forward and mirrored (byte-equal by SC-005), so 21 are drawn. The alternation's largest region
  change is printed and at least 0.1 (0.138, M), so the counter had something to count. With Reduce Motion two frames at
  different indices are byte-equal and an edit cuts; Reduce Flashing runs the flash limit and leaves 0.3 … 0.7 of the
  glow band's gain.
- **SC-R03G2305-007**: Glow and robustness. In 5 of 5 tier-0 still scenes at 1,024 × 1,024 px the glow raises the mean
  linear luminance of the 4-px band outside the glowing silhouettes (the five classes of C8, a matched curtain with its
  whole height) by at least 0.02; at tier 3 by less than 0.005; backdrop pixels farther than 16 px from every part stay
  below 5 % luminance. The look digest is equal on the host and iOS 27.2; at least 12 invalid looks are refused with
  `r3-g23.look`, each naming its field; a forced shader failure draws the flat fallback; 0 leaked GPU objects; 0 changes
  to the play fingerprint; the five scene digests of R03-G23-04 are unchanged; each of the 3 counterexamples is caught
  by a named test.
- **SC-R03G2305-008**: Five lit stills of 256 × 256 px are stored with `SHA256SUMS` on iOS 27.2 and looked at one by
  one; at 1,024 × 1,024 px the 1, 2 and 3 dots of ag-081's lights are counted as separate dark regions of at least 9
  pixels each. Every program uses at most 32 uniform vectors, a frame at rest or in a step at most 17 draw calls. CI
  group h stays below 432 s. This gate adds no line to the API baseline. GPU cost is measured on devices only.

## Model predictions

Predictions over the committed resource, not measurements: (C) from the drafting model unless marked, (M) from the
plan's model, which counts every opaque piece as an occluder and has the exact bounding spheres and glyph outlines
(research.md). Curtains are boxes without bevels in both. In the drafting model the marks are discs and the bounding
sphere is an approximation (centre height 0.532).

**Readability in the authored view** (200 scenes; contrast is the mean of 9 points per badge; (M) rows
"as specified" follow R12, the rows above them the drafted alphaTop of 0.10 and nine points):

| Variant | Matched below 3 : 1 (of 1,289) | Least | Dark below 2.4 : 1 (of 343) | More than half under a mark |
|---|---|---|---|---|
| opaque curtains, marks at 1.05, badge light 0.25 (R03-G23-04) | 508 | 1.00 | 29 (least 1.00) | 68 + 21 |
| translucent, marks at 1.05, badge light 0.70 | 55 | 1.00 | 21 (least 1.00) | 68 + 21 |
| translucent, marks at 1.45, badge light 0.25 | 507 | 1.94 | 0 (least 2.44) | 0 |
| translucent, marks at 1.45, badge light 0.70, no verdict part | 0 | 3.50 | 0 (least 2.44) | 0 |
| the same on a 390 × 844 view | 0 | 4.08 | 0 (least 2.43) | 0 |
| with every opaque piece, frame at its built height (M) | 0 | 3.49 | 83 (least 1.89) | 0; 12 under the frame |
| with every opaque piece, frame on the bed, before R12 (M) | 0 | 3.24 | 0 (least 2.43; 2.400 on the area of a triangle) | 0 |
| **with every opaque piece, frame on the bed, as specified (M)** | **0** | **3.49** | **0** (least 2.50) | **0** |
| as specified, level camera (M) | 0 | 3.50 | 0 (least 2.50) | 0 |
| as specified, level camera, over a beat (M) | 0 | 3.47 | 0 (least 2.50) | 0 |
| as specified, 390 × 844 view, authored camera (M) | 0 | 4.08 | 0 (least 2.53) | 0 |

All translucent rows use the opacity of C4. 31 of the 343 dark badges stand behind a curtain of another lane and lie
between 2.44 and 3; the others have 3.0. With the frame on the bed a named badge can lose a sample point to it: the
least in ag-001's start is 2.87 (M). Without the badge's own light 507 matched badges stay below 3 : 1, which is why a
lit badge glows (C8).

- **Curtain over the bed**, composite luminance at v = 0, 0.2, 0.4, 0.6 and 0.8: 0.505, 0.256, 0.139, 0.087 and 0.068 at
  the lowest level (0.592); 0.746, 0.351, 0.174, 0.100 and 0.073 at the highest (0.888). So the lower fifth of a curtain
  passes the soft start 0.275, and only strong curtains pass the threshold 0.55 at their foot.
- **Rays**: a rod has 3.3 : 1 against the bare slab and 2.0 : 1 against the brightest trace (E).
- **Aurora per scene**: at most 15 curtains in a stored setting, at most 16 in the union of a step. Over the 311 edits
  2,274 curtains stay, 469 begin and 350 end; 155 edits have both kinds, 21 neither.
- **Stub**: the least distance from an interior point to a facet is 0.7071, against the stub's 0.45. The crystal is
  convex, so this also holds along a step.
- **Flash bound (E)**: in one step a region can get darker once and brighter once. 60 frames hold at most three steps of
  20 frames, so at most 7 changes with a cut-off one: 3 flashes. Stored paces give at least 22 frames. The model counts
  2 in the worst 60 of 180 frames, with a largest region change of 0.138, and none in a beat, with 0.017 (M).
- **Red share**: at most 0.68 over all bands, palettes and levels after the fit; the warning tint 0.61.
- **Still levels** (palette; causticGlow, facetSheen, shimmerPace; N): ag-001 quartz (0.8006, 0.8636, 1.0677; 22),
  ag-021 obsidian (0.9955, 0.9686, 1.0709; 22), ag-041 amethyst (0.8030, 1.0167, 0.9351; 26), ag-061 quartz (0.8515,
  0.9620, 0.9138; 26), ag-081 quartz (0.9069, 1.0855, 0.9898; 24).
- **Glow band (M)**: 0.0333, 0.0303, 0.0280, 0.0281 and 0.0263 for the five stills in level order, against a limit of
  0.02. The margin is small: a sibling's ray cast was 1.2 to 3 times too bright. A miss is explained and goes to the
  lead; no level is raised without a ruling.
- **Bed and occluders (M)**: the bed's whole top varies by at most 1.85/255. Rods, lights, dots, beads, pins, panes and
  slab hide no sample point of any badge.
- **Not predicted**: 8-bit parity, real uniform counts, pixel areas and band gain of the iOS 27.2 renderer, and test
  times. The simulator run measures them.

## Lessons applied up front

From the looks R03-G16-05 … R03-G21-05 and the hand-over of R03-G23-04:

- **Readability needs a number and all occluders.** The hidden-badge study of R03-G23-04 counted curtains only; the
  marks hide 89 badges more. The plan's model added all other opaque pieces and found that the verdict's frame hid its
  own badge (R1).
- **Class order and glow need pixels**: they are measured on unstored 1,024 px draws; stored stills stay at 256 px.
- **A flash check needs something that can flash**, and it prints the largest region change.
- **Digests of floating-point meshes are compared in debug builds only.** The look digest is text and holds in both.
- **Codes fail per part**, and that part's state uniform is written in its own draw.
- **The adapter of a later gate must declare four `qualityTiers`**; that gate tests it against this table.
- **Scene pins stay.** Nothing here edits the three files of `AuroraGeode/Scene` of R03-G23-04.
- **Probes print every promised field**: `PROBE ag-look-digest <hex>`; `PROBE lit-still <id> <runtime> sha256=<hex>`;
  `PROBE badge-contrast <id> <setting> <facet>.<band> <state> <ratio>`; `PROBE contrast-least <state> <tier> <ratio>
  <count>`; `PROBE lit-order <id> <class> <mean> <pixels>` or `skipped`; `PROBE glow-band <id> <tier> <gain>`; `PROBE
  flash <sequence> <max> <largest change>`; `PROBE red-share <sequence> <max>`; `PROBE codes <vertices> <mismatches>`;
  `PROBE curtain-order <pairs> <mismatches>`; `PROBE reversible <pairs> <mismatches>`; `PROBE uniform-vectors <program>
  <count>`. The probe suite never fails; the tests assert.
- **Simulator route.** Package tests on iOS 27.2 run from an export outside the documents folder, built once, each run
  under 540 s. System accessibility audits wait for the device campaign. No clock assertion on CI.

## Replay, invalid actions, UI and limits

- **Replay strategy**: a replay (R03-G23-02, `AuroraGeodeReplay`) gives a setting per edit; each is compiled by the
  cache and drawn with the same look, the beat of its frame index and the blend of its frame. Tested: the witness moves
  of the five still levels, played through a new `AuroraGeodePlay`, reach the settings that draw their stills byte for
  byte, and the uniforms of all 311 edits forward and backward. The rest is bounded by argument, because the look is a
  pure function of records, look, step, beat and eye. The visual replay golden (seed `11a4807c47d0`) is R03-G23-09's.
- **Response to invalid action**: refused by the rule kernel (`ActionRejected`, AuroraGeodePlay.swift:56); the picture
  shows the unchanged state and no step starts. A setting that is no board is refused by the scene compiler
  (`r3-g23.scene`), an invalid look with `r3-g23.look`, both before any GL call.
- **UI behaviour**: no controls and no text. Step requests, frame index, `showsVerdict`, Reduce Motion and Reduce
  Flashing come from the presenter (R03-G23-06/07) and are inputs here.
- **Limits**: glow intensity at most 1.5; beat period 60 … 720 frames; steps 0 or at least 20 frames; 24 curtains, 12
  rods, 4 lights, 8 facets; four tiers.
- **Accessibility**: §State cues; Reduce Motion cuts and holds the beat; Reduce Flashing halves the glow. Touch, focus
  and spoken descriptions are R03-G23-06/07's.

## GL-still acceptance (code-only procedural art)

- **Stored (five, tier 0, at rest, beat 0, 256 × 256, `docs/apps/aurora-geode/stills-lit/ios27/` with `SHA256SUMS`)**:
  the targets of ag-001, ag-021, ag-041, ag-061 and ag-081, the levels of R03-G23-04's flat stills. They hold the
  palettes quartz, obsidian and amethyst.
- **Drawn and measured but not stored**: the measuring draws at 1,024 × 1,024; the starts of ag-001 (`dark:4.0`, frame)
  and ag-082 (`stray`, plate, tourmaline); ag-021's second edit at frames 4, 11 and 18, both ways, with the level
  camera; one citrine target. With the write switch the two starts are written beside the five stills in the export, so
  that they can be looked at; only the five are copied. Stills and check scenes use the authored camera of their
  snapshot.
- The PNGs are read back from the GL framebuffer after the final pass, never mock-ups. Simulator frames are never device
  evidence. Byte equality across runtimes is not asked for.
- **Originality and content**: shaders and look are written in code over the shared library; no asset, texture, font or
  third-party shader; no generated or purchased art; no network, purchase, tracking or advertising code.

## Counterexamples (real cases the look must catch)

1. **Translucent is not enough.** In ag-001's target `1.2/4` all three bands reach W and the level is solved. The square
   mark of band 2 stands two lanes south of the circle badge of band 0 and covers all 9 of its sample points in the
   authored view (C). A look that only makes the curtains translucent shows the first level of the game, solved, with a
   missing sign. The marks are lifted, and the test counts marks as well as curtains.
2. **An aurora that blinks although nothing changed.** ag-021's second edit turns light 1 from aim 7 to 4. Band 0 of S
   is also lit by light 0, so its curtain must stand still while light 1's rods draw in. A step that fades "the moved
   light's curtains" puts it out and lights it again. 2,274 curtains stay over the 311 edits (C); each has weight 1 in
   every frame.
3. **A bed lit from below.** With the sibling looks' standard key (0.35, −0.45, 0.82) every flat top of this y-up scene
   gets only 0.070 of light instead of 0.809 (C), and with the mesh's own normals the bed looks like a dome whose far
   side is black (amendment A1 of R03-G23-04). The test measures the bed's nearest and farthest pixel.

## Impossible states

A tier outside 0 … 3; a glow intensity above 1.5; a step of 1 … 19 frames; a curtain of neither snapshot, or of the
older one in the second half of a step; a kept curtain whose weight is not 1; a rod beyond its exit point; a stub
outside the crystal; a turn the longer way round; a forward and a mirrored frame that differ; a glowing stray curtain,
dark badge, rod, frame or plate; a badge that glows without its curtain; a whole stray curtain or a matched one with
bars; a light without its dots; a locked light drawn darker than a free one; a caustic line outside a trace; a colour
with a red share of 0.80; a near curtain drawn before a far one; a step whose camera depends on a snapshot; a dark mark
without its plate; an undo that cuts to the newer snapshot; a code past its part's runs; a lit frame that changes the
play fingerprint or a scene digest; a look digest that differs between platforms; a GPU object kept after release.

## Rejection as a duplicate

This feature is rejected if it duplicates a shared piece of §Reuse, the R03-G23-04 scene compiler, cache or flat
drawing, or a lit look under a new name; if it defines its own blend, cull, sort, easing or glow; or if it keeps a
piece that a second game copies. Its own are the aurora that is dense at its foot and lets the signs shine through,
the caustics from the crystal's own planes, the rays that take their colour on the way, and the step that draws light
in and out. Not Photon Orchard's bent beams between prisms, not Color Alchemy Spires' tubes that change hue at discs,
not Color Vaults' pools in nested rooms, not Phase Garden's glass heads. Geode Locksmith (R03-G25) has no look yet;
its gate must differ from this one.

## Exit gates

- Preconditions: R03-G23-04 is recorded (it is, `4add7c198`); the API baseline holds `translucentClasses`, `farToNear`,
  `levelled` and `TickBlend` (it does). Their gates R03-G17-05 and R03-G19-05 are pending on 2026-12-27; their records
  are asked for before this gate is recorded, not before it starts. `TickBlend.windowShare` (R03-G20-05) must be in HEAD
  before the look is installed.
- Specify, clarify, plan, checklist, tasks, analyze, implement and converge run with their skills; converge repeats
  until nothing is appended.
- Run-checks (exact argvs in the plan), among them: `probe`, `host-look` and `host-look-a2` (two agreeing runs before
  the digest is pinned), `host-look-pin`, `host-scene` and `ag-scene-pins` (the five scene digests unchanged),
  `sim-build-27-x`, `sim-27-look-x` (parity, digest, uniform vectors), `sim-27-readable-x` (the five check scenes),
  `sim-27-safety-x` (flashes, red share, fallback, leaks), `stills-27-x`, `stills-copied-27`, `stills-sums-27`,
  `ci-mirror-h`, `documented-decls`, `type-check-scan`, `docs`, the script tests, `catalog` last. No reference
  regression: no shared source changes.
- X-R03-G23 owns every iOS 26.5 run: parity, digest, the `ios26` stills and the comparison within 2/255 per channel.
- Evidence types: exact command exits through `migration_ledger.py run-check`, the pinned look digest, the independent
  model re-measured by the probe, simulator results and GL stills with SHA-256. Nothing here is a device measurement,
  and no device is used before ImplementationLock-100.
- The gate is sealed and recorded; README.md and `docs/automatedtesting.md` are updated with the record.

## Proposed files (not yet built)

`AG` = `Packages/ExperiencesRound03/AuroraGeode`.

- `AG/Scene/AuroraGeodeLook.swift`: look, palettes, variety, table, digest, refusals.
- `AG/Scene/AuroraGeodePartCodes.swift`: codes, marks and curtains, their order, step, level camera, state uniforms.
- `AG/Scene/AuroraGeodeShading.swift`: the CPU twin of classes, composite, backdrop and motion.
- `AG/SceneTests/AuroraGeodeLookTests.swift`, `AuroraGeodeStepTests.swift`, `AuroraGeodeReadabilityTests.swift` and
  `AuroraGeodeLookProbeTests.swift`.
- `AG/Experience/AuroraGeodeShaders.swift` and `AuroraGeodeLitDrawing.swift`.
- `AG/ExperienceTests/AuroraGeodeLookParityTests.swift`, `AuroraGeodeLitStillTests.swift` and
  `AuroraGeodeLitSafetyTests.swift`.
- `docs/apps/aurora-geode/stills-lit/ios27/`: five PNGs and `SHA256SUMS`.

- Edits: `Packages/ExperiencesRound03/Package.swift` (the look's shared products for the four scene and experience
  targets); README.md and `docs/automatedtesting.md`.

## Assumptions

- The flat colour roles of R03-G23-04 stay for the fallback.
- The prompt's "epsilon-scaled" predicates do not exist in this game: the kernel is exact, and the look compares no
  float to decide a fact. The prompt's "instanced lattices" are the merged pins of R03-G23-04.
- A step keeps its flash bound only when steps follow each other. A request that ends a running step early has no brake:
  carried forward to R03-G23-06, which must leave at least 20 frames between two step starts and at least 10 between two
  cuts (6 changes, 3 flashes in 60 frames; the cut rule R03-G19-05 handed to its touch gate).
- R03-G23-06 picks lights and lattice points, which this look does not move at rest; the lifted marks, the plate and the
  dots are for reading only.
- The names `causticGlow`, `facetSheen` and `shimmerPace` came with the curriculum without a description; C12 gives them
  their meaning.
- The frame budget of the governor is 1/60 s; device thresholds are set in the device campaign. "One second" in the
  flash rules means 60 frame indices, so the presenter must advance the index at most 60 times a second, also on a
  faster display (carried forward to R03-G23-06). A lower rate only slows the light.
- Stills are simulator evidence only.
