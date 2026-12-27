# Geometry audit for Round 4 (R04-F04)

**Date**: 2026-12-26 · **Gate**: R04-F04 · **Prior completions**: R03-F04
([geometry audit](geometry-audit-round3.md)), R04-F03 ([math audit](math-audit-round4.md)), R02-F05, R02-F08 and
R03-G21-04 · **Specification**: [R04-F04](../../specs/r04-f04-procedural-surface-ribbon-and-shape/spec.md)

**Verdict:** the 25 Round 4 games have 58 geometry needs in 8 families. One existing builder covers 20 of them, 17 are
compositions of existing builders, 12 are served by the four builders this gate added (L1 … L4), none is pending, and
9 are portrayal that belongs to the shader and render features R04-F05 and R04-F06. No module was added. The four
builders give the digests of an independent model on the macOS host and on the iOS 27.2 and 26.5 simulators (§4), and
five stills show them on iOS 27.2 (§5).

- **Source of the needs:** the `geometry`, `hero_art` and `pitch` texts of R04-G01 … R04-G25 in
  `docs/catalog/experience-catalog.json`. The words "thin edge emissive" of need 3 come from the visual recipe of each
  game in `docs/archive/planning/rounds/round4.md`.
- **Places:** paths are relative to `Packages/VisualCore/Sources/`. Line numbers are those of commit `24d68d8d8`, the
  commit that made the two older builders forward to the new ones.
- **Checks:** `model/audit_round4_geometry.py` of the specification compares every file and line below with the
  sources, and every row with its own list. `scripts/check_doc_names.py` checks that the cited names are public.
- **The games are not built yet.** This audit says what each one should call. It does not say that a game works.

## 1. Totals

| Verdict | Needs | Meaning |
|---|---|---|
| covered | 20 | one existing builder makes the shape, with the existing inputs it takes |
| composition | 17 | existing builders used together; no new code in VisualCore |
| lift | 12 | served by a builder of this gate: L1 7 needs, L2 2, L3 1, L4 2 |
| pending | 0 | waits for a builder of another gate |
| portrayal | 9 | a shader or render effect; not geometry |

The needs name 54 declarations: 44 that existed when the specification was drafted, 2 that R03-G21-04 added since, and
the 8 of the four lifts.

## 2. Needs by family

The column "Mesh" says when the mesh is made. It is guidance for the games, not a measurement:

- **once:** built once per shape or level. Motion is a model matrix.
- **rebuilt:** built again when the named rule state changes.
- **no mesh:** the need adds no mesh of its own.

**No mesh is built per frame.** An animation between two rule states moves a matrix or a shader value.
`PartMeshDrawing` draws every part with the identity matrix. A part that moves by a matrix therefore needs a draw that
takes one, for example a `DrawItem`, which carries one matrix per instance.

### Crystal solids

7 games: G01 Icy Polyhedron, G02 Crystal Phase Shift, G03 Diamond Pulse, G04 Octahedral Orchard, G19 Lattice
Bloom, G20 Glass Knot Studio and G25 Prism Terrace.

