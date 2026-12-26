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
a later adopter keeps its digests.

## Tests (SpokeLayoutTests; scratch versions passed)

| Test | Asserts |
|---|---|
| `equalsThePendulumPointerExpression` | bit patterns equal to the inline expression for counts 2 … 8, every spoke |
| `spokeZeroIsNorthAndSpokesRunClockwise` | spoke 0 of 4 at (0, y, −r); spoke 1 at (+r, y, 0); count 0 taken as 1 |
| `sectorsSitOnTheirSpokes` | a sector ring's first sector lies on spoke 0's side |

## Adopters

Phase Garden only (this gate). Pendulum Timeglass, Bessel Fountain and Gradient Locksmith are not edited (Q2); each
may adopt later with its pins unchanged.
