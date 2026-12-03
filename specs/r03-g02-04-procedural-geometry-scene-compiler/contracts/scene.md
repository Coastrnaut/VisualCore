# Contract: RippleClockworkScene and RippleClockworkExperience (R03-G02-04)

Every public declaration has `///` documentation giving its range, cost and determinism. Errors use typed throws.

## RippleClockworkScene.swift

```swift
public enum ClockPartKind: String, Sendable, CaseIterable { case path, gear, node, volume, particle }
public enum ClockColorRole: Sendable, Equatable { case path, gear, node, volume, particle }
public struct ClockScenePart: Sendable, Equatable { kind, index: Int, role: ClockColorRole, mesh: Mesh,
                                                    degenerate: Bool }
public struct ClockDetail: Sendable, Equatable {
    public let tier, pathSides, ringSegments, ringSides, sphereSegments: Int
    public static let table: [ClockDetail]            // 4 rows, research D2
}
public enum RippleClockworkSceneError: Error, Sendable, Equatable {
    case settings(String), tier(Int), tick(Int), budget(tier: Int, vertices: Int), mesh(part: String, reason: String)
    public var reasonCode: String                       // "r3-g02.scene"
}
public struct ClockSceneSnapshot: Sendable, Equatable {
    public let levelFingerprint: String; public let settings: ClockSettings; public let tick: Int
    public let tier: Int; public let detailTier: Int
    public let parts: [ClockScenePart]; public let vertexCount: Int; public let drawCalls: Int
    public var digest: String                           // computed on read (research D3)
}
```

## RippleClockworkSceneCompiler.swift

```swift
public enum RippleClockworkSceneCompiler {
    public static let gridPerWorld: Double = 1_024
    public static func reach(_ level: RippleClockworkLevel) -> Double          // Σ (radius + |lift|) ÷ 1,024
    public static func compile(_ level: RippleClockworkLevel, settings: ClockSettings, tick: Int,
                               tier: Int) throws(RippleClockworkSceneError) -> ClockSceneSnapshot
    static func compile(_ level:, settings:, tick:, tier:, budget: FamilyBudget)   // internal: fallback tests
}
public struct ClockSceneCache: Sendable {
    public init(level: RippleClockworkLevel)
    public private(set) var levelBuilds: Int, pathBuilds: Int
    public mutating func snapshot(settings: ClockSettings, tick: Int,
                                  tier: Int) throws(RippleClockworkSceneError) -> ClockSceneSnapshot
}
```

Rules:

- **Validation order:** tier (0 … 3), tick (≥ 0), then settings (dial count, each step 0 … steps − 1, selector count,
  each index 0 … allowed.count − 1). The first bad value throws; no Core precondition is ever reached.
- **Parts:** path, gears, nodes, volumes, particle; within a kind, by index.
- **Closure:** each mesh must validate closed, or the compiler throws `.mesh`.
- **Budget:** `BatchPlanner.plan` with one `DrawItem` per part (identity model, opaque) against the tier budget.
- **Ticks:** t is reduced mod 512 before use and stored reduced.
- **Equality:** a cache snapshot equals `compile` for the same inputs.

## ClockSceneFraming.swift

```swift
public enum ClockSceneFraming {
    public static func bounds(_ snapshot: ClockSceneSnapshot) -> (centre: Vec3, radius: Double)
    public static func camera(_ snapshot: ClockSceneSnapshot) -> OrbitCamera   // yaw 0.6, pitch 0.35, 2.2 × radius
}
```

## RippleClockworkGeometryDrawing.swift (iOS)

```swift
@MainActor public final class RippleClockworkGeometryDrawing: RenderScene {
    public init(snapshot: ClockSceneSnapshot)
    public private(set) var failureReason: String?
    public private(set) var gpuParts: Int                   // renderers currently built
    public func update(_ snapshot: ClockSceneSnapshot)      // rebuilds only parts whose mesh digest changed
    public func releaseGPU()                // also called on UIApplication.didReceiveMemoryWarningNotification
    public static func color(_ role: ClockColorRole) -> Vec4
    // RenderScene: setup, resize, render, teardown
}
```
