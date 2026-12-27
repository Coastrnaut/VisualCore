# Feature Specification: R04-F05 — Shader variant compilation and emissive pass (Round 4)

**Feature Branch**: `r04-f05-shader-variant-compilation-and-emis` (spec directory only; work stays on `main`)

**Created**: 2026-12-27

**Status**: Clarified, amended at plan and at checklist, one check corrected and FR-013 added at tasks, its
bound and its rows corrected at analyze (2026-12-27);
nothing is built

**Ledger gate**: R04-F05 (migration ledger, shared round feature) · FR-R04F05-###, SC-R04F05-###, T-R04F05-###

**Input**: the archived R4-F05 `/speckit-specify` prompt (docs/archive/planning/rounds/round4.md:480) with the canonical
overrides of the invocation.

Figures are marked: **(read)** from a file, **(computed)** by a small calculation for this draft, **(estimated)**.
Every new name (P1 … P6) was a proposal when this was written; all are built since 2026-12-27 (plan.md §Measured).

Canonical overrides:
- **Disposition (Auto-Creator.md:3006, row Rnn-F05):** extend `ShaderLibrary`, `ShaderBundle`, `EffectRenderer`. The row
  names VisualCoreShaderSource and VisualCoreEffects as homes. The table of lit programs lives in VisualCoreRendering
  and the glow settings in VisualCoreEffectsGraph, so P1 and P5 go where the extended type lives. No new module.
- **Superseded source items:**
  - "no IAP": the one USD 1.99 non-consumable of UA-F08 is the only purchase.
  - The prerequisite of a completed earlier device campaign: devices are tested only after ImplementationLock-100.
  - One app target per game: there is one app (ADR-0009).
- **Kept from the prompt:** GLSL ES 3.00 through ANGLE is the only path. No second renderer, no Metal code, no compute.
- **Device-only items:** fragment cost, frame time and thermals of P2 … P5 on real hardware (device campaign).
  **Owner-only:** none.
- **Who the users are:** the engineer writing the 25 Round 4 games. The players see the result only through those games.
- **Named consumers:** Icy Polyhedron (G01), Crystal Phase Shift (G02), Diamond Pulse (G03), Octahedral Orchard (G04),
  Echo Harmonics (G05). The prompt's scope is all Round 4 families, so the audit covers G01 … G25.

## Audit result: what exists and what is missing

The answer is **mostly existing, with five gaps and one small overdue lift**. Variant compilation, the emissive pass,
glow graphs, warm-up, rim, thin film, glass, ghost fade and parity tools exist and are reused. A pure audit would
leave the five gaps to private copies in several games, which CLAUDE.md rule 13 forbids.

Paths are shortened: `SS` = Packages/VisualCore/Sources/VisualCoreShaderSource, `EG` =
Packages/VisualCore/Sources/VisualCoreEffectsGraph, `R` = Packages/VisualCoreRendering/Sources/VisualCoreRendering,
`FX` = Packages/VisualCoreRendering/Sources/VisualCoreEffects, `vc` = `R`/GLSL/vc.

| Demand of the prompt or a family | Existing piece | Gap |
|---|---|---|
| modular GLSL ES with includes and limits | `ShaderLibrary` SS/ShaderLibrary.swift:65 (64 KiB :67, depth 8 :69, include once :172); 26 include files in `vc` | none |
| shader variants | `DefineSet` SS/DefineSet.swift:20; `ShaderVariantSet` SS/ShaderVariantSet.swift:58 (6 switches, 8 values, 64 combinations) | none in the type; see P1 |
| variant compilation, warm-up, cache | `program(…defines:precision:…)` R/ResourceRegistry.swift:257; `prewarm` :271; `WarmProgramSet` R/WarmProgramSet.swift:17 | none |
| variants in a lit game | `LitProgramSource.table` R/LitProgramTable.swift:35: one vertex text for all classes, no defines | **P1** |
| bloom in linear light with soft knee | `EmissivePass` FX/EffectPasses.swift:247; `GlowSetting` EG/GlowSetting.swift:28; `GlowLitScene` FX/GlowLitScene.swift:16 | none for bright, unsaturated light |
| bloom of saturated red, blue and violet light | prefilter keyed by luminance, FX/EffectShaders.swift:215 | **P5** |
| Reduce Flashing | `FlashLimiterModel` EG/FlashLimiterModel.swift:8; halved intensity EG/GlowSetting.swift:120 | none |
| normal-based emission, interference colour | `vc_rimEmission` vc/surface.glsl:11; `vc_thinFilm` :20; twin SS/SurfaceShading.swift:33 | none |
| ghost snapshots, motion trails | `vc_ghostFade` vc/surface.glsl:30; vc/ghosttrail.glsl; `Mesh.tickRibbon` (R04-F04) | none |
| reversible shader deformation | `TickBlend` (VisualCoreParameters/TickBlend.swift:8) gives the time; no shared vertex function | **P4** |
| layered facet reflection, gradient interiors | GLSL `reflect` with `vc_sky` vc/sky.glsl:11; vc/radial.glsl; vc/glass.glsl | none (composition) |
| faux or chromatic dispersion | none shared; one round-two game has private colour bands (FacetedForgeShaders.swift:345–351) | **P2** |
| resonant contours, distance bands, caustics | nearest: `vc_clueStripe` vc/clue.glsl:47, a hard stripe without spacing, width or fade | **P3** |
| faceted signed-distance surfaces | `SDFShape.glslFunction` VisualCoreScenes/SDFShaderSource.swift:14; vc/sdf.glsl; vc/sdfshape.glsl | none here; see Assumptions |
| soft shadow, light shafts | `Mesh.loft` (R04-F04), `PlanarShadowRenderer`, `BeamRenderer`; stencil is R04-F02 | none |
| colour wheel, translucent solids, emissive tubes | vc/hue.glsl, vc/spectral.glsl, `translucentClasses` R/LitPartDrawing.swift:117 | none except **P5** |
| beat of an emitter | `TravellingWave.gain`; a one-line wrapper `breath` copied in five games | **P6** (small lift) |
| emission in a second render target | not built; deferred (docs/architecture/shading-audit-round3.md:69) | stays deferred |

A search on 2026-12-27 for `refract(`, `reflect(`, `dFdx`, `fwidth`, "contour" and "dispers" in `R` (with `vc`), `FX`
and `SS` gave no hit **(read)**.

### Round 4 games per gap (docs/archive/planning/rounds/round4.md section 3.2; catalog `design`)

