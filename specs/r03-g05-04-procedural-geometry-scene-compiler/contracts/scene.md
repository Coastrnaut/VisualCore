# Contract: ColorAlchemySpiresScene, ColorAlchemySpiresExperience and the lifted helpers (R03-G05-04)

Every public declaration has `///` documentation giving its range, cost and determinism. Errors use typed throws.

## VisualCoreScenes (agent A, shared, game-free)

```swift
// SceneMeshText.swift
extension MeshError { public var summary: String }          // research D8, the texts of the four copies
extension BatchPlanError { public var summary: String }     // research D8
extension MeshReport { public var firstLine: String }       // first line of description, else "invalid mesh"
// MeshBounds.swift
extension MeshBounds {
    public static func sphere(enclosing meshes: [Mesh]) -> (centre: Vec3, radius: Double)
}
// MeshPlacement.swift
extension Mesh { public func laidFlat() -> Mesh }           // (x, y, z) → (x, z, −y) for positions and normals
```

Adopters (one-line forwards, results unchanged): Harmonic Helix, Ripple Clockwork, Prism Symphony and Harmonic
Archipelago (`describe` ×2 and the report line in all four; `bounds` in Prism Symphony and Harmonic Archipelago;
`laidFlat` in Harmonic Archipelago's crown).

## ColorAlchemySpiresScene.swift (agent B)

```swift
public enum SpirePartKind: String, Sendable, CaseIterable { case plinth, rock, fixed, beam, tray }
public enum SpireColorRole: Sendable, Equatable, CaseIterable { case plinth, rock, fixed, beam, tray }
public struct SpireScenePart: Sendable, Equatable {
    public let kind: SpirePartKind; public let index: Int
    public let role: SpireColorRole; public let mesh: Mesh
    public let hues: [Int]                                  // HueStep.rawValue 0 … 11; beams only (analyze A3)
}
public struct SpireSceneDetail: Sendable, Equatable {
    public let tier, tubeSides, revolutionSegments, sphereSegments: Int
    public static let table: [SpireSceneDetail]              // 4 rows, research D5
}
public enum ColorAlchemySpiresSceneError: Error, Sendable, Equatable {
    case tier(Int), stacks(cell: Int, reason: String), budget(tier: Int, vertices: Int)
    case mesh(part: String, reason: String)
    public var reasonCode: String                          // "r3-g05.scene"
}
public struct SpireSceneSnapshot: Sendable, Equatable {
    public let levelFingerprint: String; public let stacks: SpireStacks
    public let tier: Int; public let detailTier: Int
    public let parts: [SpireScenePart]; public let vertexCount: Int; public let drawCalls: Int
    public let boundsCentre: Vec3; public let boundsRadius: Double
    public var digest: String                              // computed on read (research D6)
}
```

## ColorAlchemySpiresSceneCompiler.swift (agent B)

```swift
public enum ColorAlchemySpiresSceneCompiler {
    public static func cellCentre(_ level: ColorAlchemySpiresLevel, cell: Int) -> Vec3   // research D1, y = 0
    public static func slotCentre(_ slot: Int) -> Double                                // 0.20 + 0.20 slot
    public static func sides(kind: Int) -> Int                                          // kind + 3
    public static func compile(_ level: ColorAlchemySpiresLevel, stacks: SpireStacks,
                               tier: Int) throws(ColorAlchemySpiresSceneError) -> SpireSceneSnapshot
    static func compile(_:stacks:tier:budget:)              // internal: fallback tests with a given FamilyBudget
    public static func camera(_ snapshot: SpireSceneSnapshot) -> OrbitCamera  // SphereFraming of the bounds
}
public struct SpireSceneCache: Sendable {
    public init(level: ColorAlchemySpiresLevel)
    public private(set) var levelBuilds: Int, plinthBuilds: Int, trayBuilds: Int
    public mutating func snapshot(stacks: SpireStacks,
                                  tier: Int) throws(ColorAlchemySpiresSceneError) -> SpireSceneSnapshot
}
```

Rules:

- **Validation order:** research D7 (tier; cell count; per cell rock, fixed, height, kind; then an overdrawn tray
  kind as `.stacks(cell: -1, reason: "tray")`); the first bad value throws.
- **Parts:** cells row-major (plinth, rock or fixed by the cell's kind), beams in level order, then the tray.
- **Closure:** each part must validate closed, or the compiler throws `.mesh(part: "<kind> <index>", reason:)`.
- **Budget:** `BatchPlanner.plan` with one `DrawItem` per part (identity model, opaque) against the tier budget of
  `RenderFamily.chromaticLogic`.
- **Equality:** a cache snapshot equals `compile` for the same inputs.

## ColorAlchemySpiresGeometryDrawing.swift (iOS, agent D)

```swift
@MainActor public final class ColorAlchemySpiresGeometryDrawing: RenderScene {
    public init(snapshot: SpireSceneSnapshot)
    public private(set) var failureReason: String?
    public var gpuParts: Int
    public func update(_ snapshot: SpireSceneSnapshot)       // rebuilds only parts whose mesh changed
    public func releaseGPU()                // also on UIApplication.didReceiveMemoryWarningNotification
    public static func color(_ role: SpireColorRole) -> Vec4
    // RenderScene: setup, resize, render, teardown
}
```
