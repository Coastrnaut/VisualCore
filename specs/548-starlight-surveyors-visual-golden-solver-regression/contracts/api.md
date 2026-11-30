# API contract: R02-G25-08 (StarlightSurveyorsCore additions, DEBUG or VISUALCORE_AUTOMATION only)

```swift
public enum StarlightSurveyorsGolden {
    public struct Frame: Sendable, Equatable { public let name: String; public let level: Int; public let tier: Int
        public let time: Double; public let actions: [StarlightSurveyorsAction]  // commit never included
        public let commits: Bool; public let crystalFraction: Double }         // commits: the commit follows
    public static let width = 1_152, height = 768, schema = 1, quantum = 8
    public static let levels: [Int] = [1, 21, 41, 61, 81], time = 0.0, failedLevel = 1
    public static let writeSwitch = "STARLIGHT_SURVEYORS_WRITE_GOLDEN"
    public static var heroLevel: Int { get }      // StarlightSurveyorsExperienceCore.levelNumber(forSeed: manifestSeed)
    public static var colourNames: [String] { get }                         // the 26 names of the palette, in order
    public static var frames: [Frame] { get }                               // 17, fixed order
    public static func snapshot(_ frame: Frame) throws -> StarlightSurveyorsSceneSnapshot  // default presentation
    public static func description(_ frame: Frame) throws -> Data            // JSON, sorted keys
    public static func digest(_ frame: Frame) throws -> String               // SHA-256 hex of the description
    public static func manifest() throws -> Data   // {"schema":1,"frames":{name: {"description":…, "digest":…}}}
    public static func writeIfRequested(to file: URL,
        environment: [String: String] = ProcessInfo.processInfo.environment) throws -> Bool   // false without switch
    public static func compare(_ frame: Frame, pinned: Data) throws -> String?   // nil when equal or within one quantum
}
// StarlightSurveyorsInstrumentScene (experience, internal): var liveObjectCount: Int — GPU objects held; 0 after
// release(); var fallbackReason: String? (both exist since feature 543; used unchanged).
// StarlightSurveyorsPresenter (experience, internal): let scene, teardown(_:), shedCaches(), var fallbackReason
// (exist; used unchanged).
```

A level frame's `actions` are `StarlightSurveyorsScenarios.certifiedActions(level)` without its last element (the final
lock), `commits` false, crystal fraction 0; the hero's are `certifiedActions(heroLevel)`, `commits` true, crystal
fraction 1; the failed frame's are empty, `commits` true, crystal fraction 0. `snapshot(_:)` builds
`StarlightSurveyorsSceneSnapshot(play:crystalFraction:levelNumber:time:)` from `freshPlay(of:)` after the actions
(each through `apply(_:expecting:)`) and the commit when `commits`; a level outside the catalog throws.

`compare` returns a message naming the frame and the first differing value (a position outside one 1/8-pixel quantum,
or any differing count, value, colour or material), or names a pinned digest that is not the digest of its pinned
description.

No other source changes: the broken count reads the internal `StarlightSurveyorsSceneGeometry.Layout`,
`instrumentPieces(_:)` and `spritePieces(_:)` of the same module, unchanged.

Existing names used unchanged: `StarlightSurveyorsSolver.solve(_:maxDepth:)`, `.workBound`, `.actions(_:)`,
`StarlightSurveyorsSolution` (`moves`, `actions`, `work`, `countsByDepth`, `posesSettled`, `passing`,
`nearestMissLoss`, `nearestMiss`, `nearestMissFailure`, `length`; its public initialiser for the plan alteration),
`StarlightSurveyorsBandProfile.band(_:)` (`plan`), `StarlightSurveyorsProgress.band(of:)`, `StarlightSurveyorsWitness`
(`number`, `level`, `actions`, `digests`, `fingerprints`, `report`, `counterexample`, `difficulty`, `skipped`,
`digest(_:)`), `StarlightSurveyorsCounterexample` (`depth`, `states`, `countsByDepth`, `nearestMiss`, `moves`,
`failure`), `StarlightSurveyorsWitnessReport(report:)` and `StarlightSurveyorsDifficulty` (`work`, `countsByDepth`,
`posesSettled`, `passing`) of `Core/Content/`, `StarlightSurveyorsLevel` (initialiser, `fingerprint`, `stars`,
`lenses`, `near`, `zooms`, `zoom`, `start`, `turnable`, `checkpoints`, `budget`, `tutorial`),
`StarlightSurveyorsStar`, `StarlightSurveyorsLens`, `StarlightSurveyorsPair`, `StarlightSurveyorsPose`,
`StarlightSurveyorsAxis`, `StarlightSurveyorsPuzzle` (`moves(in:)`, `initialState`, `Position`),
`StarlightSurveyorsPlay` (`handle`, `apply(_:expecting:)`, `fingerprint`, `pose`, `locks`, `actionsSpent`,
`actionsLeft`, `report`, `failure`, `stage`), `StarlightSurveyorsFailure`,
`StarlightSurveyorsExperienceCore.generated(number:)`, `level(number:)`, `freshPlay(of:)`, `levelNumber(forSeed:)`,
`StarlightSurveyorsScenarios.certifiedActions(_:)`,
`heroEntries`, `commitFailsEntries`, `manifestSeed`, `seed(forLevel:)`,
`StarlightSurveyorsSceneSnapshot(play:crystalFraction:levelNumber:time:)` (`drawnPairs`, `ghostPairs`,
`isHeld(lens:)`, `isCommitted`, `isWon`), `StarlightSurveyorsSceneGeometry.camera(aspect:)`, `project(_:camera:)`,
`referencePoints(_:)`, `paintOrder(_:)`, `StarlightSurveyorsElement.Kind`, `StarlightSurveyorsReferencePoint.Kind`,
`StarlightSurveyorsPalette.all` and `StarlightSurveyorsMaterial` (both internal), `StarlightSurveyorsTier.all`,
`StableHash.sha256Hex`, `ProcessMemory.footprint()`.