| Piece | Games | What they need that no existing piece gives |
|---|---|---|
| P1 | all 25; first the 5 Temporal games | each program class with its own moving vertex stage and named switches, without a private merge loop |
| P2 | 7 Crystal solids (G01, G02, G03, G04, G19, G20, G25: "faux dispersion"), G16, G22, G24 = 10 | red, green and blue leave a facet in slightly different directions, with total internal reflection handled |
| P3 | G05 (contours on solids), G23 (distance bands), G22 and G24 (projected caustics), G11 (concentric edges) = 5 | an even line at a given spacing that fades to its mean when it gets thinner than a pixel |
| P4 | G06, G07, G08, G15, G21 (5 Temporal) | a movement or twist in the vertex stage whose exact inverse exists on the CPU for picking (R04-F06) |
| P5 | G03, G09, G13, G16, G18, G22, G24 = 7 | a saturated red, blue or violet emitter that glows in its own hue |
| P6 | G05, G23 and the 5 Temporal games = 7 (estimated from "beat", "pulse") | nothing new; it ends five copies |

## Clarifications

### Session 2026-12-27

Answered by the lead under the owner's standing delegation; the rejected alternatives stand with each answer.

- Q: Is the peak key of the glow (P5) built in this gate? → A: Yes, as one parameter with default 0. Rejected: leaving
  it to seven games, which would pale their colours or copy the pass; a second render target for emission, whose gain
  is measurable only on devices; a glow mask in alpha, because alpha reaches the window. (O1)
- Q: Do recorded games adopt P1 … P6 now? → A: No; each adopts a piece when it is next changed. Their pins are sealed
  and players would see nothing new. Rejected: moving the five merge loops now, five gates to prove again. (O2)
- Q: Does the small `breath` lift (P6) belong here? → A: Yes, unless a gate that changes VisualCore earlier has already
  brought it; then P6 is dropped and only the audit names it. Rejected: a gate of its own; a sixth copy. (O3)
- Q: What does the vertex motion (P4) contain? → A: Move and twist, both with an exact inverse. Rejected: move only,
  which a model matrix gives already; bend and waves, without a closed inverse or a named second caller. (O4)
- Q: Is iOS 26.5 run? → A: One parity run, no stills, as R04-F04 did, because a shared feature has no X gate that could
  carry it. Rejected: iOS 27.2 only, where a driver difference would show first in a game; all suites on both. (O5)

### Amended at plan, 2026-12-27

A1 to A7 follow the lead's rulings; A8 only updates computed values. Each entry names the old statement and
what stands now; the text is corrected in place.

- **A1, P3 (Formulas, FR-005, User Story 4, Input schema, Edge Cases).** Old: f = max(p, s · 10⁻⁴), without an upper
  bound. Now: f = min(max(p, s · 10⁻⁴), s ÷ 2). Without the bound the tone rises from 0.70 to 1 as the footprint grows,
  and still 3 cannot hold its flat rim. No figure changes. Old: value "finite", spacing "> 0". Now: |value| ≤ 1e12 and
  spacing 1e-6 … 1e6, so that no quotient overflows.
- **A2, P1 (User Story 1, SC-001).** Old: with no defines the texts equal those of today's merge loop. Now: they equal
  the loop's form for moving stages, `expandIncludes` run on both texts of a class. Today a still class keeps its vertex
  text unexpanded; there the proof is one compile and one cache hit.
- **A3, stills and files (FR-012 unchanged, stills table, Exit gates, Files).** Old: all six stills in
  `VisualCoreRenderingTests`. Now: stills 5 and 6 are in `VisualCoreEffectsTests/Round4GlowStillsTests`, because the
  rendering test target does not depend on VisualCoreEffects. `Packages/VisualCoreRendering/Package.swift` changes for
  that test target only.
- **A4, P4 (FR-006, Formulas, Input schema, Key Entities).** Old: one type `VertexMotion`, "a move or twist". Now: a
  namespace with two types, `VertexMotion.Move` and `VertexMotion.Twist`, since their uniforms differ. The axis is
  accepted within 1e-9 and stored normalised; otherwise the return error exceeds 1e-12. The exact inverse exists for
  positions only; old FR-006 could be read as asking for normals too, but picking needs points.
- **A5, P2 (FR-004, Edge Cases).** Old: a zero normal or zero ray "gives the mirror fallback on the GPU", which has no
  defined direction. Now: a zero normal passes the ray on, a zero ray leaves along the normal, both zero give (0, 0, 1).
- **A6, test scene (FR-012, Files).** Old: nothing. Now: the vertex-piece scene that five games copied is lifted as
  `LitPieceScene`, compiled only with `DEBUG` or `VISUALCORE_AUTOMATION`. The five games are not edited.
- **A7, model scripts (Exit gates, Files).** Old: in the specification's `model/` folder. Now: in
  `.autonomy/private/lead-scripts/r04f05/`.
- **A8, computed values (Formulas P4b).** Old: 3.8e-14 and 7.9e-9 from a draft calculation. Now: 3.3e-14 and 9.9e-10
  from the plan's model. The limits do not change.

### Amended at checklist, 2026-12-27

One line per finding of [checklists/shading.md](checklists/shading.md); the text is corrected in place.

