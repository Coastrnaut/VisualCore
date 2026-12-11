# Contract: PhasePrismScene and PhasePrismExperience (R03-G08-04)

Every public declaration has `///` documentation giving its range, cost and determinism. Errors use typed throws; no
`catch let … as` pattern on a typed-throws call. No VisualCore source changes (research D0).

## PhasePrismScene.swift (agent A)

```swift
public enum PrismPartKind: String, Sendable, CaseIterable { case frame, chamber, source, light, rings, cages }
public enum PrismColorRole: Sendable, Equatable, CaseIterable { case frame, chamber, source, light, rings, cages }
public struct PrismChamberRecord: Sendable, Equatable {
    public let chamber, dial: Int; public let seen: [Int]          // seen phase per packet (seenPhase)
}
public struct PrismLightRecord: Sendable, Equatable {
    public let packet, harmonic: Int
    public let numerators: [Int]                                    // layers × lanes, row-major (readout)
}
public struct PrismRingRecord: Sendable, Equatable {
    public let packet, layer, lane, numerator: Int; public let full: Bool   // full iff numerator == 4^layer
}
public struct PrismCageRecord: Sendable, Equatable {
    public let trap, layer, lane: Int; public let lit: Bool; public let packet: Int   // first lighting packet, −1
}
public struct PrismScenePart: Sendable, Equatable {
    public let kind: PrismPartKind; public let index: Int
    public let role: PrismColorRole; public let mesh: Mesh
}
public struct PrismSceneDetail: Sendable, Equatable {
    public let tier, sphereSegments, bandSegments, capsuleSegments, bevelSegments: Int
    public static let table: [PrismSceneDetail]                     // 4 rows, research D5
}
public enum PhasePrismSceneError: Error, Sendable, Equatable, SceneBudgetFailure {
    case tier(Int), setting(reason: String), budget(tier: Int, vertices: Int)
    case mesh(part: String, reason: String)
    public var reasonCode: String                                   // "r3-g08.scene"
}
public struct PrismSceneSnapshot: Sendable, Equatable {
    public let levelFingerprint: String; public let setting: PrismSetting
    public let tier: Int; public let detailTier: Int
    public let parts: [PrismScenePart]
    public let chambers: [PrismChamberRecord]; public let lights: [PrismLightRecord]
    public let rings: [PrismRingRecord]; public let cages: [PrismCageRecord]
    public let judgement: String                                    // judge(level, setting).canonicalText
    public let vertexCount: Int; public let drawCalls: Int
    public let boundsCentre: Vec3; public let boundsRadius: Double
    public var digest: String                                       // research D4, computed on read
}
```

## PhasePrismSceneCompiler.swift (agent A)

```swift
public enum PhasePrismSceneCompiler {
    public static func laneX(_ lane: Int, lanes: Int) -> Double                 // lane − (lanes − 1)/2
    public static func rowY(_ row: Int, layers: Int) -> Double                  // 0.90 (layers/2 − row)
    public static func packetZ(_ packet: Int, packets: Int) -> Double           // 0.44 (packet − (P − 1)/2)
    public static func lightRadius(numerator: Int, layer: Int) -> Double        // research D3; precondition n > 0
    public static func compile(_ level: PhasePrismLevel, setting: PrismSetting,
                               tier: Int) throws(PhasePrismSceneError) -> PrismSceneSnapshot
    static func compile(_:setting:tier:budget:)               // internal: fallback tests with a given FamilyBudget
    public static func camera(_ snapshot: PrismSceneSnapshot) -> OrbitCamera   // SphereFraming of the bounds
}
public struct PrismSceneCache: Sendable {
    public init(level: PhasePrismLevel)
    public private(set) var levelBuilds: Int, chamberBuilds: Int, sourceBuilds: Int, lightBuilds: Int
    public mutating func snapshot(setting: PrismSetting,
                                  tier: Int) throws(PhasePrismSceneError) -> PrismSceneSnapshot
}
```

Rules:

- **Validation order:** research D6; the first bad value throws; nothing is built before it passes.
- **Parts:** frame 0, chamber 0 … C − 1, source 0 … P − 1, light 0 … P − 1, rings 0, cages 0 (only when the level has
  a trap). Part names in errors: "<kind> <index>".
- **Shapes:** spec clarification 2 as amended (research D1, D2); every part through `SceneMeshBuild.closed`; rows
  through `SceneRowPlan.firstFitting` against `FamilyBudget.round3(.waveMathematics, tier:)`.
- **Records:** chamber i's `seen[p] == PhasePrismCrystal.seenPhase(level, setting, chamber: i, packet: p)`; light p's
  `numerators[(k − 1) · lanes + l] == readout(level, setting, packet: p).numerator(layer: k, lane: l)`; rings in
  packet, then bead order; cages in trap order, `packet` the lowest packet index with a non-zero numerator there;
  `judgement == judge(level, setting).canonicalText`.
- **Light:** one sphere per facet with a non-zero numerator, none on a dark facet.
- **Equality:** a cache snapshot equals `compile` for the same inputs; compiling never changes the play state.
- **Digest:** header "pp-scene 1", "<tier> <detail row>", one line per part "<kind> <index> <mesh digest> <records>"
  and a closing "judgement <text>" line (implement-log I2, converge T-023).
- **Cache:** the frame, rings and cages once per row; a chamber part once per (row, chamber, dial); a source part once
  per (row, packet, harmonic); the light parts per snapshot (research D7, converge T-022).

## PhasePrismGeometryDrawing.swift (iOS, agent C)

```swift
@MainActor public final class PhasePrismGeometryDrawing: RenderScene {
    public init(snapshot: PrismSceneSnapshot)
    public private(set) var failureReason: String?
    public var gpuParts: Int { get }
    public func update(_ snapshot: PrismSceneSnapshot)      // rebuilds only parts whose mesh changed
    public func releaseGPU()                 // also on UIApplication.didReceiveMemoryWarningNotification
    public static func color(_ role: PrismColorRole) -> Vec4
    // RenderScene: setup, resize, render, teardown — the shape of BesselFountainGeometryDrawing
}
```

Stills (`PhasePrismStillTests.swift`): research D8; prints `PROBE still <id> <runtime> sha256=<hex>`, writes PNGs
only under `VC_WRITE_STILLS`; a forced failure leaves `failureReason` set and the frame clear.
