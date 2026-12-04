# Contract: persistence (R03-G03-08)

These are proposals until built. The order is: the shared additions (VisualCore), Prism Symphony, then the Ripple and
Helix adoption.

```swift
// VisualCoreExperience — PuzzleSaveParts.swift (new)
public enum PuzzleSaveParts {
    /// Size check before parsing, a JSON object with exactly `keys`: tooLarge, damaged.
    public static func object<G: PuzzleCodePrefix>(_ data: Data, maxBytes: Int, keys: Set<String>)
        throws(PuzzleSaveRefusal<G>) -> [String: Any]
    public static func keptList<A: TraceableAction>(_ kept: [KeptSolution<A>]) -> [Any]   // [{actions, level, moves}]
    public static func keptEntries<A: TraceableAction, G: PuzzleCodePrefix>(_ value: Any?)
        throws(PuzzleSaveRefusal<G>) -> [KeptSolution<A>]                                 // damaged on shape
    public static func screenKept<A: TraceableAction, G: PuzzleCodePrefix>(
        _ entries: [KeptSolution<A>], strict: Bool, isValid: (KeptSolution<A>) -> Bool,
        verifies: (KeptSolution<A>) -> Bool,
        reconcile: ([KeptSolution<A>]) -> (kept: [KeptSolution<A>], dropped: Int))
        throws(PuzzleSaveRefusal<G>) -> (kept: [KeptSolution<A>], dropped: Int)          // Ripple's error order
    public static func integers(_ value: Any?) -> [Int]?                                  // StrictJSON.integer each
    public static func actionText<A: Encodable>(_ action: A) -> String  // [.sortedKeys, .withoutEscapingSlashes]
    public static func settings<G: PuzzleCodePrefix>(_ value: Any?) throws(PuzzleSaveRefusal<G>) -> GuideSettings
}
extension DigestBuilder {
    /// Count, then per solution: level, moves, action count, each action's `actionText`.
    public mutating func addKept<A: TraceableAction>(_ kept: [KeptSolution<A>])
}

// VisualCoreSimulation — KeptSolutions.swift (addition) and PuzzleWatching.swift (new)
extension KeptSolutions {
    /// Keeps `new` when `keeps(new, over: old)`; the list stays sorted by level id. Returns whether it was kept.
    @discardableResult public static func merge<A>(_ new: KeptSolution<A>, into kept: inout [KeptSolution<A>]) -> Bool
}
public struct PuzzleWatching<Action: TraceableAction, Play: Sendable>: Sendable {
    public var watch: SolutionWatch<Action>; public var play: Play
    public init(watch: SolutionWatch<Action>, play: Play)
    public var level: String { get }; public var index: Int { get }; public var count: Int { get }
}

// PrismSymphonyCore — PrismSymphonySolutions.swift (new), PrismSymphonyPlay.swift (edit)
extension PrismSymphonyAction: TraceableAction
public typealias PrismKeptSolution = KeptSolution<PrismSymphonyAction>
public typealias PrismTrace = ActionTrace<PrismSymphonyAction>
public enum PrismSolutions {
    public static func verifies(_ solution: PrismKeptSolution, level: PrismSymphonyLevel) -> Bool
    public static func reconcile(_ kept: [PrismKeptSolution], catalog: PrismCurriculum)
        -> (kept: [PrismKeptSolution], dropped: Int)
}
extension PrismSymphonyPlay {
    public init?(level: PrismSymphonyLevel, restoring state: PrismSymphonyState)   // research D3
    public static func restoreCheck(level: PrismSymphonyLevel, state: PrismSymphonyState) -> PrismRestoreCheck
}
public enum PrismRestoreCheck: Sendable, Equatable { case valid, invalidPlay, statusMismatch }
extension PrismStatus {
    public var canonicalText: String { get }              // the internal `text`, made public
    public init?(canonicalText: String)                   // exact inverse; nil for anything else
}

// PrismSymphonyScene — PrismSymphonySave.swift, PrismSymphonyExperienceCore.swift (new)
public enum PrismCodes: PuzzleCodePrefix { public static var codePrefix: String }   // "r03-g03"
public typealias PrismSaveRefusal = PuzzleSaveRefusal<PrismCodes>
public struct PrismSymphonySave: Sendable, Equatable {
    public static let schema: Int                         // 2
    public static let maxBytes: Int                       // 65_536
    public let level: String; public let play: PrismSymphonyState; public let aided: Bool
    public let progress: PrismProgress; public let kept: [PrismKeptSolution]; public let settings: GuideSettings
    public func encoded() -> Data
    public static func decode(_ data: Data, catalog: PrismCurriculum) throws(PrismSaveRefusal) -> PrismSymphonySave
    public static func decodeReconciling(_ data: Data, catalog: PrismCurriculum)
        throws(PrismSaveRefusal) -> (save: PrismSymphonySave, dropped: Int)
    public static func migrateOneToTwo(_ object: [String: Any]) throws -> [String: Any]
}
public typealias PrismWatching = PuzzleWatching<PrismSymphonyAction, PrismSymphonyPlay>
public struct PrismSymphonyExperienceCore: ExperienceCore {
    public static let digestDomain: String               // "r03-g03.prism-symphony.v2"
    public static var migrations: MigrationChain          // currentVersion 2, step 1
    public static var controls: [ExperienceControl]       // research D6 (13)
    public var save: PrismSymphonySave { get }; public var hintLevel: Int { get }; public var aided: Bool { get }
    public var watchPosition: (step: Int, count: Int)? { get }; public var watchText: String? { get }
    public var dropped: Int { get }
}
```

Adoption (research D1):

- Ripple: `RippleClockworkSave` calls `PuzzleSaveParts` for the top object, the kept list and entries, the
  screening, the integers, the action text and the settings. `ClockWatching` becomes
  `PuzzleWatching<RippleClockworkAction, RippleClockworkPlay>`, and the digest's kept tail calls `addKept`. Every
  Ripple byte, digest and code stays the same.
- Helix: `keptEntries`, `actionText`, `settings`, `addKept` and `merge` only. Its progress embedding and its
  whole-number limit stay its own.