- **F1, still 4.** A six-sided prism hides a missing twist; three flat slabs, stray measured against the lit pixels.
- **F2, P4 ranges.** Centre and shift within ±1e6, angle within ±1e6, rate within ±1e3; an endless rate gave NaN.
- **F3, P5 cap.** With the peak key the setting's `softStartAbove` must be the peak cap, not a luminance cap.
- **F4, P5 look digest.** The look encoding does not hold the key; a game that uses the peak key adds it itself.
- **F5, P5 stored graphs.** A graph without `key` reads as 0; one that already holds a `key` is obeyed or refused.
- **F6, P5 failure proof.** `EffectRenderer` gains an internal test switch, or the failed peak program is untestable.
- **F7, P2 ranges.** Vector lengths 1e-10 … 1e150 on the CPU and up to 1e18 on the GPU; beyond, a ray became zero.
- **F8, `glow-peak` grid.** The colour index is min(⌊x ÷ 9⌋, 6); it ran to 7 with seven colours.
- **F9, still 2.** Solid, sky and number of pixels are fixed; the difference counts in both directions.
- **F10, stills 5 and 6.** Colours are pure, and "around" is the ring 3 to 6 pixels from the tube.
- **F11, still 1.** It must show that the moving stage moves; coverage alone did not.
- **F12, still 3.** The footprint is one real pixel; 0.035 was three quarters of one. Spacing 0.2, half width 0.02.
- **F13, P3 on the GPU.** 2/255 holds for |value| ≤ 512 spacings and a footprint of at least 0.02 spacings.
- **F14, P3 mean.** Scenario 1 holds from a footprint of s · 10⁻⁴ on; a thinner one counts as that.
- **F15, P4 return.** 1e-12 is promised for the named motions, not for every accepted one.
- **F16, two commits.** Between them `key` 1 is accepted and draws the luminance glow; no game may use it yet.
- **F17, audit script.** It exits 1 while a piece is missing; that run is no check row before both commits.
- **F18, P4 normals.** The input normal is a unit vector; twin and shader test rest by the same condition.
- **F19, audit verdicts.** FR-001 gains the verdict "lift", which three of the 37 needs have.
- **F20, look digests.** The row runs 19 tests over the digests of 18 games.
- **F21, peak cap range.** Cap 0 … 1e6; a cap above 3.4e38 was kept on the CPU and black on the GPU.
- **F22, commands.** The `-k` patterns are quoted, and the iOS 26.5 row allows for its own build.
- **F23, research.** Three places quoted statements of the specification that the plan had already replaced.

### Added at tasks, 2026-12-27 (ruling R-reuse)

- Q: Fast selection in the lit games releases and compiles all programs every few selections. Is that repaired here? →
  A: Yes, inside `LitPartDrawing`, without a new public name: a part that changes only its class keeps its old renderer
  for the way back (FR-013, SC-009, User Story 6). Rejected: a higher retire limit, which only delays the hitch; a
  renderer that changes its program, which breaks the build counts of existing tests; variant copies in each game.

## User Scenarios & Testing *(mandatory)*

### User Story 1 - Each program class brings its own stages and switches (Priority: P1)

The engineer writing Memory Marble has a still board, a deforming marble and a ghost trail. Each class has its own
vertex stage and `#define` switches. One call builds the checked table for all of them.

**Why this priority**: all 25 games start with this table. Five recorded games copied the same merge loop, and
fourteen write their `#define` line by hand.

**Independent Test**: a table of three classes with two different vertex stages compiles on the simulator. With no
defines its texts equal, byte for byte, those of today's merge loop for moving stages (`expandIncludes` on both texts).
A duplicate class and an unknown include are
refused.

**Acceptance Scenarios**:
1. **Given** three class descriptions with different vertex stages and defines, **When** the table is built, **Then**
   it holds three programs, both stages have their includes and defines expanded, and all compile and link.
2. **Given** two descriptions with the same class number, **Then** the table is refused and names that number.
3. **Given** a stage with an unknown include, **Then** the refusal names the class, the stage, the file and the line.

---

### User Story 2 - A deformation runs forwards and backwards alike (Priority: P1)

The engineer writing Hourglass Gravity turns the hourglass and twists a sand column. Undo plays the same frames in
reverse, and a touch on the moved shape finds the right part.

**Why this priority**: the five Temporal games promise "reversible shader deformation". Four recorded games hold
private turn or growth code, none with a shared inverse.

**Independent Test**: on the host, inverse after forward returns the start position within 1e-12 for fixed points in
±4 and the named motions. On the simulator, the drawn positions equal the CPU twin within 2/255.

**Acceptance Scenarios**:
1. **Given** a motion at rest, **When** it is applied, **Then** position and normal come back bit for bit.
2. **Given** a step from tick t to t + 1 and its undo, **When** mirrored frames are compared, **Then** every deformed
   position is bit-equal on the CPU twin.
3. **Given** a point on the deformed shape, **When** the inverse is applied, **Then** the original point is found.

---

### User Story 3 - A crystal splits white light at its facets (Priority: P1)

The engineer writing Icy Polyhedron shows a facet with slightly separated red, green and blue reflections of a
code-made sky, so it reads as crystal. The engineer writing Refraction Foundry uses the same call in a lens.

**Why this priority**: ten games name dispersion, among them four of the five named consumers.

**Independent Test**: at 60° incidence with indices 1.50, 1.52 and 1.54, the twin gives refraction angles 35.264°,
34.733° and 34.219° **(computed)**; from inside at 41° only blue is totally reflected.

**Acceptance Scenarios**:
1. **Given** three equal indices, **When** the rays are formed, **Then** all three directions are equal (no colour).
2. **Given** an angle above the critical angle of a channel, **Then** that channel is the mirror direction, never zero.
3. **Given** the rule outcome of R04-G24, **Then** it comes only from the exact `LatticeRefraction`, never from P2.

---

### User Story 4 - Even lines that never flicker into noise (Priority: P2)

The engineer writing Echo Harmonics draws resonance contours on a solid, and the one writing Soundglass Observatory
draws distance bands. Seen at a flat angle, the lines fade into an even tone and do not shimmer.

**Why this priority**: five games use it; G05's design names the "aliased camera under grazing views" as a risk.

**Independent Test**: for spacing 1, half width 0.1 and pixel footprint 0.05, the twin gives 1 on the line, 0.5 at
distance 0.125 and 0 half-way; at footprint 0.5 it gives 0.7 everywhere **(computed)**.

**Acceptance Scenarios**:
1. **Given** a footprint from 10⁻⁴ to a quarter of the spacing, **Then** the mean over one spacing is
   (2 · half width + footprint) ÷ spacing. A smaller footprint counts as 10⁻⁴ of the spacing.
2. **Given** any footprints of at least half the spacing, **Then** the value is one and the same,
   2 · half width ÷ spacing + ½, at every point and for every such footprint (no pattern, no brightening).
3. **Given** a field that is a sum of waves, **When** its contours are lit, **Then** the colour stays within the
   caller's cap, so no single pixel flares.

---

### User Story 5 - Every hue can glow (Priority: P2)

The engineer writing Lumen Sudoku lights a blue tube. It glows blue, as strongly as the yellow one, and is not
washed out to a pale blue first.

**Why this priority**: seven games code logic by hue. With today's key a pure red, blue or magenta light gives no glow
at the usual threshold.

**Independent Test**: at threshold 0.55 and knee 0.2 the peak key gives pure red, green, blue, yellow, cyan, magenta
and white the share 0.45. The luminance key gives red, blue and magenta 0 **(computed)**.

