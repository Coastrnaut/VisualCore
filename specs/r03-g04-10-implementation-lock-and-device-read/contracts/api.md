# Contract: R03-G04-10 public API

Exact member spelling may change at implementation where an earlier game's byte-identical manifest, probes, words or
identifiers need it; the behaviour below stands. Every new declaration carries `///` docs and enters the API
baseline (`docs/api/visualcore-public-api.txt`).

## VisualCoreExperience (pure; scenario parts under DEBUG or VISUALCORE_AUTOMATION, as the manifest types)

```swift
public enum SchemaOneExample {                                            // L1
    public static func migrationExample<Core: ExperienceCore>(experienceID: ExperienceID, payload: [String: Any],
                                                              seed: UInt64) -> MigrationExample?
}
extension ArchivedScenarioGame {                                          // L2 (defaults)
    public static func scenarios() -> [ScenarioSpec]
    public static func manifest(for id: ExperienceID) -> ScenarioManifest?
    public static func open(_ script: inout ScenarioScript<Core>, _ number: Int)
    public static func reach(_ script: inout ScenarioScript<Core>, _ number: Int)
    public static func watch(_ script: inout ScenarioScript<Core>, _ number: Int)
}
// new requirements of ArchivedScenarioGame (L2):
//     static func levelID(number: Int) -> String
//     static func keptActionCount(level number: Int) -> Int
extension ScenarioScript { public mutating func refuse(_ control: String, _ values: [Double]) }     // L2
public struct BackdropFrameProbes {                                       // L3
    public init(topLeft: String, bottomLeft: String, colorClass: String)
    public var probes: [String: String] { get }
}
public struct TierSnapshotCache<Key: Hashable, Value> {                   // L4
    public mutating func value(key: Key, tier: Int, make: () throws -> Value) rethrows -> Value
    public mutating func keepOnly(tier: Int)
    public private(set) var compileCount: Int
}
extension PuzzleCoreParts { /* outcomeText, probeValues, statusText, cluesIndex, refusalText (non-play codes) */ }
public enum PuzzleInputSource { case pointer, panel, keyboard }           // L5
public enum PuzzleHintKey { … }                                           // L5
extension GuideComfort { public init(settings: GuideSettings, reduceMotion: Bool, reduceFlashing: Bool,
                                     system: Bool) }                      // L5
public enum PuzzleSummaryText {                                           // L6
    public static func compose(prefix: String, levelID: String, watch: String?, readings: [String], moves: Int,
                               budget: Int, outcome: String, sentence: String?, tutorial: String?, hint: String?,
                               message: String?) -> String
}
```

## VisualCoreRendering

```swift
public struct WarmProgramSet {                                            // L7
    public mutating func warm(_ sources: [(name: String, source: () throws -> LitProgramSource)],
                              registry: ResourceRegistry) -> String?      // first failure, by name
    public mutating func release(_ registry: ResourceRegistry)
}
@MainActor public protocol LitFallbackReporting: AnyObject {              // L8
    var fallbackReason: String? { get }
    func releaseGPU()
}
@MainActor public final class LitEffectSlot<Lit: LitFallbackReporting> {  // L8
    public init(requiresLitFrame: Bool)
    // effect, drawnKey/drawnTier/drawnOrbit, litFrameDrawn; setup, resize, teardown, shed, probesAllowed
}
```

## VisualCoreUI

```swift
@MainActor @Observable public final class PuzzleStatusMirror { … }       // L9: summary, message, moves, outcome …
public struct PuzzlePanelScaffold<Rows: View>: View {                     // L10
    public init(mirror: PuzzleStatusMirror, identifier: @escaping (String) -> String, hasHint: Bool,
                tagsHostedViews: Bool, levelCount: Int, send: @escaping (String, [Double]) -> Void,
                hint: @escaping () -> Void, guide: HostedUIView, input: HostedUIView, levels: HostedUIView,
                @ViewBuilder rows: () -> Rows)
}
```

## scripts/test_scripts.py (L11)

`class RoundThreePackagingChecks` (mixin): `GAME`, `FOLDER`, `ROWS`, `SCENARIOS`; the package-manifest bodies
(pass, changed, missing, unlisted, release-check step) and the device-row bodies (pass, planted defects, covered
tasks, release-check step). The four game classes inherit it and keep their method names.

## Harmonic Archipelago (new)

```swift
// HarmonicArchipelagoScene
public enum HarmonicArchipelagoFrameProbes {      // backdrop-top-left, backdrop-bottom-left: "dark" (via L3)
    public static let probes: [String: String]
}
public enum HarmonicArchipelagoScenarios: ArchivedScenarioGame {   // Core == HarmonicArchipelagoExperienceCore
    public static func manifest(for id: ExperienceID) -> ScenarioManifest?
    public static func scenarios() -> [ScenarioSpec]
}
extension HarmonicArchipelagoExperienceCore {
    public static func schemaOneMigrationExample() -> MigrationExample?
}

// HarmonicArchipelagoExperience (iOS)
public enum HarmonicArchipelagoExperience {
    public static let id: ExperienceID
    @MainActor public static func make(id: ExperienceID, storage: ExperienceStorage, reduceMotion: Bool,
                                       reduceFlashing: Bool) -> any Experience
}
@MainActor public final class HarmonicArchipelagoPresenter: ExperiencePresenter { … }
```

`HarmonicArchipelagoLitDrawing` conforms to `LitFallbackReporting` (it already has `fallbackReason` and
`releaseGPU()`). No GLSL change; no change to the five pinned programs.
