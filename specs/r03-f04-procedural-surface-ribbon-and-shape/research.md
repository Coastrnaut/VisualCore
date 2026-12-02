# Research: R03-F04 — Procedural surface, ribbon and shape compiler improvements (Round 3)

## 0. Read-only audit (2026-12-01; signatures verified)

- VisualCoreScenes (depends on VisualCoreMath): `Mesh` (`positions`, `normals`, `uvs`, `indices: [UInt32]`,
  `triangleCount`), `MeshBuilder`, `MeshBudget` (default 262,144 vertices, 1,572,864 indices), `MeshError`
  (`budget(vertices:indices:budget:)`, `invalidInput(String)`), `Mesh.validate(requireClosed:budget:) -> MeshReport`
  (requires one uv per vertex), `Mesh.digest` (SHA-256, little-endian stream), `CurveSamples(positions:closed:) throws
  (MeshError)` (merges equal consecutive positions, ≥ 2 distinct), `CurveFrames.parallelTransport`,
  `CurveMeshes.ribbon`, `CurveMeshes.tube(samples:radius:sides:caps:repeatLength:budget:)`,
  `CurveMeshes.merged(_:budget:)`, `MeshShapes` (surface, revolution, extrusion, tube, bevelled box),
  `HeightField.mesh`, `ConvexSolid`. Tests: swift-testing in `Packages/VisualCore/Tests/VisualCoreScenesTests`.
- VisualCoreMath (R03-F03): `ExactPolytope` (`vertices: [RationalPoint]`, `faces: [Face]` with `plane: HalfSpace` and
  ordered `vertices: [Int]` counter-clockwise from outside, `clipped(by:)`, `isEmpty`, cut limit 64), `HalfSpace`
  (`a`, `b`, `c`, `d`), `HarmonicSample` (`tick`, `x`, `y`, `z` in Q30).

## Decisions

- **D1 — Home**: VisualCoreScenes, two new files; no new module (spec override).
- **D2 — `PolytopeMeshes.mesh(_:)`**: per face, duplicate its vertices with the face normal (normalised `(a, b, c)`),
  planar uvs on the axis plane least parallel to the normal, a fan from the face's first vertex in its stored order.
- **D3 — `PolytopeMeshes.chamfered(_:depth:)`**: collect edges as pairs of adjacent face indices (faces sharing two
  vertices), in ascending (face, face) order; cut each with `HalfSpace(a: a₁+a₂, b: b₁+b₂, c: c₁+c₂, d: d₁+d₂−depth)`;
  refuse when a face count drops (a face removed) or the solid empties; `PolytopeError` from cut limits propagates in
  a feature error.
- **D4 — `PolytopeMeshes.edgeTubes(_:radius:sides:budget:)`**: unique edges (vertex index pairs with i < j, sorted), one
  open tube per edge over its two endpoints, `CurveMeshes.merged`.
- **D5 — `HarmonicCurves.samples(_:scale:closed:)`**: Q30 → world `Double(v) / 2³⁰ × scale`, then `CurveSamples`.
- **D6 — Errors**: a new `PolytopeMeshError` (`depth(Int)`, `faceRemoved`, `emptied`, `cutLimit`) for the chamfer and
  `MeshError.invalidInput` for radius, sides, scale (matching the existing compilers).

## Pre-mortem (all Round 3 families' visual complexity)

If Round 3's geometry fails: crystal facets render smooth because normals were shared (D2 duplicates per face); bevels
show slivers or z-fighting (D3 is exact); edge glow doubles at shared edges (D4 deduplicates); helices kink because
frames flip (reused parallel transport); membranes exceed the vertex budget on dense grids (existing `MeshBudget`
refusal). Not covered here: GPU cost of translucency and bloom (R03-F05) and draw batching (R03-F06).

## Implementation notes

- **N1 — Ribbon API name (2026-12-01).** The ribbon compiler is the extension `Mesh.ribbon(_:width:repeatLength:
  initialNormal:budget:)` (and the tube `Mesh.tube`/`MeshShapes.tube`); "CurveMeshes" in the spec and tasks names the
  file `CurveMeshes.swift`, not a type. The harmonic ribbon test uses `repeatLength` equal to the curve's length so the
  texture coordinate stays within 0…1, which `validate()` requires.
- **N2 — Texture coordinates and chamfer edge cases (2026-12-01).** Planar coordinates in world units fail
  `validate()` (`uvOutOfRange`) on any face larger than 1, so they are normalised by the polytope's largest extent
  (clarification 1 updated). The cut limit is internal to VisualCoreMath, so `chamfered` maps `tooManyCuts` (and a
  chamfer plane outside `HalfSpace`'s range) to `.cutLimit`; a zero summed normal maps to `.emptied`. On box [0, 4]³,
  depth 2 and 4 give `.faceRemoved` (depth 4 leaves the point (2, 2, 2)) and depth 5 gives `.emptied`.
