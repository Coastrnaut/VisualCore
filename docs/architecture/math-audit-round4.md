# Math audit for Round 4 (R04-F03)

**Date**: 2026-12-26 · **Gate**: R04-F03 · **Prior completions**: R03-F03
([math audit](math-audit-round3.md)), R03-F04, R02-F12, R02-F13, R02-F23 and R02-F24 ·
**Specification**: [R04-F03](../../specs/r04-f03-mathematical-kernels-and-bounded-nu/spec.md)

**Verdict:** of the 51 math needs of the 25 Round 4 games, 35 are served by existing declarations, 2 by adapters that
compose existing declarations, 5 by four new kernels (K1 … K4), 4 belong to one game each and 5 are portrayal only.
The new kernels are pure and deterministic. K1, K2 and K4 are in VisualCoreMath. K3 is in VisualCoreScenes beside
`MaskComparison`. Their golden hashes are the predictions of an independent model. The per-platform results are filled
in from the run-check logs at implement (§5); until then they read "pending".

Source of the needs: the catalog `design` fields (`state_model`, `solver`, `numeric_risks`, `win_predicate`,
`geometry`) and `pitch` of R04-G01 … R04-G25 in `docs/catalog/experience-catalog.json`, and the R4-F03 section of
`docs/archive/planning/rounds/round4.md` (line 332). Declarations were found by listing every `public` declaration of
VisualCoreMath, VisualCoreSimulation and VisualCoreScenes; every name below was opened and read. Paths are relative to
`Packages/VisualCore/Sources/`; line numbers are those of commit `4b62b10b8`, the last commit that changed those
sources before this gate. `python3 scripts/check_doc_names.py docs/architecture/math-audit-round4.md` checks that every
cited name is in the API baseline.

## 1. Round 4 families and games

| Family (catalog `family`) | Core abstraction | Games |
|---|---|---|
| Crystal solids (7) | convex-solid graph | G01 Icy Polyhedron, G02 Crystal Phase Shift, G03 Diamond Pulse, G04 Octahedral Orchard, G19 Lattice Bloom, G20 Glass Knot Studio, G25 Prism Terrace |
| Temporal puzzles (5) | fixed-step timeline | G06 Memory Marble, G07 Echoes of Stone, G08 Hourglass Gravity, G15 Clockwave Harbor, G21 Time Ribbon Relay |
| Shadow construction (5) | projective shadow geometry | G10 Candle Geometry, G11 Umbra Rings, G12 Nightfall Sculptor, G14 Eclipse Lantern, G17 Longlight Labyrinth |
| Chromatic logic (3) | spectral constraint grid | G09 Color Vortex, G13 Lumen Sudoku, G18 Iridescent Channels |
| Wave optics (2) | ray/wave optical graph | G22 Gemstone Telegraph, G24 Refraction Foundry |
| Wave mathematics (1) | harmonic field | G05 Echo Harmonics |
| Spatial puzzles (1) | finite polyhedral space | G16 Prism Pathways |
| Acoustic geometry (1) | pulse propagation graph | G23 Soundglass Observatory |

## 2. Need-by-need audit (51 needs)

Verdicts:

- **reuse:** an existing declaration provides the contract.
- **adapter:** existing declarations composed by a documented call path; no new kernel.
- **new Kn:** genuinely missing and shared by two or more games; added by this gate.
- **game:** used by one game only, so it belongs to that game's feature, not to VisualCore.
- **render:** portrayal only, owned by the render features R04-F04 … F06; never game truth.

### Crystal solids (G01, G02, G03, G04, G19, G20, G25)

