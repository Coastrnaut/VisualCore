# Contract K1: PolytopeContact (VisualCoreMath)

File: `Packages/VisualCore/Sources/VisualCoreMath/ExactPolytope+Contact.swift` (agent A). Stub with documentation:
[ExactPolytope+Contact.swift](ExactPolytope+Contact.swift). Requirements: FR-R04F03-001, -002, -009, -011;
SC-R04F03-001. Research N1, N2, N8, N10.

```swift
public enum ContactClass: Int, Sendable, Equatable, CaseIterable {
    case disjoint = 0, vertex = 1, edge = 2, face = 3, overlap = 4
}
public struct PolytopeContact: Sendable, Equatable {
    public let contactClass: ContactClass
    public let region: ExactPolytope
    public init(_ first: ExactPolytope, _ second: ExactPolytope)          // never throws, never traps
    public func canonicalBytes() throws(PolytopeError) -> [UInt8]         // class code, then region bytes
}
// internal
extension ExactPolytope {
    static let contactPlaneLimit: Int                                     // 140 (documentation and tests)
    func intersection(with other: ExactPolytope) -> ExactPolytope         // self cut by every plane of other
}
extension PolytopeContact { static func classify(_ region: ExactPolytope) -> ContactClass }
```

## Behaviour

- **Region:** `first` cut by every plane of `second` (its 6 box planes, then its cuts) with `cut(by:)`, in canonical
  form. Disjoint gives the empty polytope.
- **Class:** 0 vertices disjoint, 1 vertex, 2 edge. With 3 or more vertices: face when two faces have opposite
  reduced planes, otherwise overlap.
- **Symmetry:** `PolytopeContact(p, q) == PolytopeContact(q, p)` for every pair.
- **Cut count:** the region's cut count is `first.cutCount + second.planes.count`.
- **No refusal:** inputs are valid by construction and overflow cannot occur (overflow proof in
  `ExactPolytope.swift`).

## Fixtures (model, all symmetric)

| # | Pair | Class | Region vertices / faces |
|---|---|---|---|
| 1 | cube [0, 2]³ and box [2, 4] × [0, 2]² | face | 4 / 2 |
| 2 | cube and [2, 4]² × [0, 2] | edge | 2 / 0 |
| 3 | cube and [2, 4]³ | vertex | 1 / 0 |
| 4 | cube and [1, 3] × [0, 2]² | overlap | 8 / 6 |
| 5 | cube and [3, 5] × [0, 2]² | disjoint | 0 / 0 |
| 6 | octahedron at (0, 0, 0) and at (4, 0, 0) | vertex | 1 / 0 |
| 7 | octahedron at (0, 0, 0) and at (2, 2, 0) | edge | 2 / 0 |
| 8 | octahedron at (0, 0, 0) and at (1, 0, 0) | overlap | 6 / 8 |
| 9 | cube cut by x + y ≤ 2 and cube cut by −x − y ≤ −2 | face | 4 / 2 |
| 10 | octahedron at (0, 0, 0) and box [2, 4] × [−1, 1]² | vertex | 1 / 0 |

The octahedron at t is the box t ± 2 cut by the 8 planes sx·x + sy·y + sz·z ≤ 2 + s·t for s ∈ {±1}³. The canonical
form does not depend on the cut order.

Golden hash over the 10 pairs: `1318680e4cbd7eadae18716832858536d957ee9c20676773c45bc2293159bf90`.

## Tests (`Packages/VisualCore/Tests/VisualCoreMathTests/PolytopeContactTests.swift`, agent A)

- The 10 fixtures: class, vertex and face counts, and equality of both orders.
- The golden hash.
- A plane-triple brute-force oracle inside the test, equal to the region of every fixture.
- Edge cases:
  - an empty solid gives disjoint;
  - identical solids give overlap with region == solid;
  - a flat input (a box cut to a square by two opposite cuts) is classified by the same rule.
- Two 64-cut solids (planes from R03's documented formula) give a class and region equal to the oracle.
- After the 64th cut the region refuses `clipped(by:)` with `tooManyCuts` (research N2).
