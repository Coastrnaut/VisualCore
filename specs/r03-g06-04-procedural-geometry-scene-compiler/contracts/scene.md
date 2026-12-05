# Contract: GradientLocksmithScene, GradientLocksmithExperience and the lifted helpers (R03-G06-04)

Every public declaration has `///` documentation giving its range, cost and determinism. Errors use typed throws.

## VisualCoreScenes (agent A, shared, game-free)

```swift
// SceneMeshBuild.swift
public protocol SceneMeshFailure: Error {
    static func mesh(part: String, reason: String) -> Self       // an enum case `mesh(part:reason:)` satisfies it
}
public enum SceneMeshBuild {
    /// Builds with `make`; a MeshError becomes Failure.mesh(part: name, reason: error.summary).
    public static func meshed<Failure: SceneMeshFailure>(_ name: String, as failure: Failure.Type,
        _ make: () throws(MeshError) -> Mesh) throws(Failure) -> Mesh
    /// meshed, then validate(requireClosed: true); an invalid report becomes .mesh(part: name, reason: firstLine).
    public static func closed<Failure: SceneMeshFailure>(_ name: String, as failure: Failure.Type,
        _ make: () throws(MeshError) -> Mesh) throws(Failure) -> Mesh
}
// MeshOutline.swift
public enum MeshOutline {
    /// n + 1 outer points from `from` to `to` (radians, counter-clockwise from +x), then n + 1 inner points back.
    /// Throws .invalidInput unless 0 ≤ inner < outer (finite), 0 < to − from ≤ 2π, steps ≥ 1.
    public static func annularSector(inner: Double, outer: Double, from: Double, to: Double,
                                     steps: Int) throws(MeshError) -> [Vec2]
}
// MeshPlacement.swift
extension Mesh {
    /// MeshShapes.extrusion(outline:depth:caps: true), laidFlat(), translated(by: centre).
    public static func flatPrism(outline: [Vec2], depth: Double, centre: Vec3,
                                 budget: MeshBudget = .default) throws(MeshError) -> Mesh
}
```

Adopters (one-line forwards, results unchanged): `built` in Harmonic Helix, Ripple Clockwork, Prism Symphony,
Harmonic Archipelago and Color Alchemy Spires → `SceneMeshBuild.closed(name, as: <Game>SceneError.self, make)`;
`meshed` in Archipelago and Spires → `SceneMeshBuild.meshed`; Spires' `prism` → `Mesh.flatPrism`. Each game's scene
error gains `extension <Game>SceneError: SceneMeshFailure {}`.

## GradientLocksmithScene.swift (agent B)

```swift
public enum LockPartKind: String, Sendable, CaseIterable { case wheel, belt, pins, hub }
public enum LockColorRole: Sendable, Equatable, CaseIterable { case wheel, belt, pins, hub }
public struct LockPinRecord: Sendable, Equatable {
    public let pin, seam, spoke, delta: Int; public let holds: Bool
}
public struct LockScenePart: Sendable, Equatable {
    public let kind: LockPartKind; public let index: Int
    public let role: LockColorRole; public let mesh: Mesh
    public let hues: [Int]                                   // HueStep.rawValue per spoke; wheels only
}
public struct LockSceneDetail: Sendable, Equatable {
    public let tier, arcSteps, tubeSides, revolutionSegments, sphereSegments: Int
    public static let table: [LockSceneDetail]               // 4 rows, research D6
}
public enum GradientLocksmithSceneError: Error, Sendable, Equatable, SceneMeshFailure {
    case tier(Int), offsets(wheel: Int, reason: String), budget(tier: Int, vertices: Int)
    case mesh(part: String, reason: String)
    public var reasonCode: String                            // "r3-g06.scene"
}
public struct LockSceneSnapshot: Sendable, Equatable {
    public let levelFingerprint: String; public let offsets: LockOffsets
    public let tier: Int; public let detailTier: Int
    public let parts: [LockScenePart]; public let pins: [LockPinRecord]
    public let vertexCount: Int; public let drawCalls: Int
    public let boundsCentre: Vec3; public let boundsRadius: Double
    public var digest: String                                // computed on read (research D7)
}
```

## GradientLocksmithSceneCompiler.swift (agent B)

```swift
public enum GradientLocksmithSceneCompiler {
    public static func innerRadius(wheel: Int) -> Double                     // 0.50 + 0.60 wheel
    public static func seamRadius(_ seam: Int) -> Double                     // 1.05 + 0.60 seam
    public static func spokeAngle(_ spoke: Int, sectors: Int) -> Double      // θ = 2π spoke ÷ S, clockwise from −z
    public static func height(_ kind: WheelKind) -> Double                   // 0.10, 0.18, 0.14
    public static func compile(_ level: GradientLocksmithLevel, offsets: LockOffsets,
                               tier: Int) throws(GradientLocksmithSceneError) -> LockSceneSnapshot
    static func compile(_:offsets:tier:budget:)              // internal: fallback tests with a given FamilyBudget
    public static func camera(_ snapshot: LockSceneSnapshot) -> OrbitCamera  // SphereFraming of the bounds
}
public struct LockSceneCache: Sendable {
    public init(level: GradientLocksmithLevel)
    public private(set) var levelBuilds: Int, wheelBuilds: Int
    public mutating func snapshot(offsets: LockOffsets,
                                  tier: Int) throws(GradientLocksmithSceneError) -> LockSceneSnapshot
}
```

Rules:

- **Validation order:** research D8; the first bad value throws.
- **Parts:** wheels 0 … W − 1, belts for geared wheels in wheel order (index = the geared wheel), pins (index 0),
  hub (index 0). Part names in errors: "wheel w", "belt w", "pins 0", "hub 0".
- **Closure:** each part must validate closed, or the compiler throws `.mesh(part:reason:)`.
- **Budget:** `BatchPlanner.plan` with one `DrawItem` per part (identity model, opaque) against the tier budget of
  `RenderFamily.chromaticLogic`.
- **Records:** `hues[p] == GradientLocksmithLock.shown(level, offsets:, wheel: w, spoke: p).rawValue`;
  `pins[i].holds == judge(level, offsets:).pins[i].holds`.
- **Equality:** a cache snapshot equals `compile` for the same inputs.

## GradientLocksmithGeometryDrawing.swift (iOS, agent D)

```swift
@MainActor public final class GradientLocksmithGeometryDrawing: RenderScene {
    public init(snapshot: LockSceneSnapshot)
    public private(set) var failureReason: String?
    public var gpuParts: Int
    public func update(_ snapshot: LockSceneSnapshot)        // rebuilds only parts whose mesh changed
    public func releaseGPU()                 // also on UIApplication.didReceiveMemoryWarningNotification
    public static func color(_ role: LockColorRole) -> Vec4
    // RenderScene: setup, resize, render, teardown
}
```
