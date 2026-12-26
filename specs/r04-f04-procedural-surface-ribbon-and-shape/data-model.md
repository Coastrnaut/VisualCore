# Data model: R04-F04

All values are `Sendable` value types. A `Mesh` is owned by the part that holds it; nothing is shared or cached. Games
serialize rule state (ticks, exact solids, outlines) and rebuild meshes from it; no mesh and no `PolytopeEdge` list is
stored by this feature, and no type here is `Codable`.

## Inputs (existing types)

- **`Mesh`** (R02-F05): positions, unit normals, texture coordinates in 0 … 1, `UInt32` triangle list.
- **`MeshBudget`**: default 262,144 vertices and 1,572,864 indices. **`MeshError`**: `.budget`, `.invalidInput(String)`.
- **`ExactPolytope`** (R03-F03): `vertices` sorted by exact comparison of x, y, z; `faces`; at most 64 cuts, up to 140
  planes for a K1 contact region.
- **`CurveSamples`**, **`CurveFrames`**, **`RibbonWidth`** (R02-F08).
- **`Vec3`**, **`Vec2`**: `Double` components.

## New type

| Type | Module | Fields | Invariants |
|---|---|---|---|
| `PolytopeEdge` (proposed) | VisualCoreScenes | `first: Int`, `second: Int` | `first` ≤ `second` by the initialiser; membership in a polytope is checked by the function that uses it |

## Function results

| Lift | Vertices | Indices | Texture | Invariant |
|---|---|---|---|---|
| L1 `framed`, `aligned` | as the input | as the input | as the input | winding kept; normals unit within about 1e-9; closed stays closed |
| L2 `edgeTubes(_:edges:…)` | E · 2 · (sides + 1) | E · 6 · sides | as `Mesh.tube` | tube k is edge k of the list |
| L3 `tickRibbon` | 2 · runs | 6 · (runs − 1) | u 0 / 1; v = last tick ÷ (T − 1) | v strictly grows; last v is 1 |
| L4 `loft` | 4 · q | 6 · q | u lower length fraction; v 0 / 1 | flat normals; no triangle of exactly zero area (`validate` is stricter) |

## Internal working state (bounded)

| Lift | Working state | Bound |
|---|---|---|
| L1 | one copy of the mesh | O(vertices) |
| L2 | the edge set and one tube per edge before the merge | O(Σ k + E · sides), checked against the budget first |
| L3 | one `ClosedRange<Int>` per run, one `CurveSamples` record | O(T) |
| L4 | q + 1 lengths | O(n) |

## Hashed layouts (SHA-256, little-endian)

| Value | Bytes |
|---|---|
| mesh | `Mesh.digest` (unchanged): four counts `UInt64`, positions, normals, texture coordinates as binary64 with −0 as +0, indices `UInt32` |
| L2 points | count `UInt64`; x, y, z of each point as binary64, −0 as +0 |
| L2 edges | count `Int64`; first, second of each edge as `Int64` |
| L3 texture stream | count `UInt64`; u, v as binary64 |

The last three are test helpers inside the suites, not public functions.

## State transitions

None. A refusal returns no value. A trail that has not moved yet has no ribbon; the game draws a bead (`Mesh.beads`,
lifted by R03-G21-04).