**Acceptance Scenarios**:
1. **Given** a glow without the new key, **Then** the frame, programs and graph are byte-equal to today's.
2. **Given** the peak key and a non-emitting part capped by its peak channel below the soft start, **Then** it never
   glows, whatever its hue. A part capped by luminance only may glow: a blue at luminance 0.07 has peak 1.
3. **Given** Reduce Flashing, **Then** the intensity is halved and the limiter follows, as today.

---

### User Story 6 - Fast selection stays smooth (Priority: P1)

A player steps through the parts of a lit game with the Tab key. Each step moves the highlight at once. No step makes
the game compile its programs again.

**Why this priority**: a part with a highlight is drawn by another program class in seven recorded games, and in six of
them the marks change the class of many parts at once. Today 17 replaced renderers make the drawing release everything
and build all parts and programs in one frame.

**Independent Test**: 100 selection changes between two parts; build and compile counts are read after each.

**Acceptance Scenarios**:
1. **Given** two parts that were both selected once, **When** the selection changes 100 times, **Then** no renderer and
   no program is built and nothing is released.
2. **Given** any of these selections, **Then** the frame is byte-equal to that of a new drawing with the same parts.
3. **Given** a lost context or a release, **Then** no kept renderer survives, and the next frame builds what it draws.

---

### Edge Cases

- **P1:** no classes gives an empty table; 65 classes are refused because the program cache holds 64; a backdrop with
  the number of a class is a duplicate; a define with a `GL_` name or `__` is refused by `DefineSet`.
- **P2:** a zero normal or zero ray is refused by the twin; on the GPU a zero normal passes the ray on, a zero ray
  leaves along the normal and both zero give (0, 0, 1); a ray along the normal passes straight; a normal facing away
  is turned towards the viewer first; a vector longer than about 1e154 is refused by the twin, and the GPU keeps its
  promises up to a length of 1e18.
- **P3:** negative values repeat evenly; a value exactly half-way has one distance; half width 0 is a pure pixel line;
  half width above a quarter of the spacing is refused (lines would merge); the line's soft edge never exceeds half a
  spacing.
- **P4:** growth 0 has no inverse and is refused; a part that must vanish is moved outside the clip volume by its game,
  as Phase Garden does; a twist of a point on the axis leaves it in place; an axis off unit length by up to 1e-9 is
  stored normalised; a rate beyond ±1e3 is refused, because an endless angle has no sine; a normal that is not a unit
  vector is outside the contract.
- **P5:** a dark blue below the threshold stays dark; a grey has equal keys, so both modes agree; a saturated blink
  changes the mean luminance only a little, so the limiter hardly acts and the game's own flash count must hold.
  A stored graph without `key` is read as key 0. No recorded graph holds a `key`; one that did would be obeyed (0 … 1)
  or refused, where it was ignored with a warning before. Between the two commits of the gate, key 1 is accepted but
  still draws the luminance glow.
- **P6:** a period below 1 gives gain 1, as `TravellingWave.gain` does.
- **Renderer reuse:** a part whose mesh and class change together keeps nothing; a part that vanishes takes its kept
  renderers along; a refused build of a new class leaves the drawn and the kept renderers as they were; a class that
  returns is not a build, so the failure seams do not refuse it; marks that are switched on give each marked part a
  kept renderer, and nothing is released; a key listed twice with two classes is drawn in the class of its last
  occurrence, as today.

## Requirements *(mandatory)*

### Functional Requirements

- **FR-R04F05-001** (audit): The feature MUST deliver `docs/architecture/shading-audit-round4.md`. It lists for each
  family and all 25 games the shading demands of round4.md section 3.2 and the nine portrayal needs of the geometry
  audit (docs/architecture/geometry-audit-round4.md:61, :63, :86, :98, :120, :136, :151, :162, :174), each as covered,
  composition, gap, lift or R04-F06, with file and line. A script MUST check every named declaration and MUST exit
  non-zero while one is missing.
- **FR-R04F05-002** (P1, stage table): `LitProgramSource.table(stages:backdrop:)` MUST build the table from
  `LitProgramStage` values (class, vertex text and name, fragment text and name, `DefineSet`). It MUST expand both
  stages
  with the shared library and MUST throw a typed error for a duplicate class, more than 64 classes and an expansion
  failure. Today's `table(programs:…)` MUST stay unchanged.
- **FR-R04F05-003** (P1, variants): A `VariantCombination` MUST be usable as it is through its `defines`. The feature
  MUST NOT add a second variant type, cache, warm-up or preprocessor. Unknown classes MUST still go through the existing
  `lookup` with its `#error` program.
- **FR-R04F05-004** (P2, dispersion): `vc_dispersedRays` and its CPU twin MUST return three unit directions for one
  incident ray, one normal and three index ratios (0.5 … 2). A totally reflected channel MUST return the mirror
  direction. The twin MUST refuse a zero vector; the GLSL MUST pass the ray on for a zero normal and use the normal
  for a zero ray, so that no direction is ever zero. The text MUST say that this is an approximation of appearance and
  never a rule of play.
- **FR-R04F05-005** (P3, contour): `vc_contour(value, spacing, halfWidth, footprint)` and its twin MUST return 0 … 1 by
  the formula in "Formulas". The soft edge MUST be at most half a spacing, so that every footprint from half a spacing
  on gives one tone. The footprint MUST be an argument; screen derivatives MUST NOT be used, because the CPU
  twin could not follow them.
- **FR-R04F05-006** (P4, motion): `VertexMotion.Move` MUST provide (a) turn, uniform growth and shift about a centre
  and `VertexMotion.Twist` (b) twist about an axis, each with `vc_motion…` in GLSL, for position and normal. The exact
  inverse on the CPU MUST exist for positions; none is given for normals. The axis MUST be stored normalised. At rest
  both MUST return the input bit for bit, and twin and shader MUST test rest by the same condition. Inputs MUST be
  bounded as in the input schema, so that an accepted motion never gives a value that is not finite. Sine and cosine
  of the turn MUST be computed on the CPU and passed in.
- **FR-R04F05-007** (P5, peak key): The `emissive` pass MUST accept `key` (0 luminance, the default; 1 largest
  channel). Key 1 MUST use its own prefilter program, built only when first used. With key 0 the three existing
  fragment texts, the program count and every frame MUST stay as they are. A graph stored without `key` MUST be read
  as key 0. If the peak program cannot be built, the pass MUST hand its input through, and a test MUST show it.
  `EmissiveReference` MUST gain the twin.
