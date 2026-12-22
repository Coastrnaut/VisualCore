# Contract: API (R03-G09-10)

Proposals until built (2026-12-22). The shared pieces of R03-G04-10 (L1 … L11), R03-G05-10 (P1 … P8), R03-G06-10
(Q1 … Q8, S1 … S7), R03-G07-10 (B1 … B3, the probe and solved-code checks, `PresenterChecks.moveAndBack`) and
R03-G08-10 (C1 … C6) are used with their signatures unchanged. Every new shared declaration in a package carries
`///` docs with cost and determinism, is added to `docs/api/visualcore-public-api.txt`, and compiles only under
`DEBUG || VISUALCORE_AUTOMATION` where its module's neighbours do (`ScenarioScript`, `VisualCoreTestSupport`). The
signatures below were checked against the shared sources at `d0649bd17` (`ScenarioScript.swift`,
`ScenarioScript+Pairs.swift`, `ScenarioScript+Order.swift`, `ScenarioScript+Witness.swift`,
`ArchivedScenarioChecks.swift` and `+Rows.swift`, `SchemaOneExampling.swift`, `BackdropFrameProbes.swift`,
`PuzzleCoreParts+Presenter.swift`, `LitEffectSlot.swift`, `PresenterChecks+Win.swift`, `+Fallback.swift`); final
argument labels are settled at implement and recorded as amendments.

## Shared lifts of this feature (research.md R2)

```swift
// VisualCoreExperience (D1, the Failure-analog lift): file ScenarioScript+Open.swift.
extension ScenarioScript {
    /// The open-ended Failure analog (Phase Prism's `fail()` of R03-G08-10, lifted): requires `atStart` and
    /// `!startSolved` (each marks the script broken; play goes on, as B2 does); picks the first of `pairs` whose move
    /// applies and leaves the level unsolved (C5 `firstUnsolvedPair`; none: broken, nothing sent); alternates
    /// `command(move)` and `command(back)` `remaining` times, the first after 1 step, the others 1 apart, each
    /// accepted (S2 `sendAlternating`); sends `play.commit` 1 step later, which must be accepted, leave
    /// `core.outcome == nil` and satisfy `leftOpen(core)` (the game's open failed-commit state); then sends
    /// `command(move)` once more 1 step later, which must be refused with exactly `exhaustedCode`. Never expects
    /// `level-failed`. Same entries, steps and order as Phase Prism's former body, so its manifest regenerates
    /// byte-identical.
    ///
    /// Cost: at most one `solvesAfter` per pair plus `remaining` + 2 `send`. Deterministic.
    public mutating func failOpenOnFirstUnsolvedPair<Move>(_ pairs: [(move: Move, back: Move)], atStart: Bool,
                                                          startSolved: Bool, solvesAfter: (Move) -> Bool?,
                                                          command: (Move) -> (control: String, values: [Double]),
                                                          remaining: Int, leftOpen: (Core) -> Bool,
                                                          exhaustedCode: String)
}

// VisualCoreTestSupport (D2, D3): file ArchivedScenarioChecks+Open.swift, an extension of the generic enum.
extension ArchivedScenarioChecks {
    /// The rows whose archived condition is `condition` (default "Failure"): each found, no outcome, no result
    /// containing `PuzzleCoreParts.failedCode`, at least one accepted `play.commit` before the last action, the last
    /// action a control in `moveControls` refused with exactly `exhaustedCode`, right after a `play.commit`. Issue
    /// texts are Phase Prism's word for word (research R2 D2). Returns the row count and the problems.
    /// Callers: PP `["prism.phase", "prism.harmonic"]`, "action.rule.r03-g08.budgetExhausted"; PW
    /// `["polar.petals", "polar.amplitude", "polar.twist"]`, "action.rule.r03-g09.budgetExhausted".
    /// Cost: O(rows · entries). Deterministic.
    public static func openFailureRows(_ manifest: ScenarioManifest, condition: String = "Failure",
                                       moveControls: Set<String>,
                                       exhaustedCode: String) -> (rows: Int, problems: [String])

    /// The injecting fault cases: for each case whose `ArchivedScenarioPlan.faultKind` is a key of `counts`, the
    /// scenario is found, its last `counts[kind]` action entries are judged by `judge(kind, index, action)` (shape
    /// and expected result) and compared with their recorded results; a declared outcome is a problem. Issue texts are
    /// Phase Prism's word for word (research R2 D3). Returns the case count and the problems.
    /// Callers (keys are the fault-kind texts of `ArchivedScenarioPlan.faultKind`): PP ["invalid zero tick": 1,
    /// "NaN input payload": 1, "negative parameter": 1, "excess object count": 3]; PW the same with
    /// "excess object count": 2.
    /// Cost: O(cases · entries). Deterministic.
    public static func injectionResults(_ manifest: ScenarioManifest, counts: [String: Int],
                                        judge: (_ kind: String, _ index: Int, _ action: ScriptedAction)
                                            -> (shape: Bool, expected: String)) -> (cases: Int, problems: [String])
}
```

