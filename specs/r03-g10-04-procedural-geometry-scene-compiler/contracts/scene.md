# Contract: shared span and dial mark, garden profile, StandingWaveGardenScene and Experience (R03-G10-04)

Every public declaration has `///` documentation giving its range, cost and determinism. Errors use typed throws; no
`catch let … as` pattern on a typed-throws call.

## MinimumSpan.swift (VisualCoreScenes, agent D)

```swift
public enum MinimumSpan {
    /// research D0: low, high, minimumLength finite; minimumLength ≥ 0; low ≤ high (else the two are swapped).
    /// c = (low + high) / 2; h = max((high − low) / 2, minimumLength / 2); returns (c − h)...(c + h).
    public static func widened(low: Double, high: Double, minimumLength: Double) -> ClosedRange<Double>
}
```

## MeshPlacement+DialMark.swift (VisualCoreScenes, agent D)

```swift
extension Mesh {
    /// A sphere of `radius` at `centre` (`sphereSegments`) when `adjustable`, else a bevelled cube of edge `cubeSize`
    /// and bevel `cubeBevel` (`bevelSegments`) translated to `centre`. Throws the builders' `MeshError`.
    public static func dialMark(at centre: Vec3, adjustable: Bool, radius: Double, cubeSize: Double,
                                cubeBevel: Double, sphereSegments: Int,
                                bevelSegments: Int) throws(MeshError) -> Mesh
}
```

