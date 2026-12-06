# Contract: persistence (R03-G07-08)

These are proposals until built. The order is: the shared change (VisualCore), then Bessel Fountain. No earlier game
changes a line.

```swift
// VisualCoreExperience — PuzzleSave.swift (edit, research D1 L1)
public protocol PuzzleGame {
    // … unchanged requirements …
    /// The largest accepted payload in raw bytes, checked before parsing.
    static var maxSaveBytes: Int { get }
}
extension PuzzleGame {
    /// 65,536: every game that does not declare its own limit.
    public static var maxSaveBytes: Int { get }
}
extension PuzzleSave {
    public static var maxBytes: Int { get }                    // Game.maxSaveBytes (was the fixed 65,536)
}

// BesselFountainCore — BesselFountainSolutions.swift (new), BesselFountainPlay.swift (edit)
extension BesselFountainAction: TraceableAction             // step → move; commit(tick:) → .commit(control: "commit")
public typealias FountainKeptSolution = KeptSolution<BesselFountainAction>
public typealias FountainTrace = ActionTrace<BesselFountainAction>
public enum FountainSolutions {
    public static func verifies(_ solution: FountainKeptSolution, level: BesselFountainLevel) -> Bool
    public static func reconcile(_ kept: [FountainKeptSolution], catalog: FountainCurriculum)
        -> (kept: [FountainKeptSolution], dropped: Int)
}
extension BesselFountainPlay {
    public static func restoreCheck(level: BesselFountainLevel, state: BesselFountainState)
        -> PlayRestoreCheck                                     // research D3
    public init?(level: BesselFountainLevel, restoring state: BesselFountainState)
}
extension FountainStatus {
    public init?(canonicalText: String)                         // exact inverse of canonicalText; nil otherwise
}

// BesselFountainScene — BesselFountainSave.swift, BesselFountainExperienceCore.swift (new)
public enum FountainCodes: PuzzleCodePrefix { public static var codePrefix: String }     // "r03-g07"
public typealias FountainSaveRefusal = PuzzleSaveRefusal<FountainCodes>
enum FountainCatalogCache { static func catalog() throws(FountainCurriculumError) -> FountainCurriculum
                            static func level(_ id: String, in catalog: FountainCurriculum) -> BesselFountainLevel? }
public enum BesselFountainGame: PuzzleSessionGame {         // play keys aided, lastTick, movesSpent, setting, status
    public static var maxSaveBytes: Int { get }                // 131,072 (research D8)
    …
}
public typealias BesselFountainSave = PuzzleSave<BesselFountainGame>
public typealias FountainWatching = PuzzleWatching<BesselFountainAction, BesselFountainPlay>
public struct BesselFountainExperienceCore: PuzzleExperienceCore {
    public static let digestDomain: String                     // "r03-g07.bessel-fountain.v2"
    public static let schemaVersion: Int                       // 2
    public static let levelNumbers: ClosedRange<Int>           // 1…100
    public static let slotRange: ClosedRange<Int>              // 0…3
    public static let dialRange: ClosedRange<Int>              // 0…1 (0 mode, 1 level)
    public static let directionRange: ClosedRange<Int>         // -1…1 (0 refused by the play: badDirection)
    public static let actionIDs: [String]                      // the 12 ids in declaration order (research D6)
    public static let displayName: String                      // "Bessel Fountain"
    public static let firstLevelID: String                     // "bf-001"
    public static var qualityTiers: Int { get }                // 4, the R03-G07-05 look table
    public private(set) var qualityTier: Int
}
```