- **FR-R04F05-008** (P5, glow and cap): `GlowSetting.graph(reduceFlashing:key:)` MUST be an added overload, and
  `GlowSetting` MUST keep its stored fields and `encodingFields`. `LitShading.capPeak` with its GLSL twin MUST scale a
  colour so its largest channel does not exceed a cap, keeping the hue. The text of the overload MUST say that with the
  peak key the `softStartAbove` of the setting has to be that peak cap, and that a game which uses the peak key adds
  the key to its own look encoding, because `encodingFields` does not hold it.
- **FR-R04F05-009** (P6, breath): `TravellingWave.breath(rhythm:beat:period:)` MUST equal `gain` with core 1, wave 0,
  length 1 and position 0 bit for bit. The five recorded games MUST NOT be edited in this gate.
- **FR-R04F05-010** (library rules): New GLSL MUST be in new include files with guards, `highp` and no texture, no
  uniform block and no loop. Each MUST compile alone and together with all others. No existing file under `vc` and no
  existing effect text MUST change. Each twin MUST match its GPU form within 2/255 per 8-bit channel inside the
  GPU range of the input schema.
- **FR-R04F05-011** (compatibility): Every stored digest, still, golden value, shader source pin and package manifest
  of a recorded game MUST stay unchanged. The public API MUST only gain lines. Every declaration MUST have `///` text
  with range, cost and determinism.
- **FR-R04F05-012** (proof and documents): The gate MUST show host tests, simulator parity, six GL stills, the API
  baseline and the seven-step reference regression, and MUST update the documents listed under Files. The scene that
  draws a piece through its own vertex stage MUST be shared as `LitPieceScene`, compiled only with `DEBUG` or
  `VISUALCORE_AUTOMATION`; the five recorded games that hold a copy MUST NOT be edited in this gate.

- **FR-R04F05-013** (renderer reuse, ruling R-reuse): When a part of `LitPartDrawing` changes its program class and
  keeps its mesh, the drawing MUST keep the replaced renderer and MUST use it again when the class returns, without a
  build, a program request or a release. At most one renderer per class and key MAY be kept (up to four
  classes per key in the recorded games). A changed mesh, a vanished key, `release()` and a lost context MUST end the
  reuse, the last without a GL call. No public name MUST be added, every frame MUST stay byte-equal, and the existing
  tests of `LitPartDrawing` and the recorded games MUST pass unedited.

### Formulas (the contract fixes the evaluation order)

- **P2**, per channel with ratio η, unit ray i, unit normal n with n · i ≤ 0, c = −n · i, k = 1 − η² (1 − c²):
  k ≥ 0 gives η i + (η c − √k) n, else i + 2 c n.
- **P3** with spacing s, half width h ≤ s ÷ 4, footprint p: d = |fract(v ÷ s + ½) − ½| · s, f = min(max(p, s · 10⁻⁴),
  s ÷ 2), line = 1 − smoothstep(h, h + f, d), mean = min((2h + f) ÷ s, 1),
  result = mix(line, mean, smoothstep(¼, ½, p ÷ s)).
- **P4** uses the axis a divided by its length. The inverses below are for positions.
- **P4a**: p′ = c + g · R(p − c) + t, n′ = R n; inverse p = c + Rᵀ(p′ − c − t) ÷ g, with g > 0.
- **P4b**: height a · (p − c) along the unit axis a, angle = rate · height, p′ = c + R(angle)(p − c). With
  u = rate · a × (p − c), n′ is R(angle)(n − a (u · n)), normalised. The height does not change, so the inverse is the
  same twist with the negative rate. The plan's model gave, over 20,000 random cases of
  both forms, a return error of 3.3e-14 and a normal error of 9.9e-10 against finite differences **(computed)**.
- **P5**: the existing knee formula with L = max(r, g, b) instead of Rec. 709 luminance.

### Input schema

| Piece | Input | Range | Refused with |
|---|---|---|---|
| P1 | class number; texts; names; `DefineSet` | unique; ≤ 64 classes; expanded text ≤ 64 KiB; ≤ 32 defines | `LitProgramTableError` |
| P2 | ray, normal; ratios | length 1e-10 … 1e150 (GPU: up to 1e18); each 0.5 … 2 | `DispersionError` |
| P3 | value; spacing; half width; footprint | within ±1e12; 1e-6 … 1e6; 0 … spacing ÷ 4; finite and ≥ 0 (GPU: value within 512 spacings, footprint ≥ 0.02 spacings) | `ContourError` |
| P4 | centre, shift; axis; angle or rate; growth | coordinates within ±1e6; unit within 1e-9, stored normalised; angle ±1e6, rate ±1e3; 1e-3 … 1e3 | `VertexMotionError` |
| P5 | `key`; cap | exactly 0 or 1 in the overload; cap 0 … 1e6 | schema refusal outside 0 … 1; a negative or non-finite cap counts as 0 |
| P6 | rhythm; beat; period | as `TravellingWave.gain` | none: gain 1 |

**Impossible states.** Refused: two programs of one class; a half-expanded table; growth 0; merged contour lines. Cannot
occur by construction: a zero refraction direction; a contour value outside 0 … 1; a peak-key program in a game that
does not ask for it; a rule result read from a shader.

### Nonfunctional guardrails

- **Pipeline:** GLSL ES 3.00 → ANGLE → Metal. No compute, geometry stage, extension, uniform block, binary shader or
  second render target. Existing limits stay (64 programs, 64 KiB, depth 8, 32 defines).
- **Determinism:** twins are pure functions of their arguments with a fixed order. Time enters only as an integer tick,
  beat or `TickBlend`. Floating-point GPU results are never rule state and never stored.
- **Cost (estimated):** P2 three square roots, and the caller samples its sky three times; P3 two smoothsteps; P4a no
  sine on the GPU, P4b one sine and one cosine per vertex; P5 no extra pass or target.
- **Tests:** new host tests take at most 30 s together; fixed inputs; no soak, no wall-clock assertion.
- **Safety:** no network, storage, logging, tracking or advertising code; entitlements and the one purchase untouched.
- **Originality:** all code is written for this app; no third-party shader, texture or model.

### Key Entities

- **Program stage** (`LitProgramStage`): one class with both stage texts, their names and its defines.
- **Dispersed rays**: three unit directions, for red, green and blue.
- **Contour**: a repeated line in value units with a pixel footprint.
- **Vertex motion** (`VertexMotion.Move`, `VertexMotion.Twist`): a move or a twist with an inverse for positions.
- **Piece scene** (`LitPieceScene`): test support; draws pieces through their own vertex stages.
- **Glow key** (`GlowKey`): luminance or peak channel.