| # | Games | Need (catalog wording) | Declarations | Mesh | Verdict |
|---|---|---|---|---|---|
| 1 | G01, G02, G03, G04, G19, G20, G25 | geometry "generated bevel prisms" | `PolytopeMeshes.chamfered` VisualCoreScenes/PolytopeMeshes.swift:97; `PolytopeMeshes.mesh` VisualCoreScenes/PolytopeMeshes.swift:49 | rebuilt: a cleave | covered |
| 2 | G01, G02, G03, G04, G19, G20, G25 | hero "beveled polyhedra" with flat facets | `PolytopeMeshes.mesh` VisualCoreScenes/PolytopeMeshes.swift:49 | rebuilt: a cleave | covered |
| 3 | G01, G02, G03, G04, G19, G20, G25 | visual recipe "thin edge emissive" / G01 "glowing beveled edge networks" | `PolytopeMeshes.edgeTubes` VisualCoreScenes/PolytopeMeshes.swift:142 | rebuilt: a cleave | covered |
| 4 | G01, G03, G04, G16 | a chosen edge or edge subset glows (G01 "reconfigure edges", G03 flash route, G04 joints, G16 "selected-edge glow") | `PolytopeMeshes.edges` VisualCoreScenes/PolytopeMeshes+Edges.swift:49; `PolytopeEdge` VisualCoreScenes/PolytopeMeshes+Edges.swift:15; `PolytopeMeshes.edgeTubes(edges:)` VisualCoreScenes/PolytopeMeshes+Edges.swift:78 | rebuilt: another edge choice | lift L2 |
| 5 | G01, G02, G03, G04, G19, G20, G25 | win "adjacency topology match": the contact region drawn (a face region, or an edge or vertex region without faces) | `PolytopeContact` VisualCoreMath/ExactPolytope+Contact.swift:36; `PolytopeMeshes.points` VisualCoreScenes/PolytopeMeshes+Edges.swift:38; `PolytopeMeshes.mesh` VisualCoreScenes/PolytopeMeshes.swift:49; `Mesh.capsule` VisualCoreScenes/MeshPlacement.swift:147; `Mesh.sphere(centre:)` VisualCoreScenes/MeshPlacement.swift:124 | rebuilt: a changed contact | lift L2 |
| 6 | G01, G02, G03, G04, G19, G20, G25 | win "place, cleave or rotate pieces": placed and cleaved pieces drawn | `ExactPolytope.placed` VisualCoreMath/ExactPolytope+Placement.swift:82; `ExactPolytope.clipped` VisualCoreMath/ExactPolytope.swift:232; `PolytopeMeshes.mesh` VisualCoreScenes/PolytopeMeshes.swift:49 | rebuilt: a placement or a cleave | composition |
| 7 | G01, G02, G03, G04, G19, G20, G25 | hero "instanced lattices" | `LatticeLayout.cellCentre` VisualCoreScenes/LatticeLayout.swift:17; `DrawItem` VisualCoreScenes/BatchPlanner.swift:141; `BatchPlanner.plan` VisualCoreScenes/BatchPlanner.swift:194; `InstanceOrder.backToFront` VisualCoreScenes/InstanceOrder.swift:11 | once | composition |
| 8 | G01, G02, G03, G04, G19, G20, G25 | hero "faceted signed-distance fields" | `SDFShape.intersection` VisualCoreScenes/SDFShape.swift:151; `SDFShape.glslFunction` VisualCoreScenes/SDFShaderSource.swift:14 | no mesh | portrayal |
| 9 | G01, G02, G03, G04, G19, G20, G25 | geometry "layered facet reflection and gradient interiors": nested inner shells | `Mesh.framed` VisualCoreScenes/MeshPlacement+Frame.swift:35; `Mesh.translated` VisualCoreScenes/MeshPlacement.swift:28 | rebuilt: a cleave | lift L1 |
| 10 | G01, G02, G03, G04, G19, G20, G25 | geometry "layered facet reflection", hero "faux dispersion" (shading) | none | no mesh | portrayal |
| 11 | G02 | "tiny voxel cells snap into new reflective-looking structures" | `Mesh.bevelledBox` VisualCoreScenes/MeshShapes.swift:366; `LatticeLayout.cellCentre` VisualCoreScenes/LatticeLayout.swift:17; `Mesh.translated` VisualCoreScenes/MeshPlacement.swift:28 | once | composition |
| 12 | G03, G25 | "gemstone machinery" and beams that "redirect" through it | `ExactPolytope.clipped` VisualCoreMath/ExactPolytope.swift:232; `PolytopeMeshes.mesh` VisualCoreScenes/PolytopeMeshes.swift:49; `HalfSpace.firstExits` VisualCoreMath/HalfSpace+Ray.swift:50; `Mesh.tube(path:)` VisualCoreScenes/MeshShapes.swift:228 | gem once; rebuilt: a changed beam route | composition |
| 13 | G04 | "branching octahedron clusters" joined into a canopy | `ExactPolytope.clipped` VisualCoreMath/ExactPolytope.swift:232; `PolytopeMeshes.mesh` VisualCoreScenes/PolytopeMeshes.swift:49; `Mesh.capsule` VisualCoreScenes/MeshPlacement.swift:147; `Mesh.merged` VisualCoreScenes/CurveMeshes.swift:145 | solids once; rebuilt: a changed connection | composition |
| 14 | G19 | "instanced translucent polyhedra form kaleidoscopic architecture" | `ExactPolytope.placed` VisualCoreMath/ExactPolytope+Placement.swift:82; `PolytopeMeshes.mesh` VisualCoreScenes/PolytopeMeshes.swift:49; `DrawItem` VisualCoreScenes/BatchPlanner.swift:141; `InstanceOrder.backToFront` VisualCoreScenes/InstanceOrder.swift:11 | once | composition |
| 15 | G20 | "tubular spline geometry": transparent ropes | `CatmullRomSpline` VisualCoreScenes/CurveSplines.swift:86; `CurveSampler.sample` VisualCoreScenes/CurveSampler.swift:127; `Mesh.tube(samples:)` VisualCoreScenes/CurveMeshes.swift:82 | rebuilt: a rope move | covered |
| 16 | G20 | "interlocking crystal loops" at arbitrary tilts | `Mesh.aligned` VisualCoreScenes/MeshPlacement+Frame.swift:68; `Mesh.band` VisualCoreScenes/MeshPlacement.swift:80; `Mesh.tube(path:)` VisualCoreScenes/MeshShapes.swift:228 | once | lift L1 |
| 17 | G25 | "stack rotating faceted platforms" | `MeshOutline.polar` VisualCoreScenes/MeshOutline+Polar.swift:30; `Mesh.flatPrism` VisualCoreScenes/MeshPlacement.swift:61; `Mesh.revolution` VisualCoreScenes/MeshShapes.swift:75; `Mesh.withFlatNormals` VisualCoreScenes/MeshNormals.swift:131 | once | composition |