Fail-closed: D1 marks the script broken on a missing pair, a refused move, a commit that ends the level or is not
left open, and any other refusal code, so `manifest(for:)` returns nil and the scenario tests fail; D2 and D3 report a
missing scenario as a problem, never a pass. Tests: `ScenarioScriptOpenTests` (VisualCoreExperienceTests) plays D1
next to a verbatim copy of Phase Prism's former `fail()` on a private test counter core whose non-solving commit is
accepted and leaves the play open (entries, steps, cores, digests equal; every failing path breaks the script);
`ArchivedScenarioChecksOpenTests` (VisualCoreTestSupportTests) runs D2 and D3 on `ArchivedScenarioChecks<CounterGame>`
(internal since R03-G08-10) with planted manifests for each issue text.

App test support (not package API; not in the baseline):

```swift
// Apps/VisualCore/Tests/Unit/CandidateRegistrationChecks.swift (D4), VisualCoreTests target.
@MainActor enum CandidateRegistrationChecks {
    enum State { case candidate, integrated }
    struct Subject {                 // id text, display name, X gate code, core action ids, schema, opening level,
        let rawID: String            // scenario count, state, the schema-1 example, the fresh digest at seed 0
        let displayName: String      // "Phase Prism", in the messages ("<name> is integrated")
        let gateCode: String         // "X-R03-G08", in the messages ("available since <gate>")
        let actionIDs: [String]
        let schemaVersion: Int
        let openingLevel: String
        let scenarioCount: Int
        let state: State
        let checksCatalogFlags: Bool // false for Harmonic Helix only (its file has no flaggedAvailable check)
        let example: Example
        let freshDigest: (@Sendable () async throws -> String)?   // nil: not checked (seven files); PP, PW: checked
    }
    enum Example {                   // Harmonic Helix: a snapshot example; the seven others: a migration example
        case migration(@Sendable () -> MigrationExample?)
        case snapshot(@Sendable () -> ExperienceSnapshot?)
    }
    enum Refusal { case session, model }   // the files' two refusal tests, each one call
    nonisolated static func freshDigest<Core: ExperienceCore>(of core: Core.Type, rawID: String)
        -> @Sendable () async throws -> String     // Phase Prism's prepare, DigestBuilder and hex steps
    static func registration(_ subject: Subject, in test: XCTestCase) async throws
    static func scenarioManifest(_ subject: Subject, in test: XCTestCase) throws      // DEBUG only
    static func catalog(_ subject: Subject, candidatesArgument: Bool, in test: XCTestCase) throws
    static func refusedWithoutEntitlement(_ subject: Subject, by refusal: Refusal, in test: XCTestCase) async throws
    static func opensWithEntitlement(_ subject: Subject, in test: XCTestCase) async throws
}
// Implement amendment (2026-12-22, T-015): `example` is the `Example` enum, not `() -> MigrationExample?`, because
// Harmonic Helix's file checks an `ExperienceSnapshot` (schema 1, its own id); `refusedWithoutEntitlement` takes a
// `Refusal`, since the files have a session and a model refusal test; failures are reported at the helper's line
// with the files' messages unchanged.
// Each adopter passes exactly the assertions its file holds today (analyze A3): a nil `freshDigest` skips the
// fresh-digest check (seven files), `checksCatalogFlags` false skips the catalog-flags check (Harmonic Helix);
// messages are built from `displayName` and `gateCode` word for word.
// Apps/VisualCore/Tests/UI/PuzzlePanelUI.swift (D5), VisualCoreUITests target.
enum PuzzlePanelUI {                 // on AppUITestSupport.swift's `VC`, `waitFor`, `element`, `scrollCatalog`
    struct Panel { let prefix: String; let experienceID: String; var tileID: String { get }
                   let displayName: String
                   let naming: Naming; let statusName: String?; let messageName: String?; let movesName: String?
                   let commitName: String; let guideTextID: String; var solvedWord: String
                   let solvedSentence: String? }
    enum Naming { case port, scaffold }   // Harmonic Helix's `prefix + name` lookup; the seven others' scaffold ids
    // Implement amendment (2026-12-22, T-017): no `pickedName` (each press names the reading it watches); the
    // optional names are nil where a file has no such element; `waitForFirstFrame` takes the panel (its id).
    // also: controlsList, reveal, statusText, messageText, guideText, wait (T-017's list)
    static func open(_ panel: Panel, arguments: [String], file: StaticString, line: UInt) -> XCUIApplication
    static func waitForFirstFrame(_ app: XCUIApplication, _ panel: Panel, file: StaticString, line: UInt)
    static func button(_ app: XCUIApplication, _ panel: Panel, _ name: String, file: StaticString, line: UInt)
    static func commit(_ app: XCUIApplication, _ panel: Panel, file: StaticString, line: UInt) -> Bool
    static func summary(_ app: XCUIApplication) -> String
    static func solvedShown(_ app: XCUIApplication, _ panel: Panel) -> Bool
    static func attachScreenshot(_ app: XCUIApplication, named name: String, to test: XCTestCase)
}
```

