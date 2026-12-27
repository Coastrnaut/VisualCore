# Contract: the bead stack (VisualCoreScenes, adopted)

Installed by R03-G21-04 in `f622e65c3`: `Packages/VisualCore/Sources/VisualCoreScenes/MeshPlacement+Beads.swift`, tests
`Packages/VisualCore/Tests/VisualCoreScenesTests/MeshBeadsTests.swift`, two API lines. This gate calls it and edits
neither file (clarify Q4, research D0). The text below was read from the installed file at analyze (2026-12-26); the
signatures equal the earlier draft of this contract. The dial pointer's function is
`SpokeLayout.point(around:radius:spoke:of:y:)`, R03-G21-04's
[spoke-layout.md](../../r03-g21-04-procedural-geometry-scene-compiler/contracts/spoke-layout.md).

## Public API

```swift
/// The shape of one bead of `Mesh.beads(at:shapes:)`: told apart by shape, never by colour.
public enum BeadShape: Sendable, Equatable {
    case sphere(radius: Double, segments: Int)        // Mesh.sphere(centre:radius:segments:)
    case cube(edge: Double, bevel: Double, segments: Int)  // bevelledBox(size: (e, e, e), radius:, segments:) moved
    case badge(outline: [Vec2], depth: Double)         // Mesh.flatPrism(outline:depth:centre:)
}

extension Mesh {
    public static func beads(at centres: [Vec3], shapes: [BeadShape]) throws(MeshError) -> Mesh
}
```

## Behaviour

- Refuses with `.invalidInput`, before building anything, in this order: "beads need at least 1 centre", "beads need one
  shape per centre", "bead centres must be finite".
- Bead i: sphere → `Mesh.sphere(centre: centres[i], radius:, segments:)`; cube → `Mesh.bevelledBox(size: Vec3(e, e,
  e), radius: bevel, segments:).translated(by: centres[i])`; badge → `Mesh.flatPrism(outline:, depth:, centre:
  centres[i])`. Builder errors pass through unchanged. The box builder clamps the bevel to 0 … edge ÷ 2 and its segments
  to 1 … 16; the sphere takes at least 2 segments.
- Result `Mesh.merged(beads)` in index order. Bit-equal to building the same shapes one by one and merging them; in
  particular to `Mesh.dialMark` per bead (sphere when adjustable, cube when fixed), then `Mesh.merged`.
- Counts per bead (vertices / triangles): sphere with e segments 4e² + 1 / 8e² − 4e (37 / 60 for 3, 17 / 24 for 2);
  cube with bevel 0 24 / 12 for any segments; badge of n outline points 6n / 4n − 4 (`glyphShape(k, …)`: 72 / 44,
  18 / 8, 24 / 12, 24 / 12 for k = 0 … 3).

## Installed tests

`MeshBeadsTests` (4): `equalsTheDialMarksBitForBit`, `countsAndClosure` (a closed trail of 121 beads, badge, sphere and
cube in turn, 5,392 / 4,684), `refusals` (the three above and a builder error passed through), `badgeIsTheFlatPrism`.
`SpokeLayoutTests` (3): `equalsThePendulumPointerExpression`, `spokeZeroIsNorthAndSpokesRunClockwise`,
`sectorsSitOnTheirSpokes`. With the four dial-mark tests (free functions) `host-shared` runs 11 tests in 2 suites.

## Use in Time-Lock Labyrinth

- The path part: centres `cellCentre(cell_t, y: 1.60 + 0.25 t)` for t = 0 … H, `.cube(edge: 0.16, bevel: 0, segments:
  bevelSegments)` where tick t waited, else `.sphere(radius: 0.10, segments: echoSegments)`.
- As built, also (tasks A30): the route tiles (`.badge`, one per route cell), the corridors (`.badge` rail and glyph per
  sentinel), sweep j (`.badge`, one per tick) and sentinel j (`.cube` body, `.badge` tag).
- The cursor's pointers: `SpokeLayout.point(around: door, radius: 0.50, spoke: tick mod L, of: L, y: 1.10)` per gate.

Pendulum Timeglass's two bead loops and its pointer forward to the same functions since `0579eafa2`; that is
R03-G21-04's work and evidence. A later change of either function is made there or in its own gate, never here.