- **Need 5:** the contact class chooses the drawing. A face region is a mesh, an edge region has 2 points and is a
  capsule, a vertex region has 1 point and is a sphere. `PolytopeMeshes.mesh` alone draws nothing for the last two.
- **Need 9:** a shell of scale s about the centre c is `Mesh.framed` with the coordinate axes, scale s and origin
  c · (1 − s).

### Wave mathematics

1 game: G05 Echo Harmonics.

| # | Games | Need (catalog wording) | Declarations | Mesh | Verdict |
|---|---|---|---|---|---|
| 18 | G05 | geometry "parallel-transport ribbons" | `HarmonicCurves.samples` VisualCoreScenes/HarmonicCurves.swift:29; `Mesh.ribbon` VisualCoreScenes/CurveMeshes.swift:32; `CurveFrames.parallelTransport` VisualCoreScenes/CurveFrames.swift:39 | rebuilt: a frequency change | covered |
| 19 | G05 | hero "Fourier curve meshes" | `HarmonicCurves.samples` VisualCoreScenes/HarmonicCurves.swift:29; `Mesh.tube(samples:)` VisualCoreScenes/CurveMeshes.swift:82 | rebuilt: a frequency change | covered |
| 20 | G05 | hero "interference heightfields" | `HeightField.mesh` VisualCoreScenes/HeightField.swift:105; `Mesh.surface` VisualCoreScenes/MeshShapes.swift:29 | rebuilt: a frequency change | covered |
| 21 | G05 | "reveal resonant contours on solids", "interference color", "normal-based emission" | none | no mesh | portrayal |
| 22 | G05 | "expose a hidden geometric object" | `ExactPolytope.clipped` VisualCoreMath/ExactPolytope.swift:232; `PolytopeMeshes.mesh` VisualCoreScenes/PolytopeMeshes.swift:49; `Mesh.revolution` VisualCoreScenes/MeshShapes.swift:75 | once | composition |

### Temporal puzzles

5 games: G06 Memory Marble, G07 Echoes of Stone, G08 Hourglass Gravity, G15 Clockwave Harbor and G21 Time Ribbon
Relay.

| # | Games | Need (catalog wording) | Declarations | Mesh | Verdict |
|---|---|---|---|---|---|
| 23 | G06, G07, G08, G15, G21 | geometry "motion trails" coded by tick (G08 past and future arcs, G21 branching past, G06 retrace, G15 stacked) | `Mesh.tickRibbon` VisualCoreScenes/CurveMeshes+Ticks.swift:35; `Mesh.ribbon` VisualCoreScenes/CurveMeshes.swift:32; `CurveSamples` VisualCoreScenes/CurveSampler.swift:11 | rebuilt: a changed timeline | lift L3 |
| 24 | G06, G07, G08, G15, G21 | geometry "ghost snapshots" (one marker per earlier tick) | `Mesh.beads` VisualCoreScenes/MeshPlacement+Beads.swift:35; `BeadShape` VisualCoreScenes/MeshPlacement+Beads.swift:13 | rebuilt: a changed timeline | covered |
| 25 | G06, G07, G08, G15, G21 | geometry "reversible shader deformation" | none | no mesh | portrayal |
| 26 | G06 | "translucent ghost marbles retrace glowing splines" | `Mesh.sphere(centre:)` VisualCoreScenes/MeshPlacement.swift:124; `CatmullRomSpline` VisualCoreScenes/CurveSplines.swift:86; `Mesh.tube(samples:)` VisualCoreScenes/CurveMeshes.swift:82 | marble once; rebuilt: a changed trajectory | covered |
| 27 | G07 | "carve a stone", "successive glowing temporal shadow maps" | `ExactPolytope.clipped` VisualCoreMath/ExactPolytope.swift:232; `PolytopeMeshes.mesh` VisualCoreScenes/PolytopeMeshes.swift:49; `ShadowProjector.project` VisualCoreScenes/ShadowProjection.swift:224; `Mesh.flatPrism` VisualCoreScenes/MeshPlacement.swift:61 | rebuilt: a carve or a changed shadow | composition |
| 28 | G08 | hourglass and "falling pearls" | `Mesh.revolution` VisualCoreScenes/MeshShapes.swift:75; `Mesh.sphere(centre:)` VisualCoreScenes/MeshPlacement.swift:124 | once | covered |
| 29 | G15 | "stacked orbit trails" (closed loops on tilted planes, one layer per loop) | `CurveSamples` VisualCoreScenes/CurveSampler.swift:11; `Mesh.ribbon` VisualCoreScenes/CurveMeshes.swift:32; `Mesh.translated` VisualCoreScenes/MeshPlacement.swift:28 | once | composition |

