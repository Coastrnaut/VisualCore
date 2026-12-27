# Contract: the spoke point (VisualCoreScenes lift, clarify Q2)

File: `Packages/VisualCore/Sources/VisualCoreScenes/SpokeLayout.swift` (25 lines). Tests:
`Packages/VisualCore/Tests/VisualCoreScenesTests/SpokeLayoutTests.swift` (52 lines). Installed by this
gate in `f622e65c3` (reconciled 2026-12-26); evidence `host-shared-r2`, `host-visualcore-scenes`, `api`.

## Public API (two baseline lines)

```swift
public enum SpokeLayout {
    public static func point(around centre: Vec3, radius: Double, spoke: Int, of count: Int, y: Double) -> Vec3
}
```

```text
VisualCoreScenes | enum | public enum SpokeLayout
VisualCoreScenes | func | public static func point(around centre: Vec3, radius: Double, spoke: Int, of count: Int,
    y: Double) -> Vec3
```

(the second baseline entry is one line in the file; wrapped here at 120 characters).

## Behaviour

θ = `2 * Double.pi * Double(spoke) / Double(max(count, 1))`; the result is

```swift
Vec3(centre.x + radius * sin(theta), y, centre.z - radius * cos(theta))
```

and `centre.y` is unused. Total for finite inputs; no throw. Spoke 0 points to −z and spokes
run clockwise seen from above, the convention of `Mesh.sectorRing` (MeshPlacement+SectorRing.swift:11–13); the
expressions and their order are those Pendulum Timeglass's dial pointer had before the forwarding, so the forwarding
keeps its digests.

## Tests (SpokeLayoutTests; 3 tests, all pass in `host-shared-r2`)

| Test | Asserts |
|---|---|
| `equalsThePendulumPointerExpression` | bit patterns equal to the inline expression for counts 2 … 8, every spoke |
| `spokeZeroIsNorthAndSpokesRunClockwise` | spoke 0 of 4 at (0, y, −r); spoke 1 at (+r, y, 0); count 0 taken as 1 |
| `sectorsSitOnTheirSpokes` | each of five sectors, raised in turn, points along its own spoke (cosine of the mean direction > 0.999) |

## Adopters

- **Phase Garden** (this gate): every spoke position.
- **Pendulum Timeglass** (lead ruling at analyze, 2026-12-26; it replaces clarify Q2's "no other game is edited" for
  this game): the dial pointer in `cursorMesh` (PendulumTimeglassSceneCompiler.swift:365–367) forwards in the same
  commit as its two bead loops, `0579eafa2`. As installed:

  ```swift
  let centre: Vec3 = SpokeLayout.point(around: dialCentre(pendulum, count: level.pendulumCount),
                                       radius: pointerReach, spoke: slot, of: level.loop, y: pointerY)
  meshes.append(try Mesh.sphere(centre: centre, radius: pointerRadius, segments: detail.echoSegments))
  ```

  The local `theta` is gone; `centre` stays and holds the point. The bits are equal: the same operations in the same
  order, and `max(count, 1)` is `level.loop` for every level (loops start at 1). Checked at analyze in a scratch
  program: 168,480 pairs (loops 1 … 64, every slot, 81 centres), 0 differ, with and without optimization. Proof:
  `pt-unchanged` (five pins), `pt-pins`, `pt-no-spoke-copy` (no `sin(`, `cos(` or `Double.pi` is left in that file). The
  inline expression in PendulumTimeglassSceneTests.swift:948 stays: it is the independent side.
- **Time-Lock Labyrinth** (R03-G20-04): its pointers, from the installed function.
- **Bessel Fountain and Gradient Locksmith** are not edited here; each may adopt later with its pins unchanged.

This gate lifted first (`f622e65c3`); R03-G20-04 adopts the file unchanged.