## Success Criteria *(mandatory)*

- **SC-R04F05-001**: A 3-class, 2-vertex-stage table builds with 3 of 3 programs compiled and linked; with empty
  defines 3 of 3 pairs of texts equal `expandIncludes` of both texts, the merge loop's form for moving stages, byte
  for byte; a still class built the old and the new way gives one compile and one cache hit; 4 of 4 refusal cases
  (duplicate class, 65 classes, unknown include in either stage) name their cause.
- **SC-R04F05-002**: P2 gives 35.264°, 34.733° and 34.219° within 0.001° at 60° incidence; at 41° from inside, 1 of 3
  channels is reflected (critical angles 41.81°, 41.14°, 40.49°); all directions have length 1 within 1e-12.
- **SC-R04F05-003**: P3 gives 1, 0.5, 0 and 0.7 for the four values of User Story 4 within 1e-9; its mean over one
  spacing is 0.25 at footprint 0.05 and 0.40 at 0.2 within 1e-6; at footprints 0.5, 0.8, 1, 3 and 50 it is 0.7
  everywhere within 1e-9.
- **SC-R04F05-004**: P4 returns fixed positions in ±4 within 1e-12 for the motions M0 … M3 and T0 … T3 of the data
  model; every bound of the input schema is refused just outside; 100 % of rest cases and of mirrored
  frames are bit-equal; normals agree with finite differences within 1e-6.
- **SC-R04F05-005**: With threshold 0.55 and knee 0.2 the peak key gives 0.45 for 7 of 7 test colours within 1e-4; the
  luminance key still gives 0 for red, blue and magenta; 3 of 3 existing emissive texts are byte-equal.
- **SC-R04F05-006**: Every GPU parity grid (64 × 64; P2, P3, P4a, P4b, P5, peak cap) stays within 2 of 255 on the
  iOS 27.2 simulator.
- **SC-R04F05-007**: The audit covers 25 of 25 games, 8 of 8 families and 9 of 9 portrayal needs, and 100 % of its
  named declarations are found; 0 pins, stills or manifests of recorded games change; the API diff has 0 removed lines
  and 0 undocumented declarations; the reference regression passes 7 of 7.
- **SC-R04F05-008**: 6 of 6 GL stills pass their numeric checks and are kept with their SHA-256 sums.
- **SC-R04F05-009**: 100 selection changes between two parts end with 4 part builds and 2 program builds in total (2 and
  1 of them before the first selection), 0 retired renderers and an unchanged compile count after the first selection;
  the frame of every selection equals that of a new drawing byte for byte; after `release()` the number of live GPU
  objects is that of the start; 36 of 36 older tests of the drawing and the suites of the recorded games in plan.md
  rows 44, 45, 47 and 48 pass unedited.

The plan MUST confirm the computed values with an independent Python model before a test pins them.

## Replay, invalid actions, UI and limits

- **Replay strategy:** games store rule state (ticks, exact solids, colours), never shader values. The same state and
  frame give the same twin values, so a replay redraws the same picture. Undo uses the mirrored `TickBlend` frame. A
  digest of the twins' fixture values is committed and compared on the host and iOS 27.2.
- **Response to invalid input:** a typed error naming the field; no partial table and no silent clamp on the CPU. GLSL
  cannot throw, so it clamps to the stated range, as the existing `vc` files do; P2 has the zero-vector rule of
  FR-004. A game whose table is refused uses its existing fallback scene.
- **UI behaviour:** none; no screen, control or text. **Accessibility:** P5 keeps hue-coded lights apart, but colour
  is never the only cue; the clue patterns of `vc/clue.glsl` stay required in each game.
- **Limits:** see Input schema; at most one glow pass and one limiter per graph, as today.
- **Acceptance by GL stills:** two simulator suites draw six pictures through the real path (stills 1 to 4 in
  `Round4ShaderStillsTests`, 5 and 6 in `Round4GlowStillsTests`; `RenderHost.renderOffscreen`), each checked by
  numbers and written with `StillImageEncoder.writePNG`. No golden pixels, no mockup, no generated art.

| Still | Shows | Check |
|---|---|---|
| 1 `stages` | three classes with two vertex stages in one picture | each class covers its own CPU mask (≥ 0.95 covered, ≤ 0.02 stray); the moved cubes miss their unmoved mask |
| 2 `dispersion` | a chamfered octahedron with code-made sky, spread 0.02 | at least 40 pixels where red and blue differ by 8/255 or more; with spread 0 the picture is the single-ray one |
| 3 `contours` | bands on a sphere up to a flat view | bright and dark rows near the centre; flat rim region varies by at most 2/255 |
| 4 `motion` | a flat slab at rest, moved and twisted | each slab matches its CPU mask (≥ 0.95 covered, ≤ 0.02 of its lit pixels stray); the unmoved and the counter-twisted slab fail the same check |
| 5 `glow-luminance` | red, blue and yellow tubes, today's key | in the ring 3 to 6 pixels outside a tube: light around yellow, exactly 0 around red and blue |
| 6 `glow-peak` | the same tubes, peak key | light in the ring of all three; the mean hue of each ring is its tube's within 10° |

## Counterexamples (real cases from the code and its history)

1. **Blue cannot glow.** The prefilter keeps light above a luminance (FX/EffectShaders.swift:215). Pure blue has
   luminance 0.0722, so at threshold 0.55 it gives nothing. Raising it to luminance 0.6 and fitting it into range gives
   linear (0.569, 0.569, 1), a pale blue **(computed)**. P5 fixes the key instead of the colour.
2. **One vertex text per call.** `table(programs:vertex:…)` takes one vertex stage (R/LitProgramTable.swift:35), so five
   recorded games copied the same loop: PendulumTimeglassShaders.swift:396–397, AuroraGeodeShaders.swift:586–587,
   MoireObservatoryShaders.swift:509–510, PhaseGardenShaders.swift:444–445 and TimeLockLabyrinthShaders.swift:419–420.
   Its merge rule `{ first, _ in first }` silently drops a second program of the same class. P1 refuses it.
3. **Undefined at an exact value.** GLSL ES leaves pow(0, 0) undefined, and three games needed a workaround until
   vc/glassfilm.glsl:2–5 was added. The new files therefore use no `pow`, and P3 keeps `smoothstep` edges apart by at
   least s · 10⁻⁴, because equal edges are undefined too.

