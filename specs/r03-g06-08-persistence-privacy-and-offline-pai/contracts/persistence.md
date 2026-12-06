# Contract: persistence (R03-G06-08)

These are proposals until built. The order is: the shared addition (VisualCore), Gradient Locksmith, then the
adoption by the five earlier round-three games.

```swift
// VisualCoreSimulation — BundledCatalogCache.swift (new, research D1 L1)
public struct BundledCatalogCache<Catalog: Sendable, Failure: Error>: Sendable {
    /// Runs `load` once, now, and keeps its catalog or its typed failure.
    public init(load: () throws(Failure) -> Catalog)
    /// The loaded catalog, or the same failure on every call.
    public func catalog() throws(Failure) -> Catalog
    /// The level of the first entry of `entries` whose level has id `id`, or nil. O(entries).
    public static func level<Entry, Level>(_ id: String, in entries: [Entry], level: (Entry) -> Level,
                                           id levelID: (Level) -> String) -> Level?
}

// GradientLocksmithCore — GradientLocksmithSolutions.swift (new), GradientLocksmithPlay.swift (edit)
extension GradientLocksmithAction: TraceableAction          // turn → move; commit(tick:) → .commit(control: "commit")
public typealias LockKeptSolution = KeptSolution<GradientLocksmithAction>
public typealias LockTrace = ActionTrace<GradientLocksmithAction>
public enum LockSolutions {
    public static func verifies(_ solution: LockKeptSolution, level: GradientLocksmithLevel) -> Bool
    public static func reconcile(_ kept: [LockKeptSolution], catalog: LockCurriculum)
        -> (kept: [LockKeptSolution], dropped: Int)
}
extension GradientLocksmithPlay {
    public static func restoreCheck(level: GradientLocksmithLevel, state: GradientLocksmithState)
        -> PlayRestoreCheck                                     // research D3
    public init?(level: GradientLocksmithLevel, restoring state: GradientLocksmithState)
}
extension LockStatus {
    public var canonicalText: String { get }                    // made public (was internal); unchanged text
    public init?(canonicalText: String)                         // exact inverse; nil otherwise
}

// GradientLocksmithScene — GradientLocksmithSave.swift, GradientLocksmithExperienceCore.swift (new)
public enum LockCodes: PuzzleCodePrefix { public static var codePrefix: String }          // "r03-g06"
public typealias LockSaveRefusal = PuzzleSaveRefusal<LockCodes>
enum LockCatalogCache { static func catalog() throws(LockCurriculumError) -> LockCurriculum
                        static func level(_ id: String, in catalog: LockCurriculum) -> GradientLocksmithLevel? }
public enum GradientLocksmithGame: PuzzleSessionGame { … }    // play keys aided, lastTick, movesSpent, offsets,
                                                                // status
public typealias GradientLocksmithSave = PuzzleSave<GradientLocksmithGame>
public typealias LockWatching = PuzzleWatching<GradientLocksmithAction, GradientLocksmithPlay>
public struct GradientLocksmithExperienceCore: PuzzleExperienceCore {
    public static let digestDomain: String                     // "r03-g06.gradient-locksmith.v2"
    public static let schemaVersion: Int                       // 2
    public static let levelNumbers: ClosedRange<Int>           // 1…100
    public static let wheelRange: ClosedRange<Int>             // 0…5
    public static let directionRange: ClosedRange<Int>         // -1…1 (0 refused by the play: badDirection)
    public static let actionIDs: [String]                      // the 13 ids in declaration order (research D6)
    public static let displayName: String                      // "Gradient Locksmith"
    public static let firstLevelID: String                     // "gl-001"
    public static var qualityTiers: Int { get }                // 4, the R03-G06-05 look table
    public private(set) var qualityTier: Int
}
```

Adoption (research D1): Harmonic Helix, Ripple Clockwork, Prism Symphony, Harmonic Archipelago and Color Alchemy
Spires keep their internal `<Game>CatalogCache` enums and members; the stored `Result` becomes a
`BundledCatalogCache`, `catalog()` returns `try loaded.catalog()`, and `level(_:in:)` calls
`BundledCatalogCache.level(_:in:level:id:)` over `catalog.entries`. Every byte, digest, code, control list and public
name stays the same.
