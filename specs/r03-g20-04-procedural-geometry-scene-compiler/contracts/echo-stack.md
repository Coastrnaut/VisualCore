# Contract: the shared echo stack (lift, clarify Q4)

## Branch A — this gate lifts `Mesh.echoStack`

File `Packages/VisualCore/Sources/VisualCoreScenes/MeshPlacement+EchoStack.swift` (new):

```swift
extension Mesh {
    /// A stack of echo marks: per centre a `Mesh.dialMark`, a sphere of `radius` where `boxed` is false and a cube of
    /// `cubeSize` (bevel `cubeBevel`) where it is true, merged in order.
    ///
    /// Range: at least one centre, as many flags as centres, every value valid for `dialMark`. Cost: one mark per
    /// centre. Deterministic.
    /// - Throws: `MeshError.invalidInput` for no centre or a flag count that differs; `MeshError` from
    ///   `Mesh.dialMark` or `Mesh.merged`.
    public static func echoStack(centres: [Vec3], boxed: [Bool], radius: Double, cubeSize: Double,
                                 cubeBevel: Double, sphereSegments: Int,
                                 bevelSegments: Int) throws(MeshError) -> Mesh
}
```

- Semantics: equal, bit for bit, to `Mesh.merged(centres.indices.map { dialMark(at: centres[i], adjustable:
  !boxed[i], …) })` (`MeshPlacement+DialMark.swift`, `CurveMeshes.swift:145`).
- Counts: Σ (boxed ? 24 / 12 : (4e² + 1) / (8e² − 4e)) vertices / triangles with e = `sphereSegments` (a radius-0 bevel
  gives the plain box of `dialMark`).
- API baseline line (sorted between `drag(from start: Vec2, to end:` and `edgeTubes`): `VisualCoreScenes | func |
  public static func echoStack(centres: [Vec3], boxed: [Bool], radius: Double, cubeSize: Double,`.
- `Packages/VisualCore/README.md`: one sentence in the VisualCoreScenes builders list after `LatticeLayout` (:871–872):
  the stack of sphere and box echoes shared by Pendulum Timeglass and Time-Lock Labyrinth.

Tests `Packages/VisualCore/Tests/VisualCoreScenesTests/MeshEchoStackTests.swift` (`@Suite struct MeshEchoStackTests`):

| Test | Asserts |
|---|---|
| `equalsTheDialMarksMerged` | digest equal to the merged marks for mixed flags (121 centres, segments 2 and 3) |
| `countsFollowTheShapes` | vertex and triangle counts by the formula above |
| `validatesClosed` | `MeshValidation.validate(requireClosed: true)` with no problem |
| `refusals` | empty centres and a flag count mismatch throw `.invalidInput` |

Scratch digests over 121 synthetic ticks (cross-check only): radius 0.12 segments 3 → 3,957 vertices, 5,340 triangles.

Adopters:

1. Pendulum Timeglass: `echoesMesh` (PendulumTimeglassSceneCompiler.swift:306) builds `centres` (X(x_k(t)), 0.30,
   z_t) and `boxed` (tick > 0 and held) and calls `echoStack(radius: echoRadius, cubeSize: echoBox, cubeBevel: 0,
   sphereSegments: detail.echoSegments, bevelSegments: detail.bevelSegments)`; `rulesBoundParts`' loop (:574–584)
   the same with all flags `!spheres`. Pins at PendulumTimeglassSceneTests.swift:369–373 unchanged (`pt-unchanged`,
   `pt-pins`); 1,888 echo parts equal their counts in the plan model.
2. Time-Lock Labyrinth: the path part, centres `cellCentre(cell_t, y: 1.60 + 0.25 t)`, `boxed` = `waited`, radius
   0.10, cube 0.16, bevel 0.

## Branch B — R03-G21-04 lifted first

This gate calls R03-G21-04's builder with sphere and box beads of the same sizes; no VisualCore, API or Pendulum
Timeglass edit; the path's counts and records are unchanged; research records the name. `host-shared-b` runs the
lifted suite at this gate's commit, and `pathUsesTheSharedStack` compares the path mesh digest with a direct call.
