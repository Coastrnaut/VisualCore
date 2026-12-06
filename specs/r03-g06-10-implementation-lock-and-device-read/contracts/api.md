# Contract: API (R03-G06-10)

Proposals until built. R03-G04-10's shared pieces L1 … L11 and R03-G05-10's P1 … P8 (`ExperienceShellKit`,
`PresenterChecks`, `FaultChecks`, `ExperiencePortForwarder`, `ArchivedScenarioChecks`, the `ArchivedScenarioGame`
defaults with `ScenarioScript.refuseShared`, the `PuzzleExperienceCore` presenter defaults, `GuideTutorialSteps`,
`PuzzleHintSearch.requestNext`, `CueLog`, `PuzzleStatusMirror.fill`, `PuzzleGuideText`) are used with their
signatures unchanged.

## Shared lifts of this feature (research.md R2)

```swift
// VisualCoreExperience (pure)
public protocol PuzzleTutorialText {                                             // Q1
    static var first: String { get }
    static var second: String { get }
    static var done: String { get }
}
public struct GuideTutorialState<Text: PuzzleTutorialText>: Sendable {           // Q1
    public init()
    public private(set) var step: Int
    public var instruction: String? { get }
    public func card(levelID: String) -> String?
    public mutating func acknowledge(_ card: String)
    public mutating func advance(control: String, moveControls: Set<String>, solved: Bool, levelID: String)
    public mutating func follow(levelID: String)
}
public enum PuzzleMessenger {             // Q4, in VisualCoreExperienceHost (analysis A2)
    @MainActor public static func sendMoves(_ moves: [ControlEntry], port: ExperienceActionPort?,
                                            control: (ControlEntry) -> Void, send: (ControlEntry) -> Bool,
                                            refused: (ControlEntry) -> Void)
}
extension PuzzleCoreParts {
    public static func refusedCopy<Core: PuzzleExperienceCore>(_ entry: ControlEntry, core: Core,
                                                               codePrefix: String,
                                                               refuse: (Core) -> String?) -> String?   // Q5
    public static func index(_ value: Double, limit: Int) -> Int?                // Q6: finite, whole, |v| ≤ 1e6
    public static func presenterRefusal(code: String, prefix: String, words: [String: String],
                                        fallback: String) -> String               // Q6
}
extension ScenarioScript {
    public mutating func playWitness(_ moves: [ControlEntry], firstSteps: Int, gap: Int, solvedCode: String)   // S1
    public mutating func sendAlternating(_ a: ControlEntry, _ b: ControlEntry, count: Int, firstSteps: Int)  // S2
    public mutating func spendAndFail(_ a: ControlEntry, _ b: ControlEntry, count: Int, failedCode: String)  // S2
    public mutating func failByPatterns(control: String, prefix: [Double], patterns: [[Double]], budget: Int,
                                        failedCode: String)                                                   // S3
}
public protocol SchemaOneExampling: ExperienceCore {                             // S4
    static var exampleExperienceID: String { get }      // each game's own, made public (analysis A3)
    static func schemaOneExample() -> SchemaOneExample
}
extension SchemaOneExampling {                                                   // S4 defaults
    public static func schemaOneRestoredDigest() -> String?
    public static func schemaOneMigrationExample() -> MigrationExample?
}

// VisualCoreRendering
@MainActor public final class LevelSceneCacheSlot<Cache> {                       // Q2
    public init()
    public func borrow<R>(levelID: String, make: () throws -> Cache, _ body: (inout Cache) throws -> R) rethrows -> R
    public func drop()
}

// VisualCoreUI
@MainActor public protocol PuzzleInputHosting: AnyObject {                       // Q3
    associatedtype Input: UIView
    var onOutput: (([ControlEntry]) -> Void)? { get set }
}
extension SingleViewHost {
    @MainActor public func installInput<V: UIView & PuzzleInputHosting>(_ view: V?,
                                                                        deliver: @escaping ([ControlEntry]) -> Void)
}
extension LevelListView { @MainActor public func follow(_ levelID: String, listed: [String]) }               // Q7
public enum PuzzleGuideWiring {                                                  // Q8
    @MainActor public static func wire<Rules>(guide: GuidePanelView, levels: LevelListView<Rules>,
                                       acknowledge: @escaping (String) -> Void, hint: @escaping () -> Void,
                                       open: @escaping (String) -> Void, refused: @escaping (String) -> Void)
}

// VisualCoreExperienceHost (test-support files; no `Testing` import; issues through `record: (String) -> Void`)
extension ExperienceShellKit {
    public func win(_ shell: OpenShell, level: Int, witness: [ControlEntry], solvedCode: String) async throws  // S5
    public static func curriculumEntry<T>(_ entries: [T], _ index: Int) -> T?                                // S5
}
extension PresenterChecks {
    @MainActor public static func forcedLitFallback<P>(_ kit: ExperienceShellKit<P>, force: (P) -> Void,
                                                      reason: (P) -> String?, record: (String) -> Void) async  // S6
}
extension FaultChecks {
    @MainActor public static func keyboardHandoff<P>(_ kit: ExperienceShellKit<P>, keys: [(String, ControlEntry)],
                                                    record: (String) -> Void) async                         // S7
}
```

Final names and argument labels are settled at implement (amendments recorded in research and tasks); behaviour
and the byte-identical guards are as research.md R2 states. Every earlier signature stays.

## Gradient Locksmith (new)

```swift
// GradientLocksmithScene
public enum GradientLocksmithScenarios: ArchivedScenarioGame, ArchivedScenarioMoving {
    // Core == GradientLocksmithExperienceCore
    public static func manifest(for id: ExperienceID) -> ScenarioManifest?
    public static func scenarios() -> [ScenarioSpec]
    public static let frameProbes: BackdropFrameProbes             // two backdrop points of class "dark"
}
extension GradientLocksmithExperienceCore: SchemaOneExampling { }  // schema-one example of gl-001

// GradientLocksmithExperience (iOS)
public enum GradientLocksmithExperience {
    public static let id: ExperienceID                             // r03-g06.gradient-locksmith
    @MainActor public static func make(id: ExperienceID, storage: ExperienceStorage, reduceMotion: Bool,
                                       reduceFlashing: Bool) -> any Experience
}
@MainActor public final class GradientLocksmithPresenter: ExperiencePresenter { … }
```

`GradientLocksmithLitDrawing` conforms to `LitFallbackReporting`. `GradientLocksmithInputView` adopts
`PuzzleInputHosting`. No GLSL change; no change to the 14 pinned sources.

## Scripts

- `scripts/check_package_manifest.py`: one more `EXPERIENCES` row `r03-g06.gradient-locksmith` (research R5:
  curriculum `Core/Resources/GradientLocksmithCurriculum.json`, shader table `pinnedShaderDigests`, 14 names).
- `scripts/check_device_rows.py`: unchanged; accepts the id from its inputs.
- `scripts/release_check.py`: steps `package-manifest-r03-g06` and `device-rows-r03-g06`; UI chunk key unique.
- `scripts/gradient_locksmith_regression.py`: parts host, sim27, sim26, memory, stills, package (the package part
  runs `check_package_manifest.py --experience r03-g06.gradient-locksmith`).