- **Need 23:** the shown tick is a value for the shader, not a reason to rebuild the ribbon: v below shown tick ÷
  (T − 1) is the past.
- **Need 24:** `Mesh.beads` and `BeadShape` were lifted by R03-G21-04 after the spec was drafted, so this need moved
  from pending to covered. A trail that never moved has no ribbon and is drawn as a bead.

### Chromatic logic

3 games: G09 Color Vortex, G13 Lumen Sudoku and G18 Iridescent Channels.

| # | Games | Need (catalog wording) | Declarations | Mesh | Verdict |
|---|---|---|---|---|---|
| 30 | G09, G13, G18 | geometry "translucent solids" | `PolytopeMeshes.mesh` VisualCoreScenes/PolytopeMeshes.swift:49; `Mesh.bevelledBox` VisualCoreScenes/MeshShapes.swift:366; `InstanceOrder.backToFront` VisualCoreScenes/InstanceOrder.swift:11 | once | covered |
| 31 | G09, G13, G18 | geometry "emissive edge tubes" | `PolytopeMeshes.edgeTubes` VisualCoreScenes/PolytopeMeshes.swift:142 | once | covered |
| 32 | G09, G13, G18 | hero "spline light tubes" | `CatmullRomSpline` VisualCoreScenes/CurveSplines.swift:86; `CurveSampler.sample` VisualCoreScenes/CurveSampler.swift:127; `Mesh.tube(samples:)` VisualCoreScenes/CurveMeshes.swift:82 | rebuilt: a changed route | covered |
| 33 | G09, G13, G18 | geometry "GLSL color wheel" (the wheel's sectors) | `MeshOutline.annularSector` VisualCoreScenes/MeshOutline.swift:26; `Mesh.flatPrism` VisualCoreScenes/MeshPlacement.swift:61; `Mesh.sectorRing` VisualCoreScenes/MeshPlacement+SectorRing.swift:26 | once | composition |
| 34 | G09, G13, G18 | hero "procedural glass polygons" | `Mesh.flatPrism` VisualCoreScenes/MeshPlacement.swift:61; `MeshOutline.polar` VisualCoreScenes/MeshOutline+Polar.swift:30; `MeshOutline.glyphShape` VisualCoreScenes/MeshOutline+HueGlyph.swift:40 | once | covered |
| 35 | G09 | "spiraling spectral particles converge on a bright core" | none | no mesh | portrayal |
| 36 | G13 | "layered cubes" forming "volumetric patterns" | `LatticeLayout.cellCentre` VisualCoreScenes/LatticeLayout.swift:17; `Mesh.bevelledBox` VisualCoreScenes/MeshShapes.swift:366; `DrawItem` VisualCoreScenes/BatchPlanner.swift:141 | once | composition |
| 37 | G18 | "transparent tube networks", "branching tubes" | `Mesh.tube(path:)` VisualCoreScenes/MeshShapes.swift:228; `Mesh.sphere(centre:)` VisualCoreScenes/MeshPlacement.swift:124; `Mesh.merged` VisualCoreScenes/CurveMeshes.swift:145 | once | composition |

### Shadow construction

5 games: G10 Candle Geometry, G11 Umbra Rings, G12 Nightfall Sculptor, G14 Eclipse Lantern and G17 Longlight
Labyrinth.

| # | Games | Need (catalog wording) | Declarations | Mesh | Verdict |
|---|---|---|---|---|---|
| 38 | G10, G11, G12, G14, G17 | hero "procedural solids" (occluders) | `PolytopeMeshes.mesh` VisualCoreScenes/PolytopeMeshes.swift:49; `ConvexSolid.mesh` VisualCoreScenes/ConvexSolid.swift:203; `Mesh.revolution` VisualCoreScenes/MeshShapes.swift:75 | once; G12 rebuilt: a transform step | covered |
| 39 | G10, G11, G12, G14, G17 | hero "CPU polygonal 3D shadow projections" drawn on the receiver | `ShadowProjector.project` VisualCoreScenes/ShadowProjection.swift:224; `ShadowProjector.outline` VisualCoreScenes/ShadowProjection.swift:248; `Mesh.flatPrism` VisualCoreScenes/MeshPlacement.swift:61 | rebuilt: a lamp or solid step | composition |
| 40 | G10, G11, G12, G14, G17 | geometry "light shaft geometry" | `Mesh.loft` VisualCoreScenes/MeshShapes+Loft.swift:38; `ShadowProjector.outline` VisualCoreScenes/ShadowProjection.swift:248; `ProjectionPlane.point` VisualCoreScenes/ShadowProjection.swift:78 | rebuilt: a lamp or solid step | lift L4 |
| 41 | G10, G11, G12, G14, G17 | hero "soft shadow approximation" (a penumbra band around the outline) | `Mesh.loft` VisualCoreScenes/MeshShapes+Loft.swift:38; `ShadowProjector.outline` VisualCoreScenes/ShadowProjection.swift:248 | rebuilt: a lamp or solid step | lift L4 |
| 42 | G11, G14 | "orbital rings", "concentric iridescent edges", "orbital shadow choreography" on tilted planes | `Mesh.aligned` VisualCoreScenes/MeshPlacement+Frame.swift:68; `Mesh.band` VisualCoreScenes/MeshPlacement.swift:80; `Mesh.tube(path:)` VisualCoreScenes/MeshShapes.swift:228 | once | lift L1 |
| 43 | G12 | "slowly morphing signed-distance solid" | `SDFShape.glslFunction` VisualCoreScenes/SDFShaderSource.swift:14 | no mesh | portrayal |
| 44 | G14 | "planets and lamps" | `Mesh.sphere(centre:)` VisualCoreScenes/MeshPlacement.swift:124; `Mesh.uvSphere` VisualCoreScenes/MeshGenerators.swift:77 | once | covered |
| 45 | G17 | "maze geometry", sundial | `LatticeLayout.bed` VisualCoreScenes/LatticeLayout.swift:30; `Mesh.bevelledBox` VisualCoreScenes/MeshShapes.swift:366; `Mesh.flatPrism` VisualCoreScenes/MeshPlacement.swift:61 | once | composition |

- **Needs 40 and 41:** `ShadowProjector.outline` returns a convex hull. It does not say which vertex of the solid made
  which point, and `Mesh.loft` needs two loops of equal count, so the game pairs them. One way, not built or tested
  here: move every outline point the same fraction towards the lamp for a shaft, or outwards for a penumbra band.

### Spatial puzzles

1 game: G16 Prism Pathways.

| # | Games | Need (catalog wording) | Declarations | Mesh | Verdict |
|---|---|---|---|---|---|
| 46 | G16 | "translucent prisms" facing arbitrary directions | `Mesh.framed` VisualCoreScenes/MeshPlacement+Frame.swift:35; `Mesh.extrusion` VisualCoreScenes/MeshShapes.swift:160 | once | lift L1 |
| 47 | G16 | "SDF-style surfaces" | `SDFShape.glslFunction` VisualCoreScenes/SDFShaderSource.swift:14 | no mesh | portrayal |
| 48 | G16 | "wavelength-band beams" | `Mesh.tube(path:)` VisualCoreScenes/MeshShapes.swift:228; `Mesh.capsule` VisualCoreScenes/MeshPlacement.swift:147 | rebuilt: a changed beam route | covered |

### Wave optics

2 games: G22 Gemstone Telegraph and G24 Refraction Foundry.

| # | Games | Need (catalog wording) | Declarations | Mesh | Verdict |
|---|---|---|---|---|---|
| 49 | G22, G24 | geometry "beam cylinders" | `Mesh.tube(path:)` VisualCoreScenes/MeshShapes.swift:228 | rebuilt: a changed beam route | covered |
| 50 | G22, G24 | hero "analytic beam volumes" (widening cones along a beam) | `Mesh.aligned` VisualCoreScenes/MeshPlacement+Frame.swift:68; `Mesh.revolution` VisualCoreScenes/MeshShapes.swift:75 | rebuilt: a changed beam route | lift L1 |
| 51 | G22, G24 | "projected caustics", "chromatic dispersion approximations", "SDF optics", "gradient materials" | none | no mesh | portrayal |
| 52 | G22 | "faceted prism towers", "faceted gems" | `ExactPolytope.clipped` VisualCoreMath/ExactPolytope.swift:232; `PolytopeMeshes.chamfered` VisualCoreScenes/PolytopeMeshes.swift:97; `PolytopeMeshes.mesh` VisualCoreScenes/PolytopeMeshes.swift:49; `Mesh.flatPrism` VisualCoreScenes/MeshPlacement.swift:61 | once | composition |
| 53 | G24 | "shape virtual lenses" on an optical axis, "glass furnace" | `Mesh.aligned` VisualCoreScenes/MeshPlacement+Frame.swift:68; `Mesh.revolution` VisualCoreScenes/MeshShapes.swift:75 | rebuilt: a lens change | lift L1 |

### Acoustic geometry

1 game: G23 Soundglass Observatory.

| # | Games | Need (catalog wording) | Declarations | Mesh | Verdict |
|---|---|---|---|---|---|
| 54 | G23 | geometry "expanding ring meshes" | `Mesh.band` VisualCoreScenes/MeshPlacement.swift:80; `Mesh.sectorRing` VisualCoreScenes/MeshPlacement+SectorRing.swift:26 | once | covered |
| 55 | G23 | geometry "volumetric-look pulse shells" | `Mesh.sphere(centre:)` VisualCoreScenes/MeshPlacement.swift:124 | once | covered |
| 56 | G23 | geometry "glowing distance bands" | none | no mesh | portrayal |
| 57 | G23 | hero "instanced line meshes" | `Mesh.tube(path:)` VisualCoreScenes/MeshShapes.swift:228; `Mesh.strip` VisualCoreScenes/MeshShapes+Strip.swift:37; `DrawItem` VisualCoreScenes/BatchPlanner.swift:141 | once | composition |
| 58 | G23 | "iridescent sheet deformations", "tilt sound-sensitive glass" | `Mesh.framed` VisualCoreScenes/MeshPlacement+Frame.swift:35; `Mesh.surface` VisualCoreScenes/MeshShapes.swift:29; `HeightField.mesh` VisualCoreScenes/HeightField.swift:105 | rebuilt: a sheet step | lift L1 |

## 3. The four lifts

All four are pure functions in VisualCoreScenes. They refuse bad input with a `MeshError` and return no partial mesh.

| Lift | Declarations | Serves needs | Games |
|---|---|---|---|
| L1 frame placement | `Mesh.framed` VisualCoreScenes/MeshPlacement+Frame.swift:35; `Mesh.aligned` VisualCoreScenes/MeshPlacement+Frame.swift:68 | 9, 16, 42, 46, 50, 53, 58 | 13: G01, G02, G03, G04, G11, G14, G16, G19, G20, G22, G23, G24, G25 |
| L2 polytope points and chosen edges | `PolytopeMeshes.points` VisualCoreScenes/PolytopeMeshes+Edges.swift:38; `PolytopeMeshes.edges` VisualCoreScenes/PolytopeMeshes+Edges.swift:49; `PolytopeEdge` VisualCoreScenes/PolytopeMeshes+Edges.swift:15; `PolytopeMeshes.edgeTubes(edges:)` VisualCoreScenes/PolytopeMeshes+Edges.swift:78 | 4, 5 | 8: G01, G02, G03, G04, G16, G19, G20, G25 |
| L3 tick ribbon | `Mesh.tickRibbon` VisualCoreScenes/CurveMeshes+Ticks.swift:35 | 23 | 5: G06, G07, G08, G15, G21 |
| L4 loft | `Mesh.loft` VisualCoreScenes/MeshShapes+Loft.swift:38 | 40, 41 | 5: G10, G11, G12, G14, G17 |

These are planned callers. Inside VisualCore two older builders already use the lifts:

- `Mesh.capsule` VisualCoreScenes/MeshPlacement.swift:147 shares the internal loop of L1.
- `PolytopeMeshes.edgeTubes` VisualCoreScenes/PolytopeMeshes.swift:142 forwards to L2.

| Lift | Vertices | Indices | Cost | Facing |
|---|---|---|---|---|
| L1 | as the input | as the input | O(vertices), one copy of the mesh | as the input: winding is kept and mirrors are refused |
| L2 tubes | E · 2 · (sides + 1) for E edges | E · 6 · sides | O(Σ k log Σ k + E · sides) for the Σ k corners of all faces | outside only; the tubes have no caps |
| L3 | 2 · runs | 6 · (runs − 1) | O(T) for T ticks | one side, the one its frame normal points to |
| L4 | 4 · q for q quads | 6 · q | O(n) for n points per loop | one side, the one (b − a) × (d − a) points to; no caps |

- **One-sided surfaces:** `MeshRenderer` culls back faces, so a ribbon or a loft vanishes when seen from behind. A game
  that shows both sides draws two. For a loft it swaps the direction of both loops.
- **Scene budget:** the builders check the budget of one mesh, not of a scene. Tubes along all 48 edges of 30 pieces
  with 32 sides are 95,040 vertices. A game should tube only the edges that matter and count them in its own detail
  rows.

### Build times

Release build on the macOS host, one run, check `compile-time`. They are not device figures, and no test asserts them.

| Lift | Input | Vertices | Indices | Milliseconds |
|---|---|---|---|---|
| L1 | a plane, aligned along (1, 2, 2) with scale 2 | 66,049 | 393,216 | 0.364 |
| L2 | all 48 edges of the chamfered octahedron, 32 sides | 3,168 | 9,216 | 0.353 |
| L3 | 65,536 ticks, all distinct | 131,072 | 393,210 | 5.968 |
| L4 | an open loft of 16,384 points per loop | 65,532 | 98,298 | 1.117 |

Memory and device frame time: not measured. They belong to the device campaign.

## 4. Digests

The values below are printed by the two Python models of the specification (checks `model` and `ribbon-check`). The host
suites assert the same values and passed.

| Lift | Fixture | SHA-256 |
|---|---|---|
| L1 | cube aligned along (1, 2, 2) at (1, 2, 3) | `01cc5914d4da7a117b73cf4eefd2cbbfee698a291b04bc5aba99beac8d956ceb` |
| L1 | cube in the cyclic frame at (−1, 0.5, 4), scale 2.5 | `540cb35372e5e457e30f15609d26c676a566533a0cf8c283efb3529c9b83bf31` |
| L1 | cube aligned along +z, scale 0.75 | `0b2fc5ff9ce8bc355519c937f207703b0d25d4ec850ca38d84b9dedf63325c79` |
| L1 | cube in the identity frame, equal to the committed cube | `b480169715d578c85a67d1817629ad16c2448101954d4f3e606fc2a32899e682` |
| L2 | wedge, 8 points | `a610f7006bd9e0ea6e0ba09864995e240695cd6c632856bd79f3b7bffd072c0a` |
| L2 | wedge, 12 edges | `5f018764c677c148007206bd575e92bc2f73f6d4a51a1ec396bd715b3938ab3b` |
| L2 | octahedron, 6 points | `23d666d7175c18621e3aed6d0502721803645fd83985038f1ad0a6f41dc6a484` |
| L2 | octahedron, 12 edges | `e7eab410fd6ea12828ca0f1996ad4230cbf2248ad2c7c3d2a652232c34848f74` |
| L2 | unit cube, 8 points | `6b43e5e3e3d0639b1867c34a4805e2ac7d8ef1463c1db4bb9eec9eb331c795aa` |
| L2 | unit cube, 12 edges | `2ae3a5ffea1f091d7263d1d17649f5c96ebe5cb3565e8c8e8a7986a5a98751b6` |
| L3 | trail of 8 ticks, texture stream | `3e02dbbab275269d4270c99d5944be3f40caf613ba8af904f3e391053e4a98b4` |
| L3 | the same trail, width 0.25, default normal | `7c6b2ccadecbb55022ffa97a25ac23c9fe4d235851191350fb71fcf078c503d6` |
| L3 | the same trail, width 0.25, initial normal +z | `8012d4b8354621289d95beb66acc121f9ca320172b872df49be362f3c83c1646` |
| L3 | the same trail, widths 0.1 … 0.8 by tick, initial normal +z | `4464907078296204b0982f981dbd4f86bda8dc6c3b40960c34bb66c68290d31d` |
| L4 | closed frustum, 16 vertices, 24 indices | `45f82917113932ddeb9a9f77270e77265f8383361cf86d6985899733966a9158` |
| L4 | open band, 8 vertices, 12 indices | `8d17dcb9fa8973d657574504b5a580e4b4a35f189eb67328bfc3f650b55de7b2` |

One more L2 value is not from the models. Tubes along all edges of the unit cube (radius 0.05, 6 sides) keep the digest
committed by R03-F04, `c29ca9b9745098e35638635a152a3e856c99de977215a94ab2bd9f45c6854d00`.

| Lift | Host suite | Tests | Host check | iOS 27.2 | iOS 26.5 |
|---|---|---|---|---|---|
| L1 | MeshFrameTests | 13 | `suite-frame-r2`, exit 0 | `scenes-27-x`, exit 0 (12 tests); `suite-frame-27`, exit 0 (all 13) | `scenes-26-x`, exit 0 (12 tests; the overflow test came later and has no iOS 26.5 run) |
| L2 | PolytopeEdgesTests | 16 | `suite-edges`, exit 0 | `scenes-27-x`, exit 0 | `scenes-26-x`, exit 0 |
| L3 | TickRibbonTests | 10 | `suite-ticks`, exit 0 | `scenes-27-x`, exit 0 | `scenes-26-x`, exit 0 |
| L4 | MeshLoftTests | 8 | `suite-loft`, exit 0 | `scenes-27-x`, exit 0 | `scenes-26-x`, exit 0 |

**Older meshes after the two forwards (host):**

- `capsule-pins-r2`: 3 capsule digests, recorded before the change, hold.
- `scene-pins`: the pinned scene digests of 15 Round 3 games hold.
- `host-scenes`: 911 tests in 93 suites passed.

## 5. Stills

Five 64 × 64 pictures drawn off screen by the real renderer (OpenGL ES → ANGLE → Metal) on the iOS 27.2 simulator, by
the suite Round4GeometryStillsTests (`stills-27-x`: 5 tests, exit 0). In every still all covered pixels are drawn and
none is stray. The measured covered pixels and the offset (distance of their centre from the projected centre of the
bounds) equal the plan's predictions.

| Still | Lift | Shows | Covered pixels | Offset (px) | SHA-256 |
|---|---|---|---|---|---|
| [framed-cube](geometry-audit-round4/ios27/framed-cube.png) | L1 | the cube aligned along (1, 2, 2) | 337 | 0.61 | `a7a3422cfb93283ef61700dbcb6af9eac3631dba6fe777072d64ee577493d840` |
| [wedge-edges](geometry-audit-round4/ios27/wedge-edges.png) | L2 | the 5 edges of the wedge's cut facet as tubes | 62 | 1.33 | `e34e563032e1021375c5a0090cafdd1263b0a740cb3f5fd15f5174ffd4f6aee8` |
| [tick-ribbon](geometry-audit-round4/ios27/tick-ribbon.png) | L3 | the 8-tick trail, width 0.5 | 110 | 1.37 | `01d0106303ebe5daeeb0e107073268136ab46ab49aef17ccaee194c7c88b51ed` |
| [frustum-loft](geometry-audit-round4/ios27/frustum-loft.png) | L4 | the closed frustum | 558 | 3.38 | `213e52f0504cdc7202f304c247bcf473eb25a76ffaaabc55b987e3ca586be90f` |
| [crystal-joint](geometry-audit-round4/ios27/crystal-joint.png) | L2, composed | a chamfered octahedron with a capsule on its edge contact region | 211 | 1.51 | `ee2aa7c2bf79b8ae66312046b3ee0db4b88817f181cbc55e6fb775b08cfdda7d` |

The wedge's cut facet is seen almost from the side, so its five edges draw as a narrow loop. In the crystal joint the
capsule stands clear of the solid. The chamfer of depth 1 cuts the edge back, and the capsule marks the contact of the
solids before the chamfer. A game chamfers less.

## 6. Notes for the games

- **Points on a ring:** `SpokeLayout.point` VisualCoreScenes/SpokeLayout.swift:21
  can place the emitters of G09, the rings of G11 and the vessels of G15. It is a layout, not a mesh, so no need above
  counts it.
- **Ghost snapshots:** `Mesh.beads` VisualCoreScenes/MeshPlacement+Beads.swift:35
  with `BeadShape` VisualCoreScenes/MeshPlacement+Beads.swift:13
  makes one merged mesh of all marks. L3 is the trail between them.
- **Tick runs:** L3 groups resting ticks with the internal helper CurveSamples.runs, which the initialiser of
  `CurveSamples` also uses. There is one drop rule, not two.
- **Fixed placement or matrix:** L1 bakes a placement into the vertices. Use it for a fixed tilt, for parts that are
  merged, and for parts drawn with the identity matrix. A part that moves on its own keeps its mesh and gets a matrix.
- **Not in VisualCore on purpose:** a general matrix transform of a mesh (mirrors and uneven scale break winding and
  normals), a CPU mesher for signed-distance fields, and a loft to a single point.