| # | Need (catalog wording) | Games | Existing declaration (file:line) | Verdict |
|---|---|---|---|---|
| 1 | state "vertex planes n·x ≤ d; polytope clipping" | all 7 | `HalfSpace` VisualCoreMath/ExactPolytope.swift:29; `ExactPolytope` :149; `ExactPolytope.clipped(by:)` :232 | reuse |
| 2 | risk "zero-area faces, unmanifold mesh" | all 7 | canonical faces of `ExactPolytope` (≥ 3 vertices), VisualCoreMath/ExactPolytope.swift:141-148 | reuse |
| 3 | "epsilon-scaled robust predicates" | all 7 | superseded by exact `Int128` signs (R03-F03 clarification 4), VisualCoreMath/ExactPolytope.swift:11-25 | reuse |
| 4 | win "target mass/volume" | all 7 | `PolytopeMeshes.mesh(_:)` VisualCoreScenes/PolytopeMeshes.swift:47 → `ConvexSolid` init(mesh:) VisualCoreScenes/ConvexSolid.swift:104 → volume :55 | adapter (§4) |
| 5 | action "rotate pieces": exact lattice rotation and translation of a solid | all 7 | `LatticeSymmetry` VisualCoreMath/LatticeSymmetry.swift:15 maps cells of a box, not half-spaces; nothing moves an `ExactPolytope` | **new K2** |
| 6 | win "adjacency topology match"; failure "invalid component collisions" | all 7 | none: no exact contact or intersection-dimension test of two polytopes (`ConvexSolid` contains(_:) VisualCoreScenes/ConvexSolid.swift:195 is a `Double` point test) | **new K1** |
| 7 | solver "exact discrete state BFS" | all 7 | `RouteSearch.breadthFirst` VisualCoreSimulation/RouteSearch.swift:39; `PuzzleShortestPath.search` VisualCoreSimulation/PuzzleShortestPath.swift:63 | reuse |
| 8 | "convex clipping check on candidate action" | all 7 | `ExactPolytope.clipped(by:)` VisualCoreMath/ExactPolytope.swift:232; `ExactPolytope.isEmpty` :212 | reuse |
| 9 | replay hash of a solid | all 7 | `ExactPolytope.hash()` VisualCoreMath/ExactPolytope.swift:267 (`canonicalBytes()` :276); `StableHash.sha256Hex(_:)` VisualCoreMath/StableHash.swift:53 | reuse |
| 10 | geometry "generated bevel prisms" | all 7 | `PolytopeMeshes.mesh(_:)` VisualCoreScenes/PolytopeMeshes.swift:47; `PolytopeMeshes.chamfered(_:depth:)` :95 | render |
| 11 | hero art "instanced lattices" | all 7 | `LatticeLayout` VisualCoreScenes/LatticeLayout.swift:11; `InstanceOrder` VisualCoreScenes/InstanceOrder.swift:8 | render |
| 12 | Crystal Phase Shift "three-dimensional channel" through a lattice | G02 | `GridPoint` VisualCoreMath/GridPoint.swift:14; `LatticeAxis` VisualCoreMath/LatticeAxis.swift:12; `RouteSearch` VisualCoreSimulation/RouteSearch.swift:27 | reuse |
| 13 | Diamond Pulse "traveling flash survives every split"; Prism Terrace "redirect beams" | G03, G25 | exact first exit `HalfSpace.firstExits(from:along:planes:)` VisualCoreMath/HalfSpace+Ray.swift:50; mirror and refraction of the beam: K4 | reuse + K4 |
| 14 | Lattice Bloom "rotate repeated unit cells" | G19 | `LatticeSymmetry.symmetries(of:)` VisualCoreMath/LatticeSymmetry.swift:49 for cells; solids via K2 | reuse + K2 |
| 15 | Octahedral Orchard octahedra and "branching clusters" | G04 | a box clipped by 8 planes (`ExactPolytope`); cluster graph `RouteGraph` VisualCoreSimulation/RouteGraph.swift:15; contact via K1 | reuse + K1 |
| 16 | Glass Knot Studio "thread ropes through interlocking loops" | G20 | `SegmentDistance` VisualCoreMath/SegmentDistance.swift:63; `PolylineCourse` VisualCoreMath/PolylineCourse.swift:88; the threading (linking) rule is the game's | game |

