# Contract: BesselFountainScene, BesselFountainExperience and the lifted band (R03-G07-04)

Every public declaration has `///` documentation giving its range, cost and determinism. Errors use typed throws; no
`catch let … as` pattern on a typed-throws call.

## VisualCoreScenes (agent A, shared, game-free)

```swift
// MeshPlacement.swift
extension Mesh {
    /// The closed solid of revolution of the rectangle inner … outer × bottom … top about +y: a solid cylinder when
    /// inner == 0 (profile (0, bottom), (outer, bottom), (outer, top), (0, top)), else a band whose profile repeats
    /// its first point at the end (research D2). Vertices 2 (s + 1) + 2 or 5 (s + 1) for s clamped segments.
    /// Throws .invalidInput unless every value is finite, 0 ≤ inner < outer, bottom < top; .budget past `budget`.
    public static func band(inner: Double, outer: Double, bottom: Double, top: Double, segments: Int,
                            budget: MeshBudget = .default) throws(MeshError) -> Mesh
}
```

Tests (`MeshBandTests.swift`): both forms validate closed; vertex counts; every position's radius equals inner or
outer (or 0 on the axis) and its height bottom or top within 1e-12; outward normals on the outer wall; each refusal
(non-finite, inner < 0, inner ≥ outer, bottom ≥ top); equal inputs give equal digests.

## BesselFountainScene.swift (agent B)

```swift
public enum FountainPartKind: String, Sendable, CaseIterable { case basin, fountain, crowns, lids, emitter, pump }
public enum FountainColorRole: Sendable, Equatable, CaseIterable { case rim, fountain, crowns, lids, emitter, pump }
public struct FountainCrownRecord: Sendable, Equatable {
    public let crown, ring, low, high, height: Int; public let passed: Bool
}
public struct FountainLidRecord: Sendable, Equatable {
    public let lid, first, last, ceiling: Int; public let touched: Bool
}
public struct FountainScenePart: Sendable, Equatable {
    public let kind: FountainPartKind; public let index: Int
    public let role: FountainColorRole; public let mesh: Mesh
}
public struct FountainSceneDetail: Sendable, Equatable {
    public let tier, revolutionSegments, sphereSegments, bevelSegments: Int
    public static let table: [FountainSceneDetail]            // 4 rows, research D7
}
public enum BesselFountainSceneError: Error, Sendable, Equatable, SceneBudgetFailure {
    case tier(Int), setting(reason: String), budget(tier: Int, vertices: Int)
    case mesh(part: String, reason: String)
    public var reasonCode: String                             // "r3-g07.scene"
}
public struct FountainSceneSnapshot: Sendable, Equatable {
    public let levelFingerprint: String; public let setting: FountainSetting
    public let tier: Int; public let detailTier: Int
    public let parts: [FountainScenePart]
    public let heights: [Int]                                 // rings 0 … R, equal to BesselFountainBasin.heights
    public let crowns: [FountainCrownRecord]; public let lids: [FountainLidRecord]
    public let pump: Int; public let pumpUsed: Int
    public let vertexCount: Int; public let drawCalls: Int
    public let boundsCentre: Vec3; public let boundsRadius: Double
    public var digest: String                                 // computed on read (research D8)
}
```

## BesselFountainSceneCompiler.swift (agent B)

```swift
public enum BesselFountainSceneCompiler {
    public static func ringRadius(_ ring: Int) -> Double                  // 0.25 ring
    public static func worldHeight(_ units: Int) -> Double                // units · 2⁻¹² (exact)
    public static func slotCentre(_ slot: Int) -> Vec3                    // radius 4.80, θ = π/4 + slot π/2, y 0
    public static func plinthHeight(_ kind: SlotKind) -> Double           // 0.10, 0.16, 0.28
    public static func pumpTileCentre(_ tile: Int, pump: Int) -> Vec3     // radius 5.60, θ = (tile − (P − 1)/2) 0.09
    public static func compile(_ level: BesselFountainLevel, setting: FountainSetting,
                               tier: Int) throws(BesselFountainSceneError) -> FountainSceneSnapshot
    static func compile(_:setting:tier:budget:)               // internal: fallback tests with a given FamilyBudget
    public static func camera(_ snapshot: FountainSceneSnapshot) -> OrbitCamera   // SphereFraming of the bounds
}
public struct FountainSceneCache: Sendable {
    public init(level: BesselFountainLevel)
    public private(set) var levelBuilds: Int, emitterBuilds: Int, pumpBuilds: Int, fountainBuilds: Int
    public mutating func snapshot(setting: FountainSetting,
                                  tier: Int) throws(BesselFountainSceneError) -> FountainSceneSnapshot
}
```

Rules:

- **Validation order:** research D9; the first bad value throws; nothing is built before it passes.
- **Parts:** basin 0, fountain 0, crowns 0, lids 0 (only when the level has a lid), emitter 0 … N − 1, pump 0. Part
  names in errors: "<kind> <index>".
- **Shapes:** research D2 … D6; every part through `SceneMeshBuild.closed`; rows through `SceneRowPlan.firstFitting`
  against `FamilyBudget.round3(.waveMathematics, tier:)`.
- **Records:** `heights == BesselFountainBasin.heights(level, setting:)`; crown i's `height` and `passed` from
  `judge(...).crowns[i]`; lid i `touched` iff `judge(...).lidContacts` holds `.lidContact(lid: i, ring: _)`;
  `pumpUsed == judge(...).pumpUsed`.
- **Equality:** a cache snapshot equals `compile` for the same inputs; compiling never changes the play state.

## BesselFountainGeometryDrawing.swift (iOS, agent D)

```swift
@MainActor public final class BesselFountainGeometryDrawing: RenderScene {
    public init(snapshot: FountainSceneSnapshot)
    public private(set) var failureReason: String?
    public var gpuParts: Int { get }
    public func update(_ snapshot: FountainSceneSnapshot)    // rebuilds only parts whose mesh changed
    public func releaseGPU()                 // also on UIApplication.didReceiveMemoryWarningNotification
    public static func color(_ role: FountainColorRole) -> Vec4
    // RenderScene: setup, resize, render, teardown — the shape of GradientLocksmithGeometryDrawing
}
```

Stills (`BesselFountainStillTests.swift`): research D11; prints `PROBE still <id> <runtime> sha256=<hex>`, writes PNGs
only under `VC_WRITE_STILLS`; a forced failure leaves `failureReason` set and the frame clear.
