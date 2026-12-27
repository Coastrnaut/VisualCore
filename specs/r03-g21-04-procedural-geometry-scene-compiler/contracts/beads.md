# Contract: the bead stack (VisualCoreScenes lift, clarify Q1)

File: `Packages/VisualCore/Sources/VisualCoreScenes/MeshPlacement+Beads.swift` (56 lines). Tests:
`Packages/VisualCore/Tests/VisualCoreScenesTests/MeshBeadsTests.swift` (85 lines). Installed by this
gate in `f622e65c3` (reconciled 2026-12-26); evidence `host-shared-r2`, `host-visualcore-scenes`, `api`.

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
- Counts (row 0 … 3 segments as Phase Garden uses them): sphere 0.08 with 3 segments 37 / 60, with 2 17 / 24; cube
  bevel 0 24 / 12 on every row; badge of `glyphShape(k, 0.16)` 72 / 44, 18 / 8, 24 / 12, 24 / 12 for k = 0 … 3.

## Tests (MeshBeadsTests; 4 tests, all pass in `host-shared-r2`)

| Test | Asserts |
|---|---|
| `equalsTheDialMarksBitForBit` | a six-bead Pendulum-Timeglass-shaped stack (sphere 0.12, cube 0.20, bevel 0, segments 3) equals the merged dial marks, mesh and digest |
| `countsAndClosure` | the three shapes' counts above; a 121-bead trail (round badge, 3-segment sphere, cube in turn) is closed, 5,392 / 4,684 |
| `refusals` | empty, mismatched, non-finite → `MeshError`; a builder's own refusal (sphere radius) passes through |
| `badgeIsTheFlatPrism` | one badge bead equals `Mesh.flatPrism` of the same outline (digest) |

## Adopters

- Pendulum Timeglass (this gate, lead; commit `0579eafa2`): `echoesMesh` (PendulumTimeglassSceneCompiler.swift:306–318)
  and the rules-bound echo loop (:580–587) call `Mesh.beads`. Both take the shape from the internal helper
  `echoShape(held:detail:)` (:323–326): `.cube(edge: echoBox, bevel: 0, segments: bevelSegments)` where the
  dial mark was fixed and `.sphere(radius: echoRadius, segments: echoSegments)` where it was adjustable. Proof:
  `pt-unchanged` (five pins), `pt-pins`, `pt-forwards` (2), `documented-decls-pt` (281, unchanged: no public line).
- Phase Garden (this gate): the trails, with all three shapes.
- Time-Lock Labyrinth (R03-G20-04): adopts the installed builder (its own contracts/beads.md states the same API).

## Branch

The lift branch was taken: this gate installed the builder with `SpokeLayout` first (`f622e65c3`), and R03-G20-04
adopts both. Row F4 (`adopt-beads`) was not needed; it was run later and exits 0. The adopt branch stays described in
plan §Adopt branch as the alternative not taken.
