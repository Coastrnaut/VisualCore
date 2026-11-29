# API contract: R02-G24-08 (CrystalQuarryCore additions, DEBUG or VISUALCORE_AUTOMATION only)

```swift
public enum CrystalQuarryGolden {
    public struct Frame: Sendable, Equatable { public let name: String; public let level: Int; public let tier: Int
        public let time: Double; public let actions: [CrystalQuarryAction]  // planning actions, commit not included
        public let commits: Bool; public let liftFraction: Double }        // commits: the commit follows the actions
    public static let width = 1_152, height = 768, schema = 1, quantum = 8
    public static let levels: [Int] = [1, 21, 41, 61, 81], time = 0.0, failedLevel = 1
    public static let writeSwitch = "CRYSTAL_QUARRY_WRITE_GOLDEN"
    public static var frames: [Frame] { get }                               // 17, fixed order
    public static func snapshot(_ frame: Frame) throws -> CrystalQuarrySceneSnapshot   // default presentation state
    public static func description(_ frame: Frame) throws -> Data            // JSON, sorted keys
    public static func digest(_ frame: Frame) throws -> String               // SHA-256 hex of the description
    public static func manifest() throws -> Data   // {"schema":1,"frames":{name: {"description":…, "digest":…}}}
    public static func writeIfRequested(to file: URL,
        environment: [String: String] = ProcessInfo.processInfo.environment) throws -> Bool   // false without switch
    public static func compare(_ frame: Frame, pinned: Data) throws -> String?   // nil when equal or within one quantum
}
// CrystalQuarrySceneGeometry (internal): static func gaugeTicks(_ snapshot: CrystalQuarrySceneSnapshot) -> [Double]
// — the tick x positions gauge(_:_:) draws (every 10 energy units from 0 to the energy, plus the spent boundary
// unless it coincides); extracted, output unchanged.
// CrystalQuarryBoardScene (experience, internal): var liveObjectCount: Int — GPU objects held; 0 after release()
// (exists since feature 533; used unchanged).
```

`compare` returns a message naming the frame and the first differing value (a position outside one 1/8-pixel quantum,
or any differing count, value, colour or material), or names a pinned digest that is not the digest of its pinned
description.

Existing names used unchanged: `CrystalQuarrySolver.solve(_:maxDepth:)`, `.workBound`, `CrystalQuarrySolution`
(`moves`, `actions`, `work`, `countsByDepth`, `nearestMissLoss`, `nearestMiss`, `nearestMissFailure`, `length`),
`CrystalQuarryBandProfile.plan`, `CrystalQuarryWitness`, `CrystalQuarryCounterexample`, `CrystalQuarryWitnessReport`
and `CrystalQuarryDifficulty` (`searchedBelow`, `work`) of `Core/Content/`, `CrystalQuarryLevel` (initialiser,
`fingerprint`), `CrystalQuarryPlay` (`handle`, `apply(_:expecting:)`, `fingerprint`, `actionsLeft`),
`CrystalQuarryRock.report`, `CrystalQuarryExperienceCore.generated(number:)`, `level(number:)`, `freshPlay(of:)`,
`levelNumber(forSeed:)`, `CrystalQuarryScenarios.certifiedActions(_:)`, `heroEntries`, `commitFailsEntries`,
`manifestSeed`, `CrystalQuarrySceneSnapshot(play:liftFraction:levelNumber:time:)`,
`CrystalQuarrySceneGeometry.camera(aspect:)`, `project(_:camera:)`, `centre(_:width:height:scale:)`, `lift(_:)`,
`gaugeMargin`, `actionsBar(_:_:)`, `referencePoints(_:)`, `paintOrder(_:)`, `pips(_:)`, `litActions(_:)`,
`CrystalQuarryPalette.all` and `CrystalQuarryMaterial` (both internal), `CrystalQuarryTier.all`,
`StableHash.sha256Hex`, `ProcessMemory.footprint()`.
