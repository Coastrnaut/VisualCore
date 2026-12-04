# Contract: persistence (R03-G04-08)

These are proposals until built. The order is: the shared additions (VisualCore), Harmonic Archipelago, then the
Prism, Ripple and Helix adoption.

```swift
// VisualCoreExperience — PuzzleSaveParts.swift (additions)
extension PuzzleSaveParts {
    /// The object parsed from `progress.encoded()` ([:] if that ever failed).
    public static func progressObject<R: LevelProgressRules>(_ progress: LevelProgress<R>) -> [String: Any]
    /// `value` as a progress: an object, `StrictJSON.canonical`, `LevelProgress<R>.decode`; damaged otherwise.
    public static func progressValue<R: LevelProgressRules, G: PuzzleCodePrefix>(_ value: Any?, codes: G.Type)
        throws(PuzzleSaveRefusal<G>) -> LevelProgress<R>
    /// Solved in `progress`, `known(level)`, 1 … KeptSolutions.maxActions actions, moves ≥ 0.
    public static func keptIsValid<A: TraceableAction, R: LevelProgressRules>(
        _ solution: KeptSolution<A>, progress: LevelProgress<R>, known: (String) -> Bool) -> Bool
}

// VisualCoreExperience — PuzzleCoreParts.swift (new)
public enum PuzzleCoreParts {
    public static let wholeLimit: Double                    // 2_147_483_648
    public static func whole(_ value: Double) -> Int?        // finite, |v| ≤ wholeLimit, v == v.rounded()
    public static func refuse(_ code: String) -> ActionResult // .rejected(.rule(code:))
    public static let solvedCode: String                    // "level-solved"
    public static let failedCode: String                    // "level-failed"
    /// play.undo, play.redo, play.restart, play.commit, level.open [levels], hint.next (when `hints`),
    /// watch.start [levels], watch.step, watch.stop, settings.tutorial [0…1], settings.clues [0…2].
    public static func tailControls(levelNumbers: ClosedRange<Int>, hints: Bool) -> [ExperienceControl]
    /// settings.tutorial (1 on) and settings.clues (0 system, 1 on, 2 off); false for any other control.
    @discardableResult
    public static func applyGuideSetting(control: String, value: Int, to settings: inout GuideSettings) -> Bool
}

// HarmonicArchipelagoCore — HarmonicArchipelagoSolutions.swift (new), HarmonicArchipelagoPlay.swift (edit)
extension HarmonicArchipelagoAction: TraceableAction
public typealias ArchipelagoKeptSolution = KeptSolution<HarmonicArchipelagoAction>
public typealias ArchipelagoTrace = ActionTrace<HarmonicArchipelagoAction>
public enum ArchipelagoSolutions {
    public static func verifies(_ solution: ArchipelagoKeptSolution, level: HarmonicArchipelagoLevel) -> Bool
    public static func reconcile(_ kept: [ArchipelagoKeptSolution], catalog: ArchipelagoCurriculum)
        -> (kept: [ArchipelagoKeptSolution], dropped: Int)
}
public enum ArchipelagoRestoreCheck: Sendable, Equatable { case valid, invalidPlay, statusMismatch }
extension HarmonicArchipelagoPlay {
    public static func restoreCheck(level: HarmonicArchipelagoLevel, state: HarmonicArchipelagoState)
        -> ArchipelagoRestoreCheck                                                       // research D3
    public init?(level: HarmonicArchipelagoLevel, restoring state: HarmonicArchipelagoState)
}
extension ArchipelagoStatus {
    public init?(canonicalText: String)                      // exact inverse of canonicalText; nil otherwise
}

// HarmonicArchipelagoScene — HarmonicArchipelagoSave.swift, HarmonicArchipelagoExperienceCore.swift (new)
public enum ArchipelagoCodes: PuzzleCodePrefix { public static var codePrefix: String }   // "r03-g04"
public typealias ArchipelagoSaveRefusal = PuzzleSaveRefusal<ArchipelagoCodes>
public struct HarmonicArchipelagoSave: Sendable, Equatable {
    public static let schema: Int                            // 2
    public static let maxBytes: Int                          // 65_536
    public static let keys: Set<String>                      // kept, level, play, progress, settings
    public let level: String; public let play: HarmonicArchipelagoState; public let aided: Bool
    public let progress: ArchipelagoProgress; public let kept: [ArchipelagoKeptSolution]
    public let settings: GuideSettings
    public init(level:play:aided:progress:kept:settings:)    // kept sorted by level id
    public func encoded() -> Data
    public static func decode(_ data: Data, catalog: ArchipelagoCurriculum)
        throws(ArchipelagoSaveRefusal) -> HarmonicArchipelagoSave
    public static func decodeReconciling(_ data: Data, catalog: ArchipelagoCurriculum)
        throws(ArchipelagoSaveRefusal) -> (save: HarmonicArchipelagoSave, dropped: Int)
    public static func migrateOneToTwo(_ object: [String: Any]) throws -> [String: Any]
}
public typealias ArchipelagoWatching = PuzzleWatching<HarmonicArchipelagoAction, HarmonicArchipelagoPlay>
public struct HarmonicArchipelagoExperienceCore: ExperienceCore {
    public static let digestDomain: String                  // "r03-g04.harmonic-archipelago.v2"
    public static let schemaVersion: Int                    // 2
    public static var migrations: MigrationChain             // currentVersion 2, step 1
    public static var controls: [ExperienceControl]          // research D6 (15)
    public static let actionIDs: [String]                    // the 15 ids in declaration order
    public static var qualityTiers: Int { get }              // 4, the R03-G04-05 look table
    public var save: HarmonicArchipelagoSave { get }; public var playState: HarmonicArchipelagoState { get }
    public var hintLevel: Int { get }; public var aided: Bool { get }; public var dropped: Int { get }
    public var watchPosition: (step: Int, count: Int)? { get }; public var watchText: String? { get }
    public func keptSolution(level id: String) -> ArchipelagoKeptSolution?
}
```

Adoption (research D1):

- Prism and Ripple: `progressObject`, `progressValue`, `isValid`, `whole`, `refuse`, the outcome codes, the control
  tail and the guide-setting switch call the shared pieces; their public `wholeLimit`, `solvedCode` and `failedCode`
  stay as aliases. Every byte, digest, code and control list stays the same.
- Helix: `progressObject`, `refuse`, the outcome codes, `tailControls(…, hints: false)` and `applyGuideSetting`
  only. Its whole-number limit, its progress value (sorted keys only) and its kept check stay its own.
