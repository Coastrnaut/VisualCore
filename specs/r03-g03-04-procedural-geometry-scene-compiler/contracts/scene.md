# Contract: PrismSymphonyScene, PrismSymphonyExperience and the shared lifts (R03-G03-04)

Every public declaration has `///` documentation giving its range, cost and determinism. Errors use typed throws.

## VisualCoreScenes/ProjectedCoverage.swift

```swift
public struct ProjectedCoverage: Sendable, Equatable {
    public let size: Int                                   // 1 … 4,096
    public private(set) var cells: [Bool]                  // size × size, row-major, rows top down
    public init(size: Int, cells: [Bool])                  // precondition: cells.count == size * size
    public static func mask(_ meshes: [Mesh], viewProjection: Mat4, size: Int) -> ProjectedCoverage
    public subscript(x x: Int, y y: Int) -> Bool { get }  // labelled: coverage[x: i, y: j]
    public var count: Int                                  // set cells
    public func dilated(radius: Int) -> ProjectedCoverage  // (2r + 1)-pixel square; outside ignored
    public func eroded(radius: Int) -> ProjectedCoverage   // every cell of the square set; outside counts unset
    public func ratios(lit: [Bool]) -> (drawn: Double, stray: Double)
}
```

Rules: a cell is set when its centre (i + 0.5, j + 0.5) lies inside a projected triangle, edges included, either
winding; NDC → pixels as (ndc · 0.5 + 0.5) · size, row j of the projection stored at row size − 1 − j; a triangle with
a vertex at clip w ≤ 1e-9 or doubled area ≤ 1e-12 is skipped. `drawn` = |{set cells with a lit cell within 1}| ÷
count (1 when count is 0); `stray` = |{lit cells outside dilated(radius: 1)}| ÷ |{cells outside it}| (0 when none).

## VisualCoreRendering/PartMeshDrawing.swift (iOS)

```swift
public struct PartMeshInjectedFailure: Error, CustomStringConvertible, Sendable, Equatable {
    public let description: String; public init(description: String)  // thrown by the test seam
}
@MainActor public final class PartMeshDrawing<Key: Hashable & Sendable> {
    public static var retiredLimit: Int { 16 }
    public var retiredCount: Int                           // retired renderers held
    public private(set) var needsSync: Bool                // a sync is pending
    public func markNeedsSync()                            // compare again at the next sync; no GL call
    public init()
    public var clearColor: Vec4                            // default (0, 0, 0, 1)
    public private(set) var partBuilds: Int
    public var gpuParts: Int
    public var failAfterBuildsForTesting: Int?             // test seam
    public func update(_ parts: [(key: Key, mesh: Mesh)]) // draw order; no GL call
    public func sync(_ registry: ResourceRegistry) throws // builds new or changed parts only
    public func renderer(for key: Key) -> MeshRenderer?
    public func draw(colors: (Key) -> Vec4, view: Mat4, projection: Mat4, fog: MeshFog?,
                     context: RenderContext) throws       // sync, then one depth-tested pass in part order
    public func release()                                  // idempotent; only forgets an ended generation
}
```

## PrismSymphonyScene.swift

```swift
public enum PrismPartKind: String, Sendable, CaseIterable { case voice, prism, ring, links }
public enum PrismColorRole: Sendable, Equatable, CaseIterable { case voiceA, voiceB, voiceC, prism, ring, link }
public struct PrismScenePart: Sendable, Equatable { kind, index: Int, role: PrismColorRole, mesh: Mesh }
public struct PrismSceneDetail: Sendable, Equatable {
    public let tier, samples, voiceSides, ringSegments, ringSides, thinSides: Int
    public static let table: [PrismSceneDetail]            // 4 rows, research D3
}
public enum PrismSymphonySceneError: Error, Sendable, Equatable {
    case settings(String), tier(Int), budget(tier: Int, vertices: Int), mesh(part: String, reason: String)
    public var reasonCode: String                          // "r3-g03.scene"
}
public struct PrismSceneSnapshot: Sendable, Equatable {
    public let levelFingerprint: String; public let settings: PrismSettings
    public let tier: Int; public let detailTier: Int
    public let parts: [PrismScenePart]; public let vertexCount: Int; public let drawCalls: Int
    public let boundsCentre: Vec3; public let boundsRadius: Double   // the bounding sphere (box midpoint)
    public var digest: String                              // computed on read (research D4)
}
```

## PrismSceneLayout.swift

```swift
public struct PrismSceneLayout: Sendable, Equatable {
    public static let lanes: [Double] = [1, 0, -1]
    public static let pitch: Double = 0.8
    public init(level: PrismSymphonyLevel)
    public let columns: [Double]                           // X_0 … X_{J−1}
    public let centres: [[Vec3]]                           // per voice, per path index
    public let startX: Double, endX: Double                // −0.4 and X_{J−1} + 0.4
    public func segment(_ position: VoicePosition) -> (x0: Double, x1: Double)
    public func midpoint(_ position: VoicePosition) -> Vec3
}
```

## PrismSymphonySceneCompiler.swift

```swift
public enum PrismSymphonySceneCompiler {
    public static func compile(_ level: PrismSymphonyLevel, settings: PrismSettings,
                               tier: Int) throws(PrismSymphonySceneError) -> PrismSceneSnapshot
    static func compile(_ level:, settings:, tier:, budget: FamilyBudget)     // internal: fallback tests
    public static func camera(_ snapshot: PrismSceneSnapshot) -> OrbitCamera  // SphereFraming of the bounds
}
public struct PrismSceneCache: Sendable {
    public init(level: PrismSymphonyLevel)
    public private(set) var levelBuilds: Int, prismBuilds: Int
    public mutating func snapshot(settings: PrismSettings, tier: Int) throws(PrismSymphonySceneError)
        -> PrismSceneSnapshot
}
```

Rules:

- **Validation order:** tier (0 … 3), then settings (count equal to the prism count, then each index 0 … allowed
  count − 1). The first bad value throws.
- **Parts:** voices, prisms, rings, links; within a kind, by index.
- **Closure:** each part must validate closed, or the compiler throws `.mesh(part: "<kind> <index>", reason:)`.
- **Budget:** `BatchPlanner.plan` with one `DrawItem` per part (identity model, opaque) against the tier budget.
- **Equality:** a cache snapshot equals `compile` for the same inputs.

## PrismSymphonyGeometryDrawing.swift (iOS)

```swift
@MainActor public final class PrismSymphonyGeometryDrawing: RenderScene {
    public init(snapshot: PrismSceneSnapshot)
    public private(set) var failureReason: String?
    public var gpuParts: Int
    public func update(_ snapshot: PrismSceneSnapshot)    // rebuilds only parts whose mesh changed
    public func releaseGPU()                // also on UIApplication.didReceiveMemoryWarningNotification
    public static func color(_ role: PrismColorRole) -> Vec4
    // RenderScene: setup, resize, render, teardown
}
```