Adoption (lead): Polar Waveglass's `mark(at:adjustable:detail:)` returns `Mesh.dialMark(at:adjustable:radius:
markRadius, cubeSize: markSize, cubeBevel: markBevel, …)`; its gates use `MinimumSpan.widened(low: lo ÷ 64, high: hi ÷
64, minimumLength: 0.12)` and its shards `…(minimumLength: 0.06)` with `max(lowerBound, 0)` as the inner radius. Its
meshes, digests and pinned tests stay bit-identical; its package manifest is rewritten.

## StandingWaveGardenField.profile (garden Core, lead)

```swift
extension StandingWaveGardenField {
    /// research D1: bed.length + 1 heights for positions bed.left … bed.right; 0 at both ends; the private
    /// height(bed, position:) strictly inside. O(length). Deterministic; never traps.
    public static func profile(_ bed: GardenBed) -> [Int]
}
```

## StandingWaveGardenScene.swift (agent A)

```swift
public enum GardenPartKind: String, Sendable, CaseIterable { case frame, membrane, wall, seeds, sockets, thorns }
public enum GardenColorRole: Sendable, Equatable, CaseIterable { case frame, membrane, wall, seed, socket, thorn }
public struct GardenBedRecord: Sendable, Equatable {
    public let bed, left, right, mode, amplitude: Int; public let modeAdjustable: Bool
}
public struct GardenWallRecord: Sendable, Equatable { public let wall, position: Int; public let adjustable: Bool }
public struct GardenSeedRecord: Sendable, Equatable {
    public let seed, position: Int; public let place: String
    public let height, lo, hi: Int; public let inSocket: Bool
}
public struct GardenThornRecord: Sendable, Equatable {
    public let thorn, seed, lo, hi, low, high: Int; public let snagged: Bool
}
public struct GardenScenePart: Sendable, Equatable {
    public let kind: GardenPartKind; public let index: Int
    public let role: GardenColorRole; public let mesh: Mesh
}
public struct GardenSceneDetail: Sendable, Equatable {
    public let tier, stripSides, sphereSegments, capsuleSegments, bevelSegments: Int
    public static let table: [GardenSceneDetail]                    // 4 rows, research D5
}
public enum StandingWaveGardenSceneError: Error, Sendable, Equatable, SceneBudgetFailure {
    case tier(Int), setting(reason: String), budget(tier: Int, vertices: Int)
    case mesh(part: String, reason: String)
    public var reasonCode: String                                   // "r3-g10.scene"
}
public struct GardenSceneSnapshot: Sendable, Equatable {
    public let levelFingerprint: String; public let setting: GardenSetting
    public let tier: Int; public let detailTier: Int
    public let parts: [GardenScenePart]
    public let beds: [GardenBedRecord]; public let walls: [GardenWallRecord]
    public let seeds: [GardenSeedRecord]; public let thorns: [GardenThornRecord]
    public let judgement: String                                    // judge(level, setting).canonicalText
    public let vertexCount: Int; public let drawCalls: Int
    public let boundsCentre: Vec3; public let boundsRadius: Double
    public var digest: String                                       // research D4, computed on read
}
```

## StandingWaveGardenSceneCompiler.swift (agent A)

```swift
public enum StandingWaveGardenSceneCompiler {
    public static let cellsPerWorld: Double                                   // 8
    public static let heightsPerWorld: Double                                 // 32
    public static func world(position: Int, height: Int, z: Double) -> Vec3  // (X ÷ 8, h ÷ 32, z)
    public static func compile(_ level: StandingWaveGardenLevel, setting: GardenSetting,
                               tier: Int) throws(StandingWaveGardenSceneError) -> GardenSceneSnapshot
    static func compile(_:setting:tier:budget:)               // internal: fallback tests with a given FamilyBudget
    public static func camera(_ snapshot: GardenSceneSnapshot) -> OrbitCamera  // SphereFraming of the bounds
}
public struct GardenSceneCache: Sendable {
    public init(level: StandingWaveGardenLevel)
    public private(set) var levelBuilds: Int, membraneBuilds: Int, wallBuilds: Int
    public mutating func snapshot(setting: GardenSetting,
                                  tier: Int) throws(StandingWaveGardenSceneError) -> GardenSceneSnapshot
}
```

Rules:

- **Validation order:** research D6; the first bad value throws; nothing is built before it passes.
- **Parts:** frame 0, membrane 0 … B − 1, wall 0 … W − 1, seeds 0, sockets 0, thorns 0 (only when the level has a
  thorn). Part names in errors: "<kind> <index>".
- **Shapes:** spec clarification 2 and research D2, D3; membranes through `Mesh.strip` over `profile(bed)`; marks via
  `Mesh.dialMark`; socket and thorn spans via `MinimumSpan.widened`; every part through `SceneMeshBuild.closed`; rows
  through `SceneRowPlan.firstFitting` against `FamilyBudget.round3(.waveMathematics, tier:)`.
- **Records:** beds equal `readout.beds` with `allowedModes.count > 1`; walls equal `setting.walls` with
  `allowedPositions.count > 1`; seed s's place, height from the readout, inSocket iff lo ≤ height ≤ hi; thorn t's
  `low … high == readout.sweeps[t]`, snagged iff the intervals meet; `judgement == judge(level, setting)
  .canonicalText`.
- **Exactness:** every membrane path point (X ÷ 8, profile[X − left] ÷ 32, 0) and every bead centre (X ÷ 8, h ÷ 32,
  0.30) exact; membranes 0 at their bounds.
- **Equality:** a cache snapshot equals `compile` for the same inputs; compiling never changes the play state.
- **Digest:** research D4. **Cache:** research D7.

## StandingWaveGardenGeometryDrawing.swift (iOS, agent C)

```swift
@MainActor public final class StandingWaveGardenGeometryDrawing: RenderScene {
    public init(snapshot: GardenSceneSnapshot)
    public private(set) var failureReason: String?
    public var gpuParts: Int { get }
    public func update(_ snapshot: GardenSceneSnapshot)      // rebuilds only parts whose mesh changed
    public func releaseGPU()                 // also on UIApplication.didReceiveMemoryWarningNotification
    public static func color(_ role: GardenColorRole) -> Vec4
    // RenderScene: setup, resize, render, teardown — the shape of PolarWaveglassGeometryDrawing at R03-G09-04
}
```

Stills (`StandingWaveGardenStillTests.swift`): research D8; prints `PROBE still <id> <runtime> sha256=<hex>`, writes
PNGs only under `VC_WRITE_STILLS`; a forced failure leaves `failureReason` set and the frame clear.
