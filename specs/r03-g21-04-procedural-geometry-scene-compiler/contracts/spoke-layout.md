# Contract: the spoke point (VisualCoreScenes lift, clarify Q2)

File: `Packages/VisualCore/Sources/VisualCoreScenes/SpokeLayout.swift` (new; proposed). Tests:
`Packages/VisualCore/Tests/VisualCoreScenesTests/SpokeLayoutTests.swift` (new; proposed). Compiled and run at plan in a
scratch copy (research §Contract compile); not evidence.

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
expressions and their order are Pendulum Timeglass's dial pointer (PendulumTimeglassSceneCompiler.swift:359–364), so
the forwarding keeps its digests.

## Tests (SpokeLayoutTests; scratch versions passed)

| Test | Asserts |
|---|---|
| `equalsThePendulumPointerExpression` | bit patterns equal to the inline expression for counts 2 … 8, every spoke |
| `spokeZeroIsNorthAndSpokesRunClockwise` | spoke 0 of 4 at (0, y, −r); spoke 1 at (+r, y, 0); count 0 taken as 1 |
| `sectorsSitOnTheirSpokes` | a sector ring's first sector lies on spoke 0's side |

## Adopters

- **Phase Garden** (this gate): every spoke position.
- **Pendulum Timeglass** (lead ruling at analyze, 2026-12-26; it replaces clarify Q2's "no other game is edited" for
  this game): the dial pointer in `cursorMesh` (PendulumTimeglassSceneCompiler.swift:356, :359–362) forwards in the
  same commit as its two bead loops, by whichever gate lifts first:

  ```swift
  meshes.append(try Mesh.sphere(centre: SpokeLayout.point(around: dialCentre(pendulum, count: level.pendulumCount),
                                                          radius: pointerReach, spoke: slot, of: level.loop,
                                                          y: pointerY),
                                radius: pointerRadius, segments: detail.echoSegments))
  ```

  The local `theta` and `centre` go. The bits are equal: the same operations in the same order, and `max(count, 1)`
  is `level.loop` for every level (loops start at 1). Checked at analyze in a scratch program: 168,480 pairs (loops 1 …
  64, every slot, 81 centres), 0 differ, with and without optimization. Proof at implement: `pt-unchanged` (five pins),
  `pt-pins`, `pt-no-spoke-copy` (no `sin(`, `cos(` or `Double.pi` is left in that file; today's only ones are these
  three lines). The inline expression in PendulumTimeglassSceneTests.swift:948 stays: it is the independent side.
- **Time-Lock Labyrinth** (R03-G20-04): its pointers, from the installed function.
- **Bessel Fountain and Gradient Locksmith** are not edited here; each may adopt later with its pins unchanged.

If R03-G20-04 lifts first, it installs this file, test and API lines unchanged and forwards Pendulum Timeglass's
pointer; Phase Garden adopts them.
