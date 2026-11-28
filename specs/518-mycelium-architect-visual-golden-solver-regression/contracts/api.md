# API contract: R02-G22-08 (MyceliumArchitectCore additions, DEBUG or VISUALCORE_AUTOMATION only)

```swift
public enum MyceliumArchitectGolden {
    public struct Frame: Sendable, Equatable { public let name: String; public let level: Int; public let tier: Int
        public let time: Double; public let actions: [MyceliumArchitectAction]; public let shownPulse: Int? }  // nil: the pulses run
    public static let width = 1_152, height = 768, schema = 1, quantum = 8
    public static let levels: [Int] = [1, 21, 41, 61, 81], time = 0.0
    public static let writeSwitch = "MYCELIUM_ARCHITECT_WRITE_GOLDEN"
    public static var frames: [Frame] { get }                               // 17, fixed order
    public static func snapshot(_ frame: Frame) throws -> MyceliumArchitectSceneSnapshot   // default presentation state
    public static func description(_ frame: Frame) throws -> Data            // JSON, sorted keys
    public static func digest(_ frame: Frame) throws -> String               // SHA-256 hex of the description
    public static func manifest() throws -> Data   // {"schema":1,"frames":{name: {"description":…, "digest":…}}}
    public static func writeIfRequested(to file: URL,
        environment: [String: String] = ProcessInfo.processInfo.environment) throws -> Bool   // false without switch
    public static func compare(_ frame: Frame, pinned: Data) throws -> String?   // nil when equal or within one quantum
}
// MyceliumArchitectBoardScene (experience, internal): var liveObjectCount: Int — GPU objects held; 0 after release()
// (exists since feature 513; used unchanged).
```

`compare` returns a message naming the frame and the first differing value (a position outside one 1/8-pixel quantum,
or any differing count, value, colour or material), or names a pinned digest that is not the digest of its pinned
description.

Existing names used unchanged: `MyceliumArchitectSolver.solve(_:maxDepth:)`, `.workBound`, `MyceliumArchitectSolution`
(`actions`, `work`, `countsByDepth`, `nearestMissLoss`, `nearestMiss`, `nearestMissFailure`),
`MyceliumArchitectBandProfile.plan`, the witness and counterexample types of `Core/Content/MyceliumArchitectWitness.swift`,
`MyceliumArchitectLevel` (initialiser, `fingerprint`), `MyceliumArchitectPlay` (`handle`, `apply(_:expecting:)`,
`fingerprint`, `report`), `MyceliumArchitectExperienceCore.generated(number:)`, `level(number:)`, `freshPlay(of:)`,
`arrangementPlan(of:)`, `MyceliumArchitectScenarios.heroPulse(_:)`,
`MyceliumArchitectSceneSnapshot(play:shownPulse:levelNumber:time:)`, `MyceliumArchitectSceneGeometry.camera(aspect:)`,
`project(_:camera:)`, `centre(_:_:)`, `actionsBar(_:_:)`, `referencePoints(_:)`, `paintOrder`,
`MyceliumArchitectPalette.all`, `MyceliumArchitectMaterial`, `MyceliumArchitectTier.all`, `StableHash.sha256Hex`,
`ProcessMemory.footprint()`.
