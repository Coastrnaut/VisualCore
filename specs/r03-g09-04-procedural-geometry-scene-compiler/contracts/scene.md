# Contract: MeshOutline.polar, PolarWaveglassScene and PolarWaveglassExperience (R03-G09-04)

Every public declaration has `///` documentation giving its range, cost and determinism. Errors use typed throws; no
`catch let … as` pattern on a typed-throws call.

## MeshOutline+Polar.swift (VisualCoreScenes, agent D)

```swift
extension MeshOutline {
    /// research D1: m = radii.count ≥ 3, every radius finite and > 0, samples ≥ 1, from finite.
    /// Point (j, k), j = 0 … m − 1, k = 0 … samples − 1: angle 2π · (Double(j) + Double(k) / Double(samples))
    /// / Double(m) + from; radius radii[j] when k == 0, else (1 − t) · radii[j] + t · radii[(j + 1) % m] with
    /// t = Double(k) / Double(samples); point (radius · cos angle, radius · sin angle). m · samples points.
    public static func polar(radii: [Double], samples: Int, from: Double = 0) throws(MeshError) -> [Vec2]
}
```

Adoption: `HarmonicArchipelagoSceneCompiler.crown(lobes:step:steps:)` builds its radii list (vertex 0 `crownKey` when
steps > 1, else even `crownOuter`, odd `crownInner`) and calls `MeshOutline.polar(radii:samples: 1, from: turn)`;
its meshes, digests and pinned tests stay bit-identical.

## PolarWaveglassScene.swift (agent A)

```swift
public enum PolarPartKind: String, Sendable, CaseIterable { case frame, disk, rim, lens, gates, shards }
public enum PolarColorRole: Sendable, Equatable, CaseIterable { case frame, disk, rim, lens, gates, shards }
public struct PolarRimRecord: Sendable, Equatable { public let radii: [Int]; public let crests: [Int] }
public struct PolarLensRecord: Sendable, Equatable {
    public let lens, petals, amplitude, twist: Int
    public let petalsAdjustable, amplitudeAdjustable, twistAdjustable: Bool
}
public struct PolarGateRecord: Sendable, Equatable {
    public let gate, spoke, lo, hi, radius: Int; public let crest: Bool; public let holds: Bool
}
public struct PolarShardRecord: Sendable, Equatable {
    public let shard, sector, lo, hi, low, high: Int; public let crossed: Bool
}
public struct PolarScenePart: Sendable, Equatable {
    public let kind: PolarPartKind; public let index: Int
    public let role: PolarColorRole; public let mesh: Mesh
}
public struct PolarSceneDetail: Sendable, Equatable {
    public let tier, samples, tubeSides, sphereSegments, capsuleSegments, bevelSegments: Int
    public static let table: [PolarSceneDetail]                     // 4 rows, research D5
}
public enum PolarWaveglassSceneError: Error, Sendable, Equatable, SceneBudgetFailure {
    case tier(Int), setting(reason: String), budget(tier: Int, vertices: Int)
    case mesh(part: String, reason: String)
    public var reasonCode: String                                   // "r3-g09.scene"
}
public struct PolarSceneSnapshot: Sendable, Equatable {
    public let levelFingerprint: String; public let setting: PolarSetting
    public let tier: Int; public let detailTier: Int
    public let parts: [PolarScenePart]
    public let rim: PolarRimRecord; public let lenses: [PolarLensRecord]
    public let gates: [PolarGateRecord]; public let shards: [PolarShardRecord]
    public let judgement: String                                    // judge(level, setting).canonicalText
    public let vertexCount: Int; public let drawCalls: Int
    public let boundsCentre: Vec3; public let boundsRadius: Double
    public var digest: String                                       // research D4, computed on read
}
```

## PolarWaveglassSceneCompiler.swift (agent A)

```swift
public enum PolarWaveglassSceneCompiler {
    public static let unitsPerWorld: Double                                    // 64
    public static func reach(_ level: PolarWaveglassLevel) -> Double            // R, research D2
    public static func hubCentre(_ lens: Int, lenses: Int, reach: Double) -> Vec3
    public static func spokePoint(_ spoke: Int, radius: Int, z: Double) -> Vec3 // radius ÷ 64 at 2π spoke ÷ 24
    public static func compile(_ level: PolarWaveglassLevel, setting: PolarSetting,
                               tier: Int) throws(PolarWaveglassSceneError) -> PolarSceneSnapshot
    static func compile(_:setting:tier:budget:)               // internal: fallback tests with a given FamilyBudget
    public static func camera(_ snapshot: PolarSceneSnapshot) -> OrbitCamera   // SphereFraming of the bounds
}
public struct PolarSceneCache: Sendable {
    public init(level: PolarWaveglassLevel)
    public private(set) var levelBuilds: Int, lensBuilds: Int, rimBuilds: Int
    public mutating func snapshot(setting: PolarSetting,
                                  tier: Int) throws(PolarWaveglassSceneError) -> PolarSceneSnapshot
}
```

Rules:

- **Validation order:** research D6; the first bad value throws; nothing is built before it passes.
- **Parts:** frame 0, disk 0, rim 0, lens 0 … L − 1, gates 0, shards 0 (only when the level has a shard). Part names
  in errors: "<kind> <index>".
- **Shapes:** spec clarification 2 and research D3; the disk and rim from `MeshOutline.polar(radii: radii ÷ 64,
  samples: row.samples)`; every part through `SceneMeshBuild.closed`; rows through `SceneRowPlan.firstFitting`
  against `FamilyBudget.round3(.waveMathematics, tier:)`.
- **Records:** `rim.radii == PolarWaveglassRim.radii(level, setting)`, `rim.crests == readout.crests`; lens i's dials
  equal `setting.petals[i]`, `amplitudes[i]`, `twists[i]`, flags `allowedPetals.count > 1`,
  `allowedAmplitudes.count > 1`, `twistAdjustable`; gate g's radius `radii[spoke]`, crest iff the spoke is in
  `crests`, holds iff crest and lo ≤ radius ≤ hi; shard s's `low … high == readout.sweeps[s]`, crossed iff the
  intervals meet; `judgement == judge(level, setting).canonicalText`.
- **Crest beads:** one sphere per crest spoke, none elsewhere; every spoke point of the outline at its exact radius.
- **Equality:** a cache snapshot equals `compile` for the same inputs; compiling never changes the play state.
- **Digest:** research D4.
- **Cache:** research D7; at most 256 lens parts per row, the oldest dropped first.

## PolarWaveglassGeometryDrawing.swift (iOS, agent C)

```swift
@MainActor public final class PolarWaveglassGeometryDrawing: RenderScene {
    public init(snapshot: PolarSceneSnapshot)
    public private(set) var failureReason: String?
    public var gpuParts: Int { get }
    public func update(_ snapshot: PolarSceneSnapshot)      // rebuilds only parts whose mesh changed
    public func releaseGPU()                 // also on UIApplication.didReceiveMemoryWarningNotification
    public static func color(_ role: PolarColorRole) -> Vec4
    // RenderScene: setup, resize, render, teardown — the shape of PhasePrismGeometryDrawing
}
```

Stills (`PolarWaveglassStillTests.swift`): research D8; prints `PROBE still <id> <runtime> sha256=<hex>`, writes
PNGs only under `VC_WRITE_STILLS`; a forced failure leaves `failureReason` set and the frame clear.
