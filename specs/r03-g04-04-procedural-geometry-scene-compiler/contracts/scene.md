# Contract: HarmonicArchipelagoScene, HarmonicArchipelagoExperience and the shared strip (R03-G04-04)

Every public declaration has `///` documentation giving its range, cost and determinism. Errors use typed throws.

## VisualCoreScenes/MeshShapes+Strip.swift

```swift
extension MeshShapes {
    public static func strip(path: [Vec3], width: Double, thickness: Double, up: Vec3, sides: Int, caps: Bool,
                             budget: MeshBudget = .default) throws(MeshError) -> Mesh
}
```

Rules: research D8. The centre of ring i is the i-th distinct point exactly; `sides` is clamped to 4 … 256; with
`caps` the mesh validates closed.

## HarmonicArchipelagoScene.swift

```swift
public enum ArchipelagoPartKind: String, Sendable, CaseIterable { case island, membrane, stones, storm }
public enum ArchipelagoColorRole: Sendable, Equatable, CaseIterable { case island, membrane, stone, storm }
public struct ArchipelagoScenePart: Sendable, Equatable {
    public let kind: ArchipelagoPartKind; public let index: Int
    public let role: ArchipelagoColorRole; public let mesh: Mesh
}
public struct ArchipelagoSceneDetail: Sendable, Equatable {
    public let tier, rockSegments, stripSides, solidSegments: Int
    public static let table: [ArchipelagoSceneDetail]       // 4 rows, research D3
}
public enum HarmonicArchipelagoSceneError: Error, Sendable, Equatable {
    case tier(Int), tick(Int), settings(String), budget(tier: Int, vertices: Int), mesh(part: String, reason: String)
    public var reasonCode: String                          // "r3-g04.scene"
}
public struct ArchipelagoSceneSnapshot: Sendable, Equatable {
    public let levelFingerprint: String; public let settings: ArchipelagoSettings
    public let tick: Int; public let tier: Int; public let detailTier: Int
    public let parts: [ArchipelagoScenePart]; public let vertexCount: Int; public let drawCalls: Int
    public let boundsCentre: Vec3; public let boundsRadius: Double
    public var digest: String                              // computed on read (research D4)
}
```

## HarmonicArchipelagoSceneCompiler.swift

```swift
public enum HarmonicArchipelagoSceneCompiler {
    public static let unit: Double                         // 16,384
    public static func world(_ point: GridPoint) -> Vec3   // (x, z, −y) ÷ unit
    public static func compile(_ level: HarmonicArchipelagoLevel, settings: ArchipelagoSettings, tick: Int,
                               tier: Int) throws(HarmonicArchipelagoSceneError) -> ArchipelagoSceneSnapshot
    static func compile(_:settings:tick:tier:budget:)       // internal: fallback tests with a given FamilyBudget
    public static func camera(_ snapshot: ArchipelagoSceneSnapshot) -> OrbitCamera  // SphereFraming of the bounds
}
public struct ArchipelagoSceneCache: Sendable {
    public init(level: HarmonicArchipelagoLevel)
    public private(set) var levelBuilds: Int, crownBuilds: Int, membraneBuilds: Int
    public mutating func snapshot(settings: ArchipelagoSettings, tick: Int,
                                  tier: Int) throws(HarmonicArchipelagoSceneError) -> ArchipelagoSceneSnapshot
}
```

Rules:

- **Validation order:** tier (0 … 3), tick (0 … 6), then settings (both counts equal to the island count, then each
  island's mode index in 0 ..< modes.count and step in 0 ..< steps). The first bad value throws.
- **Parts:** islands, membranes, stone parts (bridges with stones, by bridge), the storm part (when volumes exist).
- **Closure:** each part must validate closed, or the compiler throws `.mesh(part: "<kind> <index>", reason:)`.
  Two equal stones or volumes of one part are refused first, with reason "duplicate shape" (research D2).
- **Budget:** `BatchPlanner.plan` with one `DrawItem` per part (identity model, opaque) against the tier budget.
- **Equality:** a cache snapshot equals `compile` for the same inputs.

## HarmonicArchipelagoGeometryDrawing.swift (iOS)

```swift
@MainActor public final class HarmonicArchipelagoGeometryDrawing: RenderScene {
    public init(snapshot: ArchipelagoSceneSnapshot)
    public private(set) var failureReason: String?
    public var gpuParts: Int
    public func update(_ snapshot: ArchipelagoSceneSnapshot) // rebuilds only parts whose mesh changed
    public func releaseGPU()                // also on UIApplication.didReceiveMemoryWarningNotification
    public static func color(_ role: ArchipelagoColorRole) -> Vec4
    // RenderScene: setup, resize, render, teardown
}
```