4. **Selecting makes the game compile.** `sync` retires the renderer of every part whose class changed, and past 16 it
   releases everything (R/LitPartDrawing.swift). Two parts change class per selection, so every ninth selection or so
   builds all parts and all programs in one frame **(read)**.

## Conditions for rejection as a duplicate

A piece is dropped, and only the audit note stays, when a tested VisualCore declaration already gives its contract:
P1 if a table call takes a vertex stage and defines per class; P2 if a shared function returns per-channel refraction;
P3 if a shared function draws a repeated line with a footprint; P4 if a shared vertex function has a CPU inverse; P5 if
any glow key other than luminance exists; P6 if `breath` is public. The search of 2026-12-27 found none.

Rejected now as duplicates or out of scope: a second preprocessor, variant type, bloom pass, blur, tone map or cache; a
new thin film, rim, glass, ghost or hue function; a facet-reflection function (one `reflect` and one `vc_sky` call); a
second render target for emission; particles (R04-F06); a shared ray-march shader; anything used by one game only.

## Exit gates

Each row runs as `python3 scripts/migration_ledger.py run-check --gate R04-F05 --name <name> -- <argv>`. Paths are
relative. `<export>` is a `git archive` export outside the documents folder, `<clone>` a clone for the reference
regression, `<base>` the commit before the gate, `<scratch>` a scratch build folder. `r04-f05-…` stands for this spec
directory. The plan may split rows, not drop them.

| Name | Argv | Expected |
|---|---|---|
| `baseline-shader` | `timeout 540 swift test --package-path Packages/VisualCore --filter VisualCoreShaderSourceTests` | passes before any change |
| `model` | `python3 .autonomy/private/lead-scripts/r04f05/r04f05_model.py` | fixture digest printed |
| `host-shader` | `timeout 540 swift test --package-path Packages/VisualCore --filter VisualCoreShaderSourceTests` | P2, P3, P4, peak cap |
| `host-effects` | `timeout 540 swift test --package-path Packages/VisualCore --filter VisualCoreEffectsGraphTests` | P5 on the CPU |
| `host-parameters` | `timeout 540 swift test --package-path Packages/VisualCore --filter VisualCoreParametersTests` | P6 |
| `host-full` | `timeout 540 swift test --package-path Packages/VisualCore` | whole package |
| `type-check-scan` | `timeout 540 swift build --package-path Packages/VisualCore --build-tests --scratch-path <scratch> -Xswiftc -Xfrontend -Xswiftc -warn-long-expression-type-checking=100` | no slow expression |
| `parity-27-x` | `python3 <export>/scripts/xcodebuild_package.py --package Packages/VisualCoreRendering --scheme VisualCoreRendering-Package --destination sim-27.2 --action test --result-name r04f05-parity-27-x --only-testing VisualCoreRenderingTests/Round4ShaderParityTests VisualCoreRenderingTests/LitProgramStageTests VisualCoreRenderingTests/ShaderBundleTests VisualCoreRenderingTests/LitProgramTableTests VisualCoreRenderingTests/LitPieceSceneTests VisualCoreRenderingTests/LitPartReuseTests VisualCoreEffectsTests/EmissivePeakTests` | SC-001, 006, 009 |
| `effects-27-x` | `python3 <export>/scripts/xcodebuild_package.py --package Packages/VisualCoreRendering --scheme VisualCoreRendering-Package --destination sim-27.2 --action test --result-name r04f05-effects-27-x --only-testing VisualCoreEffectsTests` | old and new effect tests |
| `stills-27-x` | `python3 <export>/scripts/xcodebuild_package.py --package Packages/VisualCoreRendering --scheme VisualCoreRendering-Package --destination sim-27.2 --action test --result-name r04f05-stills-27-x --only-testing VisualCoreRenderingTests/Round4ShaderStillsTests VisualCoreEffectsTests/Round4GlowStillsTests` | SC-008 |
| `parity-26-x` | as `parity-27-x` with `--destination sim-26.5 --result-name r04f05-parity-26-x` | SC-006 on iOS 26.5 (answer O5) |
| `litpart-27-x` | as `parity-27-x` with `--result-name r04f05-litpart-27-x --only-testing VisualCoreRenderingTests/LitPartDrawingTests VisualCoreRenderingTests/LitPartTranslucentTests VisualCoreRenderingTests/LitDrawingLifecycleTests VisualCoreRenderingTests/LitPartRenderSceneTests VisualCoreRenderingTests/StillProbeTests` | 36 older tests, unedited |
| `games-input-27-x`, `games-lit-27-x`, `highlight-stills-equal`, `games-marks-27-x`, `games-seams-27-x` | the recorded games whose highlight or marks change a class, on iOS 27.2 (plan.md rows 43 to 48) | FR-013: counts and pictures unchanged |
| `stills-copy-equal` | `python3 scripts/compare_stills.py --a docs/architecture/shading-audit-round4/ios27 --b <export>/docs/architecture/shading-audit-round4/ios27 --limit 0` | exact copy |
| `includes-unchanged` | `git diff --exit-code --diff-filter=MDR <base> -- Packages/VisualCoreRendering/Sources/VisualCoreRendering/GLSL` | no old file changed |
| `games-unchanged`, `games-unchanged-w2` | `git diff --exit-code <parent> <commit> -- Packages/ExperiencesRound02 Packages/ExperiencesRound03`, for each package commit of this gate | no output; see Assumptions on parallel gates |
| `audit-probe` | `python3 .autonomy/private/lead-scripts/r04f05/audit_round4_shading.py . --audit docs/architecture/shading-audit-round4.md` | every declaration found; exit 1 while one is missing, so it runs after both commits |
| `audit-names` | `python3 scripts/check_doc_names.py docs/architecture/shading-audit-round4.md` | names in the baseline |
| `api` | `python3 scripts/check_public_api.py` | baseline equal, 0 undocumented (after `--update`) |
| `reference-1` | `python3 scripts/release_check.py --only reference-engine-xcframework reference-build-projectm-ios-sim reference-clean` | steps 1 … 3 |
| `reference-2-x` | `python3 <clone>/scripts/release_check.py --only reference-test-anglerendering-ios27 reference-test-anglerendering-ios26 projectm-reference-ios27 projectm-reference-ios26` | steps 4 … 7 |
| `render` | `python3 scripts/render_autocreator.py --check` | feature map rendered |
| `docs` | `python3 scripts/validate_docs.py` | exit 0 |
| `autocreator` | `python3 scripts/validate_autocreator.py` | exit 0 |
| `script-tests-a` | `python3 scripts/test_scripts.py -k '__main__.[A-L]*'` (alone) | exit 0 |
| `script-tests-b` | `python3 scripts/test_scripts.py -k '__main__.[M-Z]*'` (alone) | exit 0 |
| `script-tests-c` | `python3 scripts/test_scripts.py -k 'tool_tests_*'` (alone) | exit 0 |
| `catalog` | `python3 scripts/build_catalog.py --check` (last) | exit 0 |

