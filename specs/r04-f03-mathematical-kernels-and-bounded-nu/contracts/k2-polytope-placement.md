# Contract K2: exact lattice placement (VisualCoreMath)

File: `Packages/VisualCore/Sources/VisualCoreMath/ExactPolytope+Placement.swift` (agent B). Stub:
[ExactPolytope+Placement.swift](ExactPolytope+Placement.swift). Requirements: FR-R04F03-003, -004, -009, -011;
SC-R04F03-002, -005. Research N3, N4, N8, N10.

```swift
public enum PlacementError: Error, Sendable, Equatable {
    case rotationIndex(Int), improper, box, offset
}
extension LatticeSymmetry {
    public static let properRotations: [LatticeSymmetry]                  // 24, [0] == identity
    public var isProper: Bool                                             // determinant +1
}
extension ExactPolytope {
    public static let rotationCount: Int                                  // 24
    public func placed(rotation index: Int, translation: GridPoint) throws(PlacementError) -> ExactPolytope
    public func placed(by symmetry: LatticeSymmetry, translation: GridPoint) throws(PlacementError) -> ExactPolytope
}
```

## Behaviour

- **Map:** the vector map is v′[j] = s_j · v[π(j)]. Planes map to (R·n, d + (R·n)·t) and vertices to
  (R·(x, y, z) + w·t, w). The result is rebuilt with `ExactPolytope.rebuilt` and keeps the cut count.
- **Refusal order:**
  1. index outside 0 … 23 (`rotationIndex(index)`);
  2. an improper symmetry (`improper`);
  3. the placed box beyond ±2¹⁵ (`box`);
  4. a placed offset beyond ±2³⁰ (`offset`).

  Nothing is returned on a refusal.
- **Edge cases:** an empty solid stays empty. Rotation 0 with translation (0, 0, 0) returns a solid equal to the
  input.

## Fixtures (model)

- **Piece:** the box [0, 4] × [0, 2] × [0, 1] cut by x + y + z ≤ 5, then by x − z ≤ 3. It has 8 vertices, 7 faces and
  the exact volume 19/3.
- **Placements:** translation (1, −2, 3) with all 24 rotations. Every placement equals the direct vertex map and the
  public re-clip construction, keeps the volume 19/3, and the 24 results are pairwise distinct.
- **Golden hash** over k = 0 … 23 (k, then the solid's bytes):
  `d5bc8cb9ce88190e80e4a860006f6480e2ab2481b594ad5c320fe5d1e84f38a4`.
- **Refusals (4):**
  1. index 24;
  2. a mirror: the element of `symmetries(of:)` with permutation 012 and mask 1;
  3. the box: the piece moved by (32766, 0, 0);
  4. the offset: the box [0, 1]³ cut by (32768, 32768, 0, 65536) and moved by (32767, 32767, 0). The offset is 2³¹.

## Tests (`Packages/VisualCore/Tests/VisualCoreMathTests/PolytopePlacementTests.swift`, agent B)

- `properRotations`: 24 elements, identity first, closed under composition, all proper; the 24 improper elements of
  the cube refused.
- The 24 placements of the piece with the three oracles (direct vertex map, re-clip, exact volume by a fan sum in
  the test), and the golden hash.
- The 4 refusals with no partial result.
- The edge cases above.