### Temporal puzzles (G06, G07, G08, G15, G21)

| # | Need | Games | Existing declaration (file:line) | Verdict |
|---|---|---|---|---|
| 17 | "state[k+1] = F(state[k], actions[k])" | all 5 | `FixedStepSimulation` VisualCoreSimulation/FixedStepRunner.swift:5; `FixedStepRunner` :46; `FixedStepClock` VisualCoreSimulation/FixedStepClock.swift:5 | reuse |
| 18 | "snapshot every 120 ticks and hash canonical state" | all 5 | `SnapshotRing` init(capacity:interval:) VisualCoreSimulation/SnapshotRing.swift:34 (interval 120); `ReplayHash` VisualCoreSimulation/ReplayHash.swift:10 | reuse |
| 19 | rewind | all 5 | `ReversibleTimeline` VisualCoreSimulation/ReversibleTimeline.swift:11; hash(at:) :66 | reuse |
| 20 | solver "bounded time-expanded search with cycle memoization" | all 5 | `TimeExpandedGraph.earliestArrival` VisualCoreSimulation/TimeExpandedGraph.swift:29; `PuzzleShortestPath.search` VisualCoreSimulation/PuzzleShortestPath.swift:63 | reuse |
| 21 | win "events at the same integer tick without invalid contacts" | all 5 | `Collision2D.sweep` VisualCoreSimulation/Collision2D.swift:83; `SegmentDistance.verdict` VisualCoreMath/SegmentDistance.swift:135 | reuse |
| 22 | Memory Marble rolling trajectory | G06 | `Collision2D` VisualCoreSimulation/Collision2D.swift:44 plus the game's rolling rule | game |
| 23 | Echoes of Stone "carve a stone … reroute light" | G07 | `ExactPolytope.clipped(by:)` VisualCoreMath/ExactPolytope.swift:232; `HalfSpace.firstExits(from:along:planes:)` VisualCoreMath/HalfSpace+Ray.swift:50 | reuse |
| 24 | Hourglass Gravity: reversible local gravity for pearls | G08 | integer kinematics of the game | game |
| 25 | Clockwave Harbor "orbital vessels … single time window" | G15 | `ConicOrbit` VisualCoreMath/ConicOrbit.swift:40; `KeplerSolver` VisualCoreMath/KeplerSolver.swift:13; `PhaseStepper` VisualCoreMath/PhaseStepper.swift:29; `LoopPeriod.minimal` VisualCoreMath/LoopPeriod.swift:13 | reuse |
| 26 | Time Ribbon Relay moving light ribbon | G21 | `PolylineCourse` VisualCoreMath/PolylineCourse.swift:88; ribbon frames `CurveFrames.parallelTransport` VisualCoreScenes/CurveFrames.swift:39 | reuse + render |
| 27 | geometry "motion trails, ghost snapshots" | all 5 | `TrailDecay` VisualCoreSimulation/TrailDecay.swift:7; the renderer | render |

### Shadow construction (G10, G11, G12, G14, G17)

