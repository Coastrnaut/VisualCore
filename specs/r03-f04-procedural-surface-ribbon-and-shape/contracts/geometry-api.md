# Contract: R03-F04 public API (VisualCoreScenes)

```swift
public enum PolytopeMeshError: Error, Sendable, Equatable { case depth(Int), faceRemoved, emptied, cutLimit }
public enum PolytopeMeshes {
    public static func mesh(_ polytope: ExactPolytope) -> Mesh
    public static func chamfered(_ polytope: ExactPolytope, depth: Int) throws(PolytopeMeshError) -> ExactPolytope
    public static func edgeTubes(_ polytope: ExactPolytope, radius: Double, sides: Int,
                                 budget: MeshBudget = .default) throws(MeshError) -> Mesh
}
public enum HarmonicCurves {
    public static func samples(_ samples: [HarmonicSample], scale: Double, closed: Bool) throws(MeshError) -> CurveSamples
}
```

Every symbol carries `///` with its range, exactness or tolerance, and cost.
