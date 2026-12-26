# Contract: the bead stack (VisualCoreScenes, clarify Q4)

File: `Packages/VisualCore/Sources/VisualCoreScenes/MeshPlacement+Beads.swift` (new; proposed). Tests:
`Packages/VisualCore/Tests/VisualCoreScenesTests/MeshBeadsTests.swift` (new; proposed). Compiled and run in
a scratch copy outside the repository; not evidence.

This is R03-G21-04's contract: API, behaviour, order of refusals, order of vertices and indices, and tests are the same
in both gates. Only §Adopters and §Branch are this gate's. It replaces contracts/echo-stack.md
(`Mesh.echoStack`, renamed by the lead's ruling O1). A change here is made in both gates.

## Public API (two baseline lines)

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

Baseline lines (`check_public_api.py` form):

```text
VisualCoreScenes | enum | public enum BeadShape: Sendable, Equatable
VisualCoreScenes | func | public static func beads(at centres: [Vec3], shapes: [BeadShape]) throws(MeshError) -> Mesh
```

## Behaviour

- Refuses with `.invalidInput` (before building anything, in this order): no centre; `centres.count !=
  shapes.count`; any non-finite centre.
- Bead i: sphere → `Mesh.sphere(centre: centres[i], radius:, segments:)`; cube → `Mesh.bevelledBox(size: Vec3(e, e,
  e), radius: bevel, segments:).translated(by: centres[i])`; badge → `Mesh.flatPrism(outline:, depth:, centre:
  centres[i])`; builder errors pass through unchanged.
- Result `Mesh.merged(beads)` in index order. Bit-equal to building the same shapes one by one and merging them; in
  particular to `Mesh.dialMark` per bead (sphere when adjustable, cube when fixed), then `Mesh.merged`.
- Counts per bead (vertices / triangles): sphere with e segments 4e² + 1 / 8e² − 4e (37 / 60 for 3, 17 / 24 for 2);
  cube with bevel 0 24 / 12 for any segments; badge of n outline points 6n / 4n − 4 (`glyphShape(k, …)`: 72 / 44,
  18 / 8, 24 / 12, 24 / 12 for k = 0 … 3).

## Tests (MeshBeadsTests; scratch versions of the first three passed, the fourth is proposed)

| Test | Asserts |
|---|---|
| `equalsTheDialMarksBitForBit` | a six-bead Pendulum-Timeglass-shaped stack (sphere 0.12, cube 0.20, bevel 0, segments 3) equals the merged dial marks, mesh and digest |
| `countsAndClosure` | the three shapes' counts above; a 121-bead mixed trail is closed (scratch 5,392 / 4,684) |
| `refusals` | empty, mismatched, non-finite → `MeshError` |
| `badgeIsTheFlatPrism` | one badge bead equals `Mesh.flatPrism` of the same outline (digest) |

The suite is `@Suite struct MeshBeadsTests`; `host-shared` runs it with the four `MeshDialMarkTests` (8 tests).

## Adopters

1. Pendulum Timeglass (branch A: this gate, by the lead): `echoesMesh` (PendulumTimeglassSceneCompiler.swift:306–318)
   and the rules-bound echo loop (:574–585) call `Mesh.beads` with `.cube(edge: echoBox, bevel: 0, segments:
   bevelSegments)` where the mark was fixed and `.sphere(radius: echoRadius, segments: echoSegments)` where it was
   adjustable (radius 0.12, edge 0.20, y 0.30). Proof: `pt-unchanged` (five pins, PendulumTimeglassSceneTests.swift
   :369–373), `pt-pins`, `no-echo-copy-pt`, `documented-decls-pt` (281, unchanged).
2. Time-Lock Labyrinth: the path part, centres `cellCentre(cell_t, y: 1.60 + 0.25 t)`, `.cube(edge: 0.16, bevel: 0,
   segments: bevelSegments)` where tick t waited, else `.sphere(radius: 0.10, segments: echoSegments)`.

Checked in a scratch build with this exact builder (2026-12-26): 800 path parts, 1,888 echo parts and 16 rules-bound
echo parts equal today's merged dial marks, mesh and digest.

## Branch

- **A — this gate is first:** it writes this file and its tests with all three shapes, badge included, forwards both
  Pendulum Timeglass loops, adds the two baseline lines (6,555 declarations with `SpokeLayout`, plan O6) and one
  sentence in
  `Packages/VisualCore/README.md` after `LatticeLayout`. R03-G21-04 then adopts it without an edit.
- **B — R03-G21-04 is first:** no VisualCore, API or Pendulum Timeglass edit here; `host-shared` runs the lifted suite
  at this gate's commit and `pathUsesTheSharedStack` compares the path mesh digest with a direct call.
