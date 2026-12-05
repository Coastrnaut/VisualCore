# Contract: API (R03-G05-10)

Proposals until built. R03-G04-10's shared pieces (L1 `SchemaOneExample`, L2 the `ArchivedScenarioGame` defaults and
`ScenarioScript.refuse`, L3 `BackdropFrameProbes`, L4 `TierSnapshotCache`, L5 the `PuzzleCoreParts` helpers, L6
`PuzzleSummaryText`, L7 `WarmProgramSet`, L8 `LitEffectSlot` and `LitFallbackReporting`, L9 `PuzzleStatusMirror`,
L10 `PuzzlePanelScaffold`, L11 the `RoundThreePackagingChecks` mixin) are used with their signatures unchanged.

## Shared lifts of this feature

```swift
// VisualCoreExperienceHost (test-support files; no `Testing` import; issues through `record: (String) -> Void`)
@MainActor public struct ExperienceShellKit<P: ExperiencePresenter> {          // P1
    public init(id: ExperienceID, make: @escaping @MainActor (ExperienceStorage) -> any Experience)
    public func open(tier: Int, size: Int) async throws -> OpenShell             // core, digest, bareDigest, send,
                                                                                 // refusal, still, nonBlank,
                                                                                 // probeMismatches, probeClasses, close
}
public enum PresenterChecks {                                                   // P2
    @MainActor public static func opening<P>(_ kit: ExperienceShellKit<P>, nudge: ControlEntry,
                                             record: (String) -> Void) async
    // tiers, deactivation, memoryWarning, memoryCycles(… isolatedKey:) with the same shape
}
public enum FaultChecks {                                                       // P3: F001, 002, 007, 008, 009,
    @MainActor public static func contextRecreation<P>(_ kit: ExperienceShellKit<P>, nudge: ControlEntry,
                                                       record: (String) -> Void) async   // 012, 014, 018, 021,
}                                                                                         // 022, 023, 025
public final class ExperiencePortForwarder<Action>: ExperienceActionPort {      // P3
    public init(map: @escaping (Action) -> ControlEntry?)
}

// VisualCoreTestSupport
public enum ArchivedScenarioChecks<Game: ArchivedScenarioGame> {               // P4
    public static func problems(id: ExperienceID, controls: Int, prefix: String, firstSeed: String,
                                manifestPath: URL) -> [String]                   // and the named parts it runs
}

// VisualCoreExperience
extension ArchivedScenarioGame where Core: PuzzleExperienceCore {               // P5 defaults
    public static func keptActionCount(level: Int) -> Int
    public static var accessibilityPrelude: [ControlEntry] { get }
}
extension ScenarioScript { public mutating func refuseShared(levelCount: Int) }   // P5
extension PuzzleExperienceCore {                                                 // P6
    public var levelNumber: Int { get }
    public func drawTier(lookCount: Int) -> Int
    public var isSolved: Bool { get }
}
public enum GuideTutorialSteps {                                                // P7
    public static func advance(step: Int, control: String, moveControls: Set<String>, solved: Bool, levelID: String,
                               first: String, second: String) -> Int
}
extension PuzzleHintSearch { @MainActor public func requestNext(…) }  // P7, in VisualCoreExperienceHost
public struct CueLog<Cue: Sendable>: Sendable { public init(limit: Int); public mutating func append(_ cue: Cue) }
                                                                                 // P8

// VisualCoreUI
extension PuzzleStatusMirror { public func fill<Core: PuzzleExperienceCore>(core: Core, levelCount: Int,
                                                                           sentence: String, message: String) }
public enum PuzzleGuideText { @MainActor public static func show(on guide: …, tutorial: …, card: …, status: String,
                                                                  message: String, hint: String?, watch: String?,
                                                                  note: String?) }   // P7
```

Final names and argument labels are settled at implement (amendments recorded in research); behaviour and the
byte-identical guards are as research.md R2 states.

## Color Alchemy Spires (new)

```swift
// ColorAlchemySpiresScene
public enum ColorAlchemySpiresScenarios: ArchivedScenarioGame {   // Core == ColorAlchemySpiresExperienceCore
    public static func manifest(for id: ExperienceID) -> ScenarioManifest?
    public static func scenarios() -> [ScenarioSpec]
    public static let frameProbes: BackdropFrameProbes             // backdrop-top-left, backdrop-bottom-left: "dark"
}
extension ColorAlchemySpiresExperienceCore {
    public static func schemaOneMigrationExample() -> MigrationExample?
}

// ColorAlchemySpiresExperience (iOS)
public enum ColorAlchemySpiresExperience {
    public static let id: ExperienceID
    @MainActor public static func make(id: ExperienceID, storage: ExperienceStorage, reduceMotion: Bool,
                                       reduceFlashing: Bool) -> any Experience
}
@MainActor public final class ColorAlchemySpiresPresenter: ExperiencePresenter { … }
```

`ColorAlchemySpiresLitDrawing` conforms to `LitFallbackReporting` (it already has `fallbackReason` and
`releaseGPU()`). No GLSL change; no change to the pinned programs.

## Scripts

- `scripts/check_package_manifest.py`: one more `EXPERIENCES` row `r03-g05.color-alchemy-spires` (research R5).
- `scripts/check_device_rows.py`: unchanged; accepts the id from its inputs.
- `scripts/release_check.py`: steps `package-manifest-r03-g05` and `device-rows-r03-g05`.
- `scripts/color_alchemy_spires_regression.py`: parts host, sim27, sim26, memory, stills, package (the package part
  runs `check_package_manifest.py --experience r03-g05.color-alchemy-spires`).
