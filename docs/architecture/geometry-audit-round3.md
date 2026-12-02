# Geometry audit for Round 3 (R03-F04)

**Date**: 2026-12-01 · **Gate**: R03-F04 · **Prior completions**: R02-F05
([feature 205](../../specs/205-procedural-mesh-compiler-and-mesh-validation/spec.md)), R02-F08
([feature 208](../../specs/208-curve-ribbon-and-tube-batch-renderer/spec.md)), R03-F03 ·
**Specification**: [R03-F04](../../specs/r03-f04-procedural-surface-ribbon-and-shape/spec.md)

**Verdict:** four functions were missing and are now in VisualCoreScenes (no new module); every other Round 3 geometry
need reuses the Round 2 compilers. All new outputs validate and their committed digests pass on the macOS host, the iOS
27.2 simulator and the iOS 26.5 simulator.

## Families and the compilers they use

| Family (catalog `design.geometry`) | Games | Uses |
|---|---|---|
| Wave mathematics — parallel-transport ribbons, membranes | 12 | **new** `HarmonicCurves.samples` (harmonic path → `CurveSamples`); existing `CurveFrames.parallelTransport`, `Mesh.ribbon`, `Mesh.tube`, `MeshShapes.surface`, `HeightField.mesh` |
| Chromatic logic — translucent solids, emissive edge tubes | 7 | **new** `PolytopeMeshes.edgeTubes`, **new** `PolytopeMeshes.mesh`; existing meshes drawn with blend state |
| Temporal puzzles — motion trails, ghost snapshots | 3 | existing `Mesh.ribbon` over a position history; ghosts are existing meshes drawn at earlier states |
| Crystal solids — bevelled prisms, faceted solids | 3 | **new** `PolytopeMeshes.mesh`, **new** `PolytopeMeshes.chamfered` (exact, on R03-F03's `ExactPolytope`) |

## New functions and evidence

| Function | Result checked | Committed digest |
|---|---|---|
| `PolytopeMeshes.mesh` | cube 12 triangles / 24 vertices, tetrahedron 4 / 12, 64-cut solid 54 / 90; 0 validation problems; welded edges each used twice in opposite directions; unit face normals; uvs in 0…1 | cube `eba24f12…`, 64-cut `0ac3ceff…` |
| `PolytopeMeshes.chamfered` | box [0, 4]³ depth 1: 18 faces, 32 vertices, equal to an in-test exact brute force | `7d9b7edf…` |
| `PolytopeMeshes.edgeTubes` | cube, 6 sides: 12 distinct edges, 168 vertices, 144 triangles | `c29ca9b9…` |
| `HarmonicCurves.samples` | 256 positions exactly `v / 2³⁰ × 2.0`; ribbon validates | ribbon `210582b6…` |

Refusal cases: chamfer 8 (depth range, face removed, emptied, cut limit), edge tubes 7 (radius, sides, budget), harmonic
curves 5 (scale, too few samples). Run-checks of gate R03-F04: `host-scenes` and `host-scenes-r4` (418 and 406 scenes
tests on the host), `scenes-27` and `scenes-26` (418 tests each), `public-api` (7 added declarations, 0 undocumented),
`documented-api`. Host durations (`host-scenes`): both new suites finished 1.77 s after the parallel run started,
within the spec's limit (< 1 s per function's own tests cannot be separated in a parallel run; the whole scenes run of
418 tests took 6.2 s). The tests assert no wall-clock time.
