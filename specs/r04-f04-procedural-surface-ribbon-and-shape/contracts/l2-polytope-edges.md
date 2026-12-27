# Contract L2: polytope points and chosen edges (VisualCoreScenes)

File: `Packages/VisualCore/Sources/VisualCoreScenes/PolytopeMeshes+Edges.swift` (built; agent B).
Requirements: FR-R04F04-003, -004, -005, -010, -011; SC-R04F04-002, -005. Research G4.

```swift
public struct PolytopeEdge: Sendable, Equatable, Hashable {
    public let first: Int                      // the lower vertex index
    public let second: Int                     // the higher vertex index
    public init(_ a: Int, _ b: Int)            // orders the two; checks nothing else
}
extension PolytopeMeshes {
    public static func points(_ polytope: ExactPolytope) -> [Vec3]
    public static func edges(_ polytope: ExactPolytope) -> [PolytopeEdge]
    public static func edgeTubes(_ polytope: ExactPolytope, edges: [PolytopeEdge], radius: Double, sides: Int,
                                 budget: MeshBudget = .default) throws(MeshError) -> Mesh
}
```

## Behaviour

- **`points`** is `polytope.vertices.map(converted)`, with the existing internal `PolytopeMeshes.converted(_:)`, so the
  conversion is the one `mesh(_:)` uses. A segment region gives 2 points, a point region 1, an empty polytope none.
- **`edges`** maps the existing internal `PolytopeMeshes.uniqueEdges(_:)`: sorted by (first, second), each once, empty
  without faces.
- **`edgeTubes(_:edges:…)`** builds one `Mesh.tube(samples:radius:sides:caps:budget:)` without caps per given edge, from
  its lower to its higher vertex, in the given order, then `Mesh.merged`. No edges gives the empty mesh.
- **Forward (lead, PolytopeMeshes.swift:142).** The body of the existing `edgeTubes(_:radius:sides:budget:)` is
  `try edgeTubes(polytope, edges: edges(polytope), radius: radius, sides: sides, budget: budget)`. Its refusal order
  (radius, sides, no edges, budget) and its digest stay.

## Refusals (in this order, no mesh)

1. `radius` not finite and positive: `.invalidInput`;
2. `sides` outside 3 … 32: `.invalidInput`;
3. an edge that is not one of `edges(_:)`, which includes every index out of range and a = b: `.invalidInput` "is not an
   edge of the polytope";
4. an edge given twice: `.invalidInput` "is repeated";
5. E · 2 · (sides + 1) vertices or E · 6 · sides indices above the budget: `.budget`, before any tube is built;
6. an edge whose two converted end points coincide within the `CurveSamples` tolerance (1e-9 × (1 + extent) per
   component): `CurveSamples`' `.invalidInput`. The existing `edgeTubes` refuses it the same way.

Checks 3 and 4 run edge by edge in the given order, before any vertex is indexed. Check 6 is met while the tubes are
built; the call still throws and returns no mesh.

## Fixtures

| Polytope | Points / edges | Points hash | Edges hash |
|---|---|---|---|
| wedge: box [0, 4]³ cut by 2x + y + z ≤ 7 | 8 / 12 | `a610f7006bd9e0ea6e0ba09864995e240695cd6c632856bd79f3b7bffd072c0a` | `5f018764c677c148007206bd575e92bc2f73f6d4a51a1ec396bd715b3938ab3b` |
| octahedron: box [−2, 2]³ cut by ±x ± y ± z ≤ 2 | 6 / 12 | `23d666d7175c18621e3aed6d0502721803645fd83985038f1ad0a6f41dc6a484` | `e7eab410fd6ea12828ca0f1996ad4230cbf2248ad2c7c3d2a652232c34848f74` |
| unit cube [0, 1]³ | 8 / 12 | `6b43e5e3e3d0639b1867c34a4805e2ac7d8ef1463c1db4bb9eec9eb331c795aa` | `2ae3a5ffea1f091d7263d1d17649f5c96ebe5cb3565e8c8e8a7986a5a98751b6` |

- All edges of the unit cube with radius 0.05 and 6 sides give the committed digest
  `c29ca9b9745098e35638635a152a3e856c99de977215a94ab2bd9f45c6854d00`.
- The wedge's cut facet has the edges 2-4, 2-5, 4-6, 5-7 and 6-7 (the still's subset).
- Sliver: the box [0, 1]³ cut by 30001x ≤ 30000 and −30000x ≤ −29999. Its edges along x are about 1.1e-9 long, below
  the tolerance of about 2e-9, so tubes over all its edges are refused.
- Two octahedra, the second at (2, 2, 0), meet in an edge region with the points (0, 2, 0) and (2, 0, 0).

## Tests

`Packages/VisualCore/Tests/VisualCoreScenesTests/PolytopeEdgesTests.swift` (agent B, 16 tests):
- the six hashes (byte layouts in data-model.md) and the counts;
- points equal the positions `mesh(_:)` uses, bit for bit; every edge lies on two common faces;
- the all-edges subset digest, and equality with the existing function;
- a one-edge subset; a subset in reversed order gives the tubes in that order;
- at least 3 refusals: not an edge, out of range (99) and repeated; also a = b, bad radius, bad sides, the budget one
  vertex short, and the sliver edge (refused by the existing function too);
- the empty subset; the empty, point, segment and flat polytopes (points only; a flat square has 4 edges);
- the contact region of the two octahedra: class edge, two points, no edges.