Also required: every Spec Kit step with its skill, converge until nothing is appended, then seal and record. A run that
reports 0 tests is not a pass. No install, launch or test on a device before ImplementationLock-100.

## Traceability to prior completions

- **R04-F02 (renderer audit):** it proved GLSL ES 3.00, half-float targets and blending for these games. Its table asks
  for two draw buffers for the 11 glow games (its spec.md:75); this feature does not need them. No new capability is
  asked.
- **R04-F03 (math):** `LatticeRefraction` (VisualCoreMath/LatticeRefraction.swift:44) stays the truth of G24's
  refraction; P2 only colours it. Its audit leaves dispersion and caustics to rendering.
- **R04-F04 (geometry):** its spec.md:84 hands needs 10, 21 and 25 to this feature: P2, P3 and P4. `Mesh.tickRibbon`
  gives the tick coordinate that the ghost fade reads; `Mesh.loft` gives the light shafts.
- **Earlier F05 and bases:** R02-F06 (variants, prewarm), R02-F07 (emissive pass), R03-F05 (surface terms, deferred
  second target), R03-G10-05 (program table), R03-G19-05 (`TickBlend`). R03-G22-05 (research D10) and R03-G23-05
  (research D14) name the `breath` lift for the next gate that changes VisualCore.

## Files (proposed)

New:
- `Packages/VisualCoreRendering/Sources/VisualCoreRendering/LitProgramTable+Stages.swift` (P1)
- `Packages/VisualCoreRendering/Sources/VisualCoreRendering/GLSL/vc/disperse.glsl`, `…/vc/contour.glsl`,
  `…/vc/motion.glsl`, `…/vc/peak.glsl` (P2, P3, P4, peak cap)
- `Packages/VisualCoreRendering/Sources/VisualCoreRendering/LitPieceScene.swift` (test support, debug and automation)
- `Packages/VisualCore/Sources/VisualCoreShaderSource/DispersionShading.swift`, `ContourShading.swift`,
  `VertexMotion.swift`, `LitShading+Peak.swift` (the CPU twins), `ShadingVector.swift` (their internal vector steps)
- `Packages/VisualCore/Sources/VisualCoreEffectsGraph/GlowSetting+Key.swift`, `EmissiveReference+Peak.swift` (P5)
- `Packages/VisualCoreRendering/Sources/VisualCoreEffects/EffectShaders+EmissivePeak.swift` (P5 prefilter text)
- `Packages/VisualCore/Sources/VisualCoreParameters/TravellingWave+Breath.swift` (P6)
- `Packages/VisualCore/Tests/VisualCoreShaderSourceTests/DispersionShadingTests.swift`, `ContourShadingTests.swift`,
  `VertexMotionTests.swift`, `LitPeakTests.swift`, `ShaderTwinDigestTests.swift`
- `Packages/VisualCore/Tests/VisualCoreEffectsGraphTests/GlowKeyTests.swift`
- `Packages/VisualCore/Tests/VisualCoreParametersTests/TravellingWaveBreathTests.swift`
- `Packages/VisualCoreRendering/Tests/VisualCoreRenderingTests/LitProgramStageTests.swift`,
  `LitPieceSceneTests.swift`, `Round4ShaderParityTests.swift`, `Round4ShaderStillsTests.swift`
- `Packages/VisualCoreRendering/Tests/VisualCoreEffectsTests/EmissivePeakTests.swift`, `Round4GlowStillsTests.swift`
- `Packages/VisualCoreRendering/Tests/VisualCoreRenderingTests/LitPartReuseTests.swift` (FR-013)
- `docs/architecture/shading-audit-round4.md` and `docs/architecture/shading-audit-round4/ios27/` (6 PNGs, sums)
- `.autonomy/private/lead-scripts/r04f05/r04f05_model.py`, `…/audit_round4_shading.py` (private folder, not committed)

Modified:
- `R`/LitPartDrawing.swift (FR-013: a private store of kept renderers; no public line changes)
- `EG`/PassSchemas.swift (`key`), `FX`/EffectPasses.swift (`EmissivePass` picks the prefilter) and
  `FX`/EffectRenderer.swift (one internal test switch for the peak text)
- `EmissiveSchemaTests.swift` (its full parameter list at :17–21 gains `key`) and `ShaderBundleTests.swift` (its include
  list gains four names); `EmissivePassTests.swift` (its reference helper gains the key)
- `Packages/VisualCoreRendering/Package.swift`: the test target `VisualCoreEffectsTests` gains the products it imports
- `docs/api/visualcore-public-api.txt`, `docs/architecture/shaders.md`, both package READMEs,
  `docs/automatedtesting.md`, `README.md`, `docs/catalog/shared-feature-map.json` and the `Auto-Creator.md` rendered
  from it

## Assumptions

- An added emissive parameter with a default does not change a recorded graph digest, because a graph lists only the
  parameters its game gives. The plan checks this against every stored look digest.
- `games-unchanged` is judged by this gate's own commits, each against its parent, because Round 3 gates commit in their
  games meanwhile (corrected at tasks, 2026-12-27: K9 of plan.md).
- No shared ray-march shader is needed: the shared SDF functions exist, and the Crystal games judge exact solids whose
  meshes R04-F04 draws. If two games later march the same way, their scene features raise it.
- Projected caustics are contours of a slow wave field or `vc_gradientNoise`; no light transport is claimed.
- VisualCoreRendering does not build for macOS, so P1 and all GPU tests run on the simulator only.
- **Source provenance:** round4.md:480 (prompt) and section 3.2 (shader demand per game); the catalog `design` fields
  of R04-G01 … G25; Auto-Creator.md:3006; the constitution; docs/architecture/shaders.md:23–29 (variants);
  docs/architecture/shading-audit-round3.md:69; docs/architecture/batching-picking-audit-round3.md:124; and the
  file:line references above, all read on 2026-12-27.
