# Data model: R03-F04

- **Faceted mesh** (`Mesh`): for each polytope face, its k vertices duplicated with the face normal and planar uvs;
  k − 2 triangles; total triangles Σ(kᶠ − 2).
- **Chamfer request**: `ExactPolytope`, `depth` Int 1…32,768; existing cuts + edges ≤ 64.
- **Edge-tube request**: `ExactPolytope`, `radius` Double finite > 0, `sides` Int 3…32, `MeshBudget`.
- **Harmonic curve request**: `[HarmonicSample]` (≥ 2), `scale` Double finite > 0, `closed` Bool.
- **PolytopeMeshError**: `depth(Int)`, `faceRemoved`, `emptied`, `cutLimit`.