| # | Need | Games | Existing declaration (file:line) | Verdict |
|---|---|---|---|---|
| 28 | "Π_light(occluder solids)" projection | all 5 | `ShadowProjector.project` VisualCoreScenes/ShadowProjection.swift:145; `ShadowProjector.outline(of:light:onto:)` :248; `ShadowLight` :12; `ProjectionPlane` :42 | reuse |
| 29 | "shadow mask = ∪ …" raster union | all 5 | `CoverageMask` VisualCoreScenes/CoverageMask.swift:13; `CoverageMask.fill(_:)` :66 and :95 | reuse |
| 30 | "compare raster IoU" | all 5 | `MaskComparison` VisualCoreScenes/CoverageMask.swift:145; `MaskComparison.iou` :151 | reuse |
| 31 | "… and Hausdorff boundary" | all 5 | none: no boundary distance between masks (`ProjectedCoverage.dilated` VisualCoreScenes/ProjectedCoverage.swift:118 is a square dilation of another mask type) | **new K3** |
| 32 | solver "finite pose search" | all 5 | `RouteSearch` VisualCoreSimulation/RouteSearch.swift:27; `PuzzleShortestPath` VisualCoreSimulation/PuzzleShortestPath.swift:41 | reuse |
| 33 | "deterministic silhouette raster validator" | all 5 | `CoverageMask.digest` VisualCoreScenes/CoverageMask.swift:109; `CoverageMaskDocument` :171 | reuse |
| 34 | drawing "analytic soft shadow stencil" | all 5 | `ShadowProjector.matrix` VisualCoreScenes/ShadowProjection.swift:265 (stencil availability is R04-F02's finding) | render |
| 35 | Umbra Rings "overlapping dark discs" | G11 | `DiskOverlap` VisualCoreMath/DiskOverlap.swift:12; `EclipseGeometry.classify` VisualCoreMath/EclipseGeometry.swift:81 | reuse |
| 36 | Eclipse Lantern "shadow sequence repeats" | G14 | `LoopPeriod.minimal` VisualCoreMath/LoopPeriod.swift:13; `ConicOrbit` VisualCoreMath/ConicOrbit.swift:40 | reuse |
| 37 | Longlight Labyrinth "time-of-day" sun direction without libm | G17 | `HarmonicKernel.sinCos(phase:)` VisualCoreMath/HarmonicKernel.swift:95 → `ShadowLight.directional(towards:)` VisualCoreScenes/ShadowProjection.swift:27 | adapter (§4) |
| 38 | Nightfall Sculptor "transform a mesh" between silhouettes | G12 | `ConvexSolid.cut(by:)` VisualCoreScenes/ConvexSolid.swift:222 or `ExactPolytope` | reuse |

### Chromatic logic (G09, G13, G18)

| # | Need | Games | Existing declaration (file:line) | Verdict |
|---|---|---|---|---|
| 39 | "hue index h in Z₁₂; h_next = (h + δ) mod 12; glyph" | all 3 | `HueStep` VisualCoreMath/HueRing.swift:68; `HueGlyph` :12; `ChordKind` :160 | reuse |
| 40 | "constraint propagation + backtracking with uniqueness proof" | all 3 | `PuzzleValidator` VisualCoreSimulation/PuzzleValidator.swift:6; `PuzzleUniqueness` VisualCoreSimulation/PuzzleRules.swift:22; `CertificateChecker` VisualCoreSimulation/CertificateChecker.swift:66 | reuse |
| 41 | Color Vortex "rotating color streams" | G09 | `RingTurns` VisualCoreMath/RingTurns.swift:16; `DialTurn` VisualCoreMath/DialTurn.swift:11 | reuse |
| 42 | Lumen Sudoku "layered cubes" | G13 | `GridPoint` VisualCoreMath/GridPoint.swift:14; `LatticeSymmetry` VisualCoreMath/LatticeSymmetry.swift:15 (symmetry reduction) | reuse |
| 43 | Iridescent Channels "branching tubes" | G18 | `RouteGraph` VisualCoreSimulation/RouteGraph.swift:15; `RouteSearch` VisualCoreSimulation/RouteSearch.swift:27 | reuse |

### Wave optics (G22, G24)

| # | Need | Games | Existing declaration (file:line) | Verdict |
|---|---|---|---|---|
| 44 | "Snell n₁ sin θ₁ = n₂ sin θ₂" and total internal reflection; "numeric ray solver owns truth" | both | none: no 3D refraction; only a shader film index, `SurfaceShading.thinFilm` VisualCoreShaderSource/SurfaceShading.swift:70 (portrayal) | **new K4** |
| 45 | "reflection … validation" in 3D | both | `Ray2.reflected(about:)` VisualCoreMath/Ray2.swift:95 is 2D and `Double` | **new K4** |
| 46 | "plane intersections" in the ray graph | both | `HalfSpace.firstExits(from:along:planes:)` VisualCoreMath/HalfSpace+Ray.swift:50 (exact); `Plane3` VisualCoreMath/Plane3.swift:6; `Ray3` VisualCoreMath/RayIntersection.swift:17 | reuse |
| 47 | "bounded ray graph traversal"; "phase-align rays" | both | `RouteGraph`, `RouteSearch`; `QuarterTurnOptics.propagate` VisualCoreMath/QuarterTurnOptics.swift:189; `HarmonicKernel` VisualCoreMath/HarmonicKernel.swift:55 | reuse |
| 48 | "chromatic dispersion approximations", caustics | both | aesthetic only (catalog: "Fresnel-inspired aesthetic only") | render |

### Wave mathematics (G05), Spatial puzzles (G16), Acoustic geometry (G23)

| # | Need | Games | Existing declaration (file:line) | Verdict |
|---|---|---|---|---|
| 49 | Echo Harmonics "u(t) = Σ Aᵢ sin(ωᵢt + φᵢ)", 3D path, quantised ratios and phases, "adaptive swept-segment collision" | G05 | `HarmonicKernel` VisualCoreMath/HarmonicKernel.swift:55; `HarmonicPath` :202; `SegmentDistance` VisualCoreMath/SegmentDistance.swift:63; `PolylineCourse` VisualCoreMath/PolylineCourse.swift:88; `IndexPermutations` VisualCoreMath/IndexPermutations.swift:10 (enumeration) | reuse |
| 50 | Prism Pathways "(position, orientation, configuration) on quantized 3D lattice", "BFS/A*" | G16 | `LatticeSymmetry` VisualCoreMath/LatticeSymmetry.swift:15; `LatticeAxis` VisualCoreMath/LatticeAxis.swift:12; `RouteSearch.bestFirst` VisualCoreSimulation/RouteSearch.swift:83; light through prisms `HalfSpace.firstExits(from:along:planes:)`, K4 where a prism bends light | reuse (+ K4) |
| 51 | Soundglass Observatory "arrival_time(x) = ‖x − source‖/c", "exact arrival-order and occlusion" | G23 | integer squared distances on `GridPoint` (a one-line comparison); `FixedStepClock` ticks; occlusion `HalfSpace.isStrictlyInside(_:planes:)` VisualCoreMath/HalfSpace+Ray.swift:35 | game (+ reuse) |

### Counts

- **Totals:** 51 needs: 35 reuse, 2 adapter, 5 new (needs 5, 6, 31, 44 and 45), 4 game-specific (16, 22, 24, 51) and
  5 render (10, 11, 27, 34, 48). A need marked "reuse + …" is counted once, under reuse.
- **New kernels:** 4, each shared by two or more games:
  - K1 `PolytopeContact`: the 7 Crystal solids games.
  - K2 placement (`ExactPolytope.placed(rotation:translation:)`): the 7 Crystal solids games, Lattice Bloom first.
  - K3 `MaskHausdorff`: the 5 Shadow construction games.
  - K4 `LatticeRefraction`: the 2 Wave optics games, and also Diamond Pulse, Prism Terrace and Prism Pathways.
- **Not proposed here (one game each):** rope threading (G20), rolling (G06), pearl gravity (G08) and arrival order
  (G23).

## 3. New kernels, bounds and evidence

| Kernel | Range | Exactness or bound | Golden hash (model prediction) | Host | iOS 27.2 | iOS 26.5 |
|---|---|---|---|---|---|---|
| K1 `PolytopeContact` (VisualCoreMath) | two `ExactPolytope` values; ≤ 140 planes on the intersection path | exact class and region, symmetric in argument order | 10 pairs: `1318680e4cbd7eadae18716832858536d957ee9c20676773c45bc2293159bf90` | pending | pending | pending |
| K2 `ExactPolytope.placed(rotation:translation:)` (VisualCoreMath) | rotation 0 … 23; placed box within ±2¹⁵, offsets within ±2³⁰ | exact, canonical, equal to the direct vertex map | 24 rotations: `d5bc8cb9ce88190e80e4a860006f6480e2ab2481b594ad5c320fe5d1e84f38a4` | pending | pending | pending |
| K3 `MaskHausdorff` (VisualCoreScenes) | two masks of equal region and size, 1 … 2,048 per side | exact squared distances in cell units; O(width · height) | 5 pairs: `0fc25e237c541774cc4c0cd666d37135f1283668bec993c84b9380d5c64df11f` | pending | pending | pending |
| K4 `LatticeRefraction` (VisualCoreMath) | components within ±2¹⁵, non-zero, d·n < 0; p, q in 1 … 1,024 | exact verdict, critical angle and reflection; direction within 1 / (2²¹ · q · √(D·N)) + √3 · 2⁻¹⁶ rad | 8 cases: `bc34a3407f872dd5d18b445fb4c4b2e8058ad48204a80e52805894cf4e43562a` | pending | pending | pending |

The model is an independent stdlib Python program,
`specs/r04-f03-mathematical-kernels-and-bounded-nu/model/r04f03_model.py`. It uses brute-force plane triples, not
incremental clipping; brute-force mask distances, not a distance transform; and a 50-digit decimal reference. It
reproduces R03-F03's committed 64-cut hash `4f221f44…89a29f9`, so its canonical bytes
are the as-built layout. Prediction digest over the four hashes:
`0f2b5cce50bda032e7582e29ec239a3dc89c85260a65c95f79e6b5419e8dc607`.

Model values the tests repeat:

- **K1:** the 10 classes are face, edge, vertex, overlap, disjoint, vertex, edge, overlap, face and vertex, each the
  same in both argument orders.
- **K2:** the piece has 8 vertices, 7 faces and the exact volume 19/3. Its 24 placements equal the direct vertex map,
  keep the volume and are pairwise distinct.
- **K3:** the squared maxima are 61, 0, 400, undefined and 0. The rect-spike pair has IoU 0.9814 but a boundary
  distance of 20 cells.
- **K4:** 8 fixtures and 7 refusals. The total-internal-reflection verdict equals the reference in 1,296 of 1,296 grid
  cases. The worst angle error is 0.59 of the bound on the grid and 0.27 on the fixtures.

Refusal cases (at least 13): K2 4, K3 2 and K4 7. K1 has none, because every pair of valid solids fits its plane
limit.

## 4. Adapters (no new code)

- **Volume (need 4, clarification Q1):** `PolytopeMeshes.mesh(_:)` gives a faceted mesh, then `ConvexSolid`
  init(mesh:) and its volume give a `Double`.
  - The model compared the exact fan-sum volume with the `Double` fan sum on 3 solids: the icy piece (19/3), the
    octahedron (32/3) and a skew-cut box (9278471034364/555764625).
  - The relative error was 0 on all three.
  - This is evidence for the adapter, not a proven bound. A game that compares volumes uses a three-valued match with
    its own tolerance (owned by the game's spec).
- **Sun direction (need 37):** `HarmonicKernel.sinCos(phase:)` gives an integer Q30 sine and cosine of the time of day
  without libm. Converted to `Double`, they give the vector for `ShadowLight.directional(towards:)`. The replayed truth
  is the integer phase; the `Double` light is portrayal and mask input.

## 5. Results (filled from the run-check logs at implement)

- Host: `host-math`, `host-scenes` (suite durations; K3 on two 2,048 × 2,048 masks; measured, not asserted).
- Simulators: `math-27`, `math-26`, `scenes-27`, `scenes-26` (the same committed hashes as on the host).
- API: `public-api` (added declarations, 0 undocumented), `audit-names` (every cited name in the baseline).