## Polar Waveglass (new)

```swift
// PolarWaveglassScene (Scene target; probes public, the rest DEBUG || VISUALCORE_AUTOMATION as in Phase Prism)
public enum PolarWaveglassFrameProbes {
    public static let pair: BackdropFrameProbes                    // BackdropFrameProbes(.topLeft, .bottomLeft)
    public static let topLeft: String                              // pair.first.name
    public static let bottomLeft: String                           // pair.second.name
    public static let backdropClass: String                        // pair.expected, "dark"
    public static let probes: [String: String]                     // pair.probes
    public static var frameProbes: [FrameProbe] { get }            // pair.frameProbes
}
public enum PolarWaveglassScenarios: ArchivedScenarioMoving {
    public typealias Core = PolarWaveglassExperienceCore
    public typealias Move = PolarWaveglassPuzzle.Move  // public: `command` and `inverse` are public (implement)
    public static let experienceID: String                         // PolarWaveglassExperienceCore.exampleExperienceID
    public static let frameProbes: [String: String]                // PolarWaveglassFrameProbes.probes
    public static let plan: ArchivedScenarioPlan?                  // R03-G09, pw, the 80 archived seeds
    static let budgetExhaustedCode: String                         // "r03-g09.budgetExhausted" as a rule code
    public static func opening(id: ExperienceID) -> ScenarioScript<Core>?
    public static func command(_ move: Move) -> Command            // polar.<dial> [lens, direction]
    public static func inverse(_ move: Move) -> Move               // same variable, −direction
    public static func nudge(_ script: ScenarioScript<Core>) -> Command        // f
    public static func nudgeBack(_ script: ScenarioScript<Core>) -> Command    // f⁻¹
    public static func zeroTickInjections(_ script: ScenarioScript<Core>) -> [Command]   // polar.<d> [l, 2]
    public static func nanInjections(_ script: ScenarioScript<Core>) -> [Command]        // polar.<d> [l, 0.5]
    public static func negativeInjections(_ script: ScenarioScript<Core>) -> [Command]   // polar.<d> [−1, 1]
    public static func excessInjections(_ script: ScenarioScript<Core>) -> [Command]     // [4, 1], [n, 1]
    public static let moves: ArchivedScenarioMoves<Core>           // win, playInput, rejections, fail, sweep, target
}
extension ScenarioScript where Core == PolarWaveglassExperienceCore {
    static func polarOpening(id: ExperienceID) -> ScenarioScript?             // PolarWaveglassGame.loadCatalog()
    static func witnessMoves(_ entry: PolarCurriculumEntry) -> [PolarWaveglassScenarios.Command]
    static func compatibilityMoves(_ entry: PolarCurriculumEntry, movesLeft: Int) -> [PolarWaveglassPuzzle.Move]
    func catalogEntry(_ number: Int) -> PolarCurriculumEntry?                // PolarProgress.id(of:)
    mutating func win(_ number: Int, firstSteps: Int, gap: Int)               // S1, gap max(gap, 1)
    mutating func playInput()
    mutating func playRejections()                                            // research R3a list
    mutating func fail()                                                      // D1, leftOpen: .failedCommit
    mutating func sweep(firstSteps: Int)                                      // B2 sweepFirstPair
    mutating func setToTarget(_ number: Int)                                  // C4 key [lens, dial] + B3
}
extension PolarWaveglassExperienceCore: SchemaOneExampling {      // file PolarWaveglassSchemaExample.swift
    public static let exampleExperienceID: String                  // "r03-g09.polar-waveglass"
    public static let schemaOneExampleSeed: UInt64                 // 0
    public static var schemaOnePayload: Data { get }               // PolarProgress.fresh.encoded()
}
extension PolarWaveglassExperienceCore: QualityTierReading {}     // Scene target, empty

// PolarWaveglassExperience (iOS)
public enum PolarWaveglassExperience {
    static let rawID: String                                       // "r03-g09.polar-waveglass"
    public static let id: ExperienceID?
    @MainActor public static func make(id: ExperienceID, storage: ExperienceStorage, reduceMotion: Bool,
                                       reduceFlashing: Bool) -> any Experience
    @MainActor static func make(id: ExperienceID, reduceMotion: Bool = false,
                                reduceFlashing: Bool = false) -> ExperienceShell<PolarWaveglassPresenter>
}
@MainActor public final class PolarWaveglassPresenter: ExperiencePresenter {
    public typealias Core = PolarWaveglassExperienceCore
    public func setup(_ context: RenderContext) throws             // warms the 17 programs; throws → failure view
    public func resize(_ context: RenderContext)
    public func draw(_ core: Core, tier: Int, context: RenderContext, frame: FrameInfo) throws
    public func teardown(_ context: RenderContext)                 // every buffer, program and target released
    public func shedCaches()                                       // memory warning: kept tiers dropped
    public func probes(_ core: Core) -> [FrameProbe]               // frameProbes only when slot.probesAllowed
    public func describe(_ core: Core) -> String                   // PuzzleSummaryText, "Polar Waveglass."
    public func makeControls(_ port: ExperienceActionPort) -> AnyView
    public func pointer(_ event: PointerEvent, viewSize: Vec2, port: ExperienceActionPort)
    public func cancelPointers()
    nonisolated static func control(for action: PolarWaveglassAction) -> (control: String, values: [Double])
    static func drawTier(_ core: Core) -> Int                      // core.drawTier(lookCount: 4)
    static func probeValues(_ core: Core) -> [String: String]      // core.probeValues (C3 argument)
}
```

