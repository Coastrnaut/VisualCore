# Contract: HarmonicHelixScene and HarmonicHelixExperience (R03-G01-04)

Every public declaration has `///` documentation giving its range, cost and determinism. Errors use typed throws.

## HarmonicHelixScene.swift

```swift
public enum HelixPartKind: String, Sendable, CaseIterable { case spiral, ring, volume, marker }
public enum HelixColorRole: Sendable, Equatable { case spiral(Int), ring, volume, marker }
public struct HelixScenePart: Sendable, Equatable { kind, index: Int, role: HelixColorRole, mesh: Mesh,
                                                   degenerate: Bool }
public struct HelixDetail: Sendable, Equatable {
    public let tier, tubeSides, ringSegments, ringSides, capsuleSegments: Int
    public static let table: [HelixDetail]            // 4 rows, research D2
}
public enum HarmonicHelixSceneError: Error, Sendable, Equatable {
    case steps(String), tier(Int), tick(Int), budget(tier: Int, vertices: Int), mesh(part: String, reason: String)
    public var reasonCode: String                       // "r3-g01.scene"
}
public struct HelixSceneSnapshot: Sendable, Equatable {
    public let levelFingerprint: String; public let steps: [Int]; public let spinTick: Int
    public let tier: Int; public let detailTier: Int
    public let parts: [HelixScenePart]; public let vertexCount: Int; public let drawCalls: Int
    public let digest: String
}
```

## HarmonicHelixSceneCompiler.swift

```swift
public enum HarmonicHelixSceneCompiler {
    public static let gridPerWorld: Double = 1_024
    public static let spiralRadius: Double = 0.12
    public static let markerRadius: Double = 0.3
    public static func compile(_ level: HarmonicHelixLevel, steps: [Int], spinTick: Int,
                               tier: Int) throws(HarmonicHelixSceneError) -> HelixSceneSnapshot
    static func compile(_ level:, steps:, spinTick:, tier:, budget: FamilyBudget)   // internal: fallback tests
}
public struct HelixSceneCache: Sendable {
    public init(level: HarmonicHelixLevel)
    public private(set) var levelBuilds: Int, spiralBuilds: Int
    public mutating func snapshot(steps: [Int], spinTick: Int,
                                  tier: Int) throws(HarmonicHelixSceneError) -> HelixSceneSnapshot
}
```

Rules:

- **Validation order:** tier (0 … 3), tick (≥ 0), then steps (count equals dials; each in 0 … steps − 1). The first
  bad value throws.
- **Parts:** listed in kind order; within a kind, by index.
- **Closure:** each mesh must validate closed, or the compiler throws `.mesh`.
- **Budget:** `BatchPlanner.plan` with one `DrawItem` per part (identity model, opaque) against the tier budget.
- **Equality:** a cache snapshot equals `compile` for the same inputs.

## HelixSceneFraming.swift

```swift
public enum HelixSceneFraming {
    public static func bounds(_ snapshot: HelixSceneSnapshot) -> (centre: Vec3, radius: Double)
    public static func camera(_ snapshot: HelixSceneSnapshot) -> OrbitCamera   // yaw 0.6, pitch 0.35, 2.2 × radius
}
```

## HarmonicHelixGeometryDrawing.swift (iOS)

```swift
@MainActor public final class HarmonicHelixGeometryDrawing: RenderScene {
    public init(snapshot: HelixSceneSnapshot)
    public private(set) var failureReason: String?
    public private(set) var gpuParts: Int                   // renderers currently built
    public func update(_ snapshot: HelixSceneSnapshot)      // rebuilds only parts whose mesh digest changed
    public func releaseGPU()                // also called on UIApplication.didReceiveMemoryWarningNotification
    public static func color(_ role: HelixColorRole) -> Vec4
    // RenderScene: setup, resize, render, teardown
}
```
