# Contract: R03-G03-10 public API

## VisualCoreExperience (new, `ArchivedScenarioBuilder.swift`; compiled under DEBUG or VISUALCORE_AUTOMATION, as the
## manifest types)

```swift
public protocol ArchivedScenarioGame {
    associatedtype Core: ExperienceCore
    static var experienceID: String { get }
    static var manifestSeed: UInt64 { get }
    static var manifestRound: Int { get }
    static var playthroughLevels: [Int] { get }
    static var idleSteps: Int { get }
    static var reentryCycles: Int { get }
    static var plan: ArchivedScenarioPlan? { get }
    static var frameProbes: [String: String] { get }
    static var solvedCode: String { get }
    typealias Command = (control: String, values: [Double])
    static func nudge(_ script: ScenarioScript<Core>) -> Command
    static func nudgeBack(_ script: ScenarioScript<Core>) -> Command
    static func accessibilityPrelude(_ script: ScenarioScript<Core>) -> [Command]
    static func zeroTickInjections(_ script: ScenarioScript<Core>) -> [Command]
    static func nanInjections(_ script: ScenarioScript<Core>) -> [Command]
    static func negativeInjections(_ script: ScenarioScript<Core>) -> [Command]
    static func excessInjections(_ script: ScenarioScript<Core>) -> [Command]
    static func opening(id: ExperienceID) -> ScenarioScript<Core>?
    static func open(_ script: inout ScenarioScript<Core>, _ number: Int)
    static func win(_ script: inout ScenarioScript<Core>, _ number: Int, firstSteps: Int, gap: Int)
    static func reach(_ script: inout ScenarioScript<Core>, _ number: Int)
    static func playInput(_ script: inout ScenarioScript<Core>)
    static func playRejections(_ script: inout ScenarioScript<Core>)
    static func fail(_ script: inout ScenarioScript<Core>)
    static func watch(_ script: inout ScenarioScript<Core>, _ number: Int)
    static func sweep(_ script: inout ScenarioScript<Core>, firstSteps: Int)
    static func setToTarget(_ script: inout ScenarioScript<Core>, _ number: Int)
}

public enum ArchivedScenarioBuilder<Game: ArchivedScenarioGame> {
    public static func manifest(for id: ExperienceID) -> ScenarioManifest?
    public static func scenarios() -> [ScenarioSpec]
    public static func standardScenarios(id: ExperienceID, initial: String) -> [ScenarioSpec]?
    public static func acceptanceScenario(row: Int, id: ExperienceID, initial: String) -> ScenarioSpec?
    public static func faultScenario(number: Int, id: ExperienceID, initial: String) -> ScenarioSpec?
}
```

Fail-closed: every function returns nil (or an empty list) instead of a manifest with a broken expectation. The
exact member spelling may change at implementation if the earlier games' byte-identical manifests need it; the
behaviour above stands.

## Harmonic Helix and Ripple Clockwork (adoption)

`HarmonicHelixScenarios` and `RippleClockworkScenarios` conform to `ArchivedScenarioGame`; their existing public
members (`manifest(for:)`, `scenarios()`, the plan forwards, the frame probes) stay with the same signatures and
results.

## Prism Symphony (new)

```swift
// PrismSymphonyScene
public enum PrismSymphonyFrameProbes {        // backdrop-top-left, backdrop-bottom-left: "dark"
    public static let topLeft: String
    public static let bottomLeft: String
    public static let backdropClass: String
    public static let probes: [String: String]
}
public enum PrismSymphonyScenarios: ArchivedScenarioGame {   // Core == PrismSymphonyExperienceCore
    public static func manifest(for id: ExperienceID) -> ScenarioManifest?
    public static func scenarios() -> [ScenarioSpec]
}
extension PrismSymphonyExperienceCore {
    public static func schemaOneMigrationExample() -> MigrationExample?
}

// PrismSymphonyExperience (iOS)
public enum PrismSymphonyExperience {
    public static let id: ExperienceID
    @MainActor public static func make(id: ExperienceID, storage: ExperienceStorage, reduceMotion: Bool,
                                       reduceFlashing: Bool) -> any Experience
}
@MainActor public final class PrismSymphonyPresenter: ExperiencePresenter { … }
```

No GLSL change; no change to the five pinned programs.
