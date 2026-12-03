# Contract: persistence (R03-G01-08)

Proposals until built.

```swift
// Core
public struct HelixKeptSolution: Sendable, Equatable, Codable {
    public let level: String; public let actions: [HarmonicHelixAction]; public let moves: Int
}
public struct HelixTraceRecorder: Sendable, Equatable {           // D5
    public init()
    public mutating func record(_ action: HarmonicHelixAction, accepted state: HarmonicHelixState)
    public func solution(level: String, solved state: HarmonicHelixState) -> HelixKeptSolution?
}
public enum HelixSolutions {
    public static let maxActions: Int                              // 64
    public static func keeps(_ new: HelixKeptSolution, over old: HelixKeptSolution?) -> Bool
    public static func verifies(_ solution: HelixKeptSolution, level: HarmonicHelixLevel) -> Bool
    public static func reconcile(_ kept: [HelixKeptSolution], catalog: HelixCurriculum)
        -> (kept: [HelixKeptSolution], dropped: Int)
}
extension HarmonicHelixPlay { public init?(level: HarmonicHelixLevel, restoring state: HarmonicHelixState) }
public enum HelixPrivacyAudit {
    public static let forbiddenImports: [String]; public static let forbiddenTokens: [String]
    public static func findings(source: String) -> [String]
}

// Scene
public struct HelixSave: Sendable, Equatable {
    public static let schema: Int                                 // 2
    public static let maxBytes: Int                               // 65_536
    public let level: String; public let play: HarmonicHelixState; public let progress: HelixProgress
    public let kept: [HelixKeptSolution]; public let settings: HelixGuideSettings
    public func encoded() -> Data
    public static func decode(_ data: Data, catalog: HelixCurriculum) throws(HelixSaveRefusal) -> HelixSave
    public static func migrateOneToTwo(_ object: [String: Any]) throws -> [String: Any]
}
public enum HelixSaveRefusal: Error, Sendable, Equatable { … ; public var code: String }

public struct HarmonicHelixExperienceCore: ExperienceCore {
    public static let digestDomain: String                        // "r03-g01.harmonic-helix.v2"
    public static var migrations: MigrationChain                  // currentVersion 2, step 1
    public static var controls: [ExperienceControl]               // D6
    public var save: HelixSave { get }; public var watchPosition: (step: Int, count: Int)? { get }
    public var dropped: Int { get }
}
```