`control(for:)`: `.step(control: "lens<i>.<dial>", direction: d, …)` → `("polar.<dial>", [i, d])` through
`PolarVariable(controlID:)`; `.undo`, `.redo`, `.restart`, `.commit` → `play.undo`, `play.redo`, `play.restart`,
`play.commit`. Exact protocol members follow `ExperiencePresenter` as Phase Prism's presenter implements it; private
helper names are the implementer's. No GLSL change; the 19 pinned sources are untouched.

Panel identifiers (prefix "pw.", analyze A5): lens pickers `pw.choose-lens.<i>` ("Choose Lens <i + 1>"), dial
pickers `pw.choose-dial.<petals|amplitude|twist>`, the choice line `pw.picked`, lens readings `pw.lens.<i>`, step
buttons `pw.step-minus` and `pw.step-plus` (labelled buttons, never a segmented picker); from the shared
`PuzzlePanelScaffold` `pw.commit`, `pw.moves`, `pw.status`, `pw.message`; the guide sentence `pw.guide.text`
(`GuidePanelView`, prefix "pw"). pw-001's witness in the panel: `pw.choose-lens.0`, `pw.choose-dial.twist`,
`pw.step-minus` twice, `pw.commit`.

## Scripts

- `scripts/check_package_manifest.py`: one `EXPERIENCES` row `r03-g09.polar-waveglass` (research R5; `shader_table`
  `pins`, 19 names); the docstring's experience list and output list gain it; no regex change.
- `scripts/check_device_rows.py`: unchanged.
- `scripts/release_check.py`: steps `package-manifest-r03-g09` and `device-rows-r03-g09` after the R03-G08 pair;
  UI chunk `"n9": ["PolarWaveglassUITests"]` in `UI_CHUNKS` and `"n9"` in `SERIAL_CHUNKS`.
- `scripts/polar_waveglass_regression.py`: `Settings.for_game("PolarWaveglass", "polar-waveglass", (…seven
  suites…), extra_runs=(("Presenter", "Fault"),), memory_suites=("Memory", "PresenterMemory"),
  experience="r03-g09.polar-waveglass", description=__doc__)`, dropping the explicit `parts=`, so the parts become
  host, sim27, sim26, memory, stills, package (Phase Prism's settings shape); docstring updated.
- `scripts/test_scripts.py`: the linked-products list gains, after line 1818 (its round-three part, lines
  1800–1818), the three products with the comment
  "Feature R03-G09-10: Polar Waveglass, a candidate until X-R03-G09."; `PolarWaveglassRegressionTests` gains
  `PRESENTER` and the package part and replaces `test_the_settings_have_no_presenter_run_and_no_package_part` with
  Phase Prism's settings test shape; `ROUND_THREE_SHADER_NAMES` gains the 19 names;
  `PolarWaveglassPackageManifestCheckTests` and `PolarWaveglassDeviceRowsCheckTests` are added.
