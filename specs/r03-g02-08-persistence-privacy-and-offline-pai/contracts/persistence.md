# Contract: persistence (R03-G02-08)

Proposals until built. Shared pieces first (VisualCore), then Ripple Clockwork, then the Helix adoption.

```swift
// VisualCoreSimulation — KeptSolutions.swift
public enum TraceKind: Sendable, Equatable { case move, undo, redo, restart, commit }
public protocol TraceableAction: Sendable, Equatable, Codable {
    var traceKind: TraceKind { get }
    func renumbered(tick: Int) -> Self                  // the same action at another tick
    static func commit(tick: Int) -> Self
}
public struct KeptSolution<Action: TraceableAction>: Sendable, Equatable, Codable {
    public let level: String; public let actions: [Action]; public let moves: Int
    public init(level: String, actions: [Action], moves: Int)
}
public struct ActionTrace<Action: TraceableAction>: Sendable, Equatable {
    public init()
    public mutating func record(_ action: Action)       // accepted actions only
    public func solution(level: String, movesSpent: Int) -> KeptSolution<Action>?   // the caller checks "solved"
}
public enum KeptSolutions {
    public static let maxActions: Int                    // 64
    public static func keeps<A>(_ new: KeptSolution<A>, over old: KeptSolution<A>?) -> Bool
    public static func reconcile<A>(_ kept: [KeptSolution<A>], verifies: (KeptSolution<A>) -> Bool)
        -> (kept: [KeptSolution<A>], dropped: Int)
}
public struct SolutionWatch<Action: TraceableAction>: Sendable, Equatable {
    public init(solution: KeptSolution<Action>)
    public let solution: KeptSolution<Action>; public private(set) var index: Int
    public var count: Int { get }; public var next: Action? { get }
    public func advanced() -> SolutionWatch<Action>?    // nil past the end
    public var text: String { get }                      // "Step index of count"
    public static func text(step: Int, count: Int) -> String
}

// VisualCorePersistence — StrictJSON.swift
public enum StrictJSON {
    public static func parseObject(_ data: Data, maxBytes: Int) -> Result<[String: Any], StrictJSONFailure>
    public static func integer(_ value: Any?) -> Int?; public static func boolean(_ value: Any?) -> Bool?
    public static func object(_ value: Any?, keys: Set<String>) -> [String: Any]?
    public static func canonical(_ object: Any) -> Data  // JSONSerialization, sorted keys, no whitespace
}
public enum StrictJSONFailure: Error, Sendable, Equatable { case tooLarge, notObject }

// VisualCoreExperience — PuzzleSaveForm.swift
public protocol PuzzleCodePrefix { static var codePrefix: String { get } }   // "r03-g02"
public enum PuzzleSaveRefusal<Game: PuzzleCodePrefix>: Error, Sendable, Equatable {
    case damaged, tooLarge, unknownLevel(String), lockedLevel(String), invalidPlay, statusMismatch,
         badSolution(String), badSettings
    public var code: String { get }                      // "<prefix>.save.<case>"
}
public enum PuzzleRuleCode<Game: PuzzleCodePrefix> {
    public static var locked: String; noSolution; watchEnd; watching; notWhole
    public static func play(_ reason: String) -> String
}
extension GuideSettings {
    public var jsonObject: [String: Any] { get }         // {"clues": "system"|"on"|"off", "tutorial": Bool}
    public static func decode(jsonObject: Any?) -> Result<GuideSettings, GuideSettingsFormError>
}
public enum GuideSettingsFormError: Error, Sendable, Equatable { case shape, value }   // damaged, badSettings

// VisualCoreTestSupport — SourcePrivacyAudit.swift
public enum SourcePrivacyAudit {
    public static let forbiddenImports: [String]; public static let forbiddenTokens: [String]
    public static func findings(source: String) -> [String]
    public static func scan(directory: URL) throws -> [(file: String, findings: [String])]
}

// RippleClockworkCore
public enum ClockCodes: PuzzleCodePrefix { public static var codePrefix: String }   // "r03-g02" (Scene, see D1)
extension RippleClockworkAction: TraceableAction
public typealias ClockKeptSolution = KeptSolution<RippleClockworkAction>
public typealias ClockTrace = ActionTrace<RippleClockworkAction>
public enum ClockSolutions { public static func verifies(_ s: ClockKeptSolution, level: RippleClockworkLevel) -> Bool
    public static func reconcile(_ kept: [ClockKeptSolution], catalog: ClockCurriculum)
        -> (kept: [ClockKeptSolution], dropped: Int) }
extension RippleClockworkPlay { public init?(level: RippleClockworkLevel, restoring state: RippleClockworkState) }

// RippleClockworkScene
public struct RippleClockworkSave: Sendable, Equatable {
    public static let schema: Int                        // 2
    public static let maxBytes: Int                      // 65_536
    public let level: String; public let play: RippleClockworkState; public let aided: Bool
    public let progress: ClockProgress; public let kept: [ClockKeptSolution]; public let settings: GuideSettings
    public func encoded() -> Data
    public static func decode(_ data: Data, catalog: ClockCurriculum) throws(ClockSaveRefusal) -> RippleClockworkSave
    public static func decodeReconciling(_ data: Data, catalog: ClockCurriculum)
        throws(ClockSaveRefusal) -> (save: RippleClockworkSave, dropped: Int)
    public static func migrateOneToTwo(_ object: [String: Any]) throws -> [String: Any]
}
public typealias ClockSaveRefusal = PuzzleSaveRefusal<ClockCodes>
public struct RippleClockworkExperienceCore: ExperienceCore {
    public static let digestDomain: String              // "r03-g02.ripple-clockwork.v2"
    public static var migrations: MigrationChain         // currentVersion 2, step 1
    public static var controls: [ExperienceControl]      // research D7 (14)
    public var save: RippleClockworkSave { get }; public var hintLevel: Int { get }; public var aided: Bool { get }
    public var watchPosition: (step: Int, count: Int)? { get }; public var watchText: String? { get }
    public var dropped: Int { get }
}
```

`ClockCodes` lives where the first user needs it: `PuzzleCodePrefix` is in VisualCoreExperience, so `ClockCodes` is a
Scene type (the Core does not depend on VisualCoreExperience); the Core's `ClockSolutions` needs no code.

Helix adoption (research D3): `HelixKeptSolution`, `HelixTraceRecorder` (constrained extension keeps
`record(_:accepted:)` and `solution(level:solved:)`), `HelixSolutions` forwards, `HelixSaveRefusal =
PuzzleSaveRefusal<HelixCodes>` ("r03-g01"), `HarmonicHelixExperienceRule` codes from `PuzzleRuleCode<HelixCodes>`,
`HelixPrivacyAudit` forwards to `SourcePrivacyAudit`. Every Helix string, byte and digest stays the same.
