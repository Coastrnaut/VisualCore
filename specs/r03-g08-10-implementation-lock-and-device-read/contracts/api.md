# Contract: API (R03-G08-10)

Proposals until built (2026-12-11). The shared pieces of R03-G04-10 (L1 … L11), R03-G05-10 (P1 … P8), R03-G06-10
(Q1 … Q8, S1 … S7) and R03-G07-10 (B1 … B3, `ArchivedScenarioChecks` probe and solved-code checks,
`PresenterChecks.moveAndBack`, the shared refusal words) are used with their signatures unchanged. Every new shared
declaration carries `///` docs with cost and determinism, is added to `docs/api/visualcore-public-api.txt`, and is
compiled only under `DEBUG || VISUALCORE_AUTOMATION` where its module's neighbours are (`ScenarioScript`,
`VisualCoreTestSupport`, `PresenterChecks`).

## Shared lifts of this feature (research.md R2)

```swift
// VisualCoreTestSupport (C1, C2): file ArchivedScenarioChecks+Rows.swift, an extension of the existing generic enum.
extension ArchivedScenarioChecks {
    /// The scenarios of the acceptance rows whose archived condition is `condition` (each found, outcome
    /// `level-solved`, at least one entry whose control is in `moveControls`, every such entry accepted; when
    /// `commitLast`, the last action an accepted `play.commit`). Issue texts: "<name> missing", "<name> outcome <o>",
    /// "<name> <noun> refused: <result>", "<name> has no <noun>", "<name> ends on <control>, not play.commit",
    /// "<name> commit refused: <result>" (GL's and BF's words). Returns the row count and the problems.
    /// Callers: GL `["lock.turn"]`, "turn", false; BF `["fountain.step"]`, "step", true; Phase Prism
    /// `["prism.phase", "prism.harmonic"]`, "move", true. Cost: O(rows · entries). Deterministic.
    public static func compatibilityRows(_ manifest: ScenarioManifest, condition: String = "iOS compatibility",
                                         moveControls: Set<String>, noun: String,
                                         commitLast: Bool) -> (rows: Int, problems: [String])
    /// The coverage of scenario `scenario`: "<scenario> lacks <code>" for each `required` result it does not carry,
    /// "<code> is carried; drop its left-out reason: <reason>" and "<code> left out without a reason" for `leftOut`,
    /// "<scenario> accepts an action" when any entry is accepted, "<scenario> missing" when absent (BF's words with
    /// the default "rejection"; implement round 1 named the scenario in all three texts).
    /// Cost: O(entries + codes). Deterministic.
    public static func rejectionCarries(_ manifest: ScenarioManifest, required: [String],
                                        leftOut: [String: String], scenario: String = "rejection") -> [String]
}

// VisualCoreExperienceHost (C3): file PresenterChecks+Win.swift.
extension PresenterChecks {
    /// `levelOneIsWonByItsCertifiedWitness`: reads `witness(1)` first (a throw is rethrown before any shell or host
    /// exists) and records "the witness ends with the commit" unless its last control is `play.commit` and "the
    /// witness <moves>: <count>" unless it has two or more controls; opens a shell and an offscreen host; plays
    /// `win(shell, 1)`; records "level: <v>" unless `probeValues(core)["level"]` is `openingID` and "solved: <v>"
    /// unless `probeValues(core)["solved"]` is "true"; records "the frame after the win" unless the next still is
    /// non-blank; closes with label "win". Returns the witness. The games pass `<Game>Presenter.probeValues` (the
    /// core's `PuzzleExperienceCore.probeValues`); no core constraint, so the tests reuse the sample kit presenter.
    /// Cost: one witness and two stills. Deterministic.
    @discardableResult
    public static func witnessWin<P>(_ kit: ExperienceShellKit<P>, openingID: String, moves: String,
                                     witness: (Int) throws -> [ExperienceShellKit<P>.Control],
                                     win: ExperienceShellKit<P>.Win,
                                     probeValues: (P.Core) -> [String: String])
        async throws -> [ExperienceShellKit<P>.Control]
}

// VisualCoreExperience (C4, C5): file ScenarioScript+Order.swift; pure, static, no script state.
extension ScenarioScript {
    /// `moves` sorted by `key` lexicographically (a shorter key that is a prefix sorts first), moves with equal keys
    /// in their original order. Cost: O(n log n · k). Deterministic.
    public static func stablySorted<Move>(_ moves: [Move], by key: (Move) -> [Int]) -> [Move]
    /// The first pair whose move applies and leaves the level unsolved (`solvesAfter(pair.move) == false`); nil when
    /// none does (a nil from `solvesAfter`, a move that does not apply, skips the pair). Cost: O(pairs · judge).
    public static func firstUnsolvedPair<Move>(_ pairs: [(move: Move, back: Move)],
                                               solvesAfter: (Move) -> Bool?) -> (move: Move, back: Move)?
}
// B2 `failOnFirstUnsolvedPair` keeps its signature; its body calls `firstUnsolvedPair` (lead edit); its callers
// Gradient Locksmith, Color Alchemy Spires and Bessel Fountain (`BesselFountainScenarios.swift:561`) are unchanged.
```

Fail-closed: C1 and C2 report a missing scenario as a problem, never as a pass (their tests reach them through
`ArchivedScenarioChecks<CounterGame>`, the existing test game of `ArchivedScenarioChecksTests.swift`, made internal);
C3 rethrows a witness error before a shell exists and records every failed expectation through `kit.expect` (its
tests reuse `KitPresenter` over the sample core and `ExperienceShellKitWinTests.witness`; no test puzzle core); C4
never drops or duplicates a move (a unit test checks the output is a permutation); C5 returns nil and its callers
`require(false)`, which marks the script broken exactly where B2 does today. Final argument labels are settled at
implement (amendments recorded in research and tasks); the behaviour and the byte-identical guards are as research.md R2
states.

C6 (implement round 1; plan.md A20), VisualCoreExperienceHost, debug and automation builds only:

```swift
// ExperienceShellKit.swift: steps before each action the kit sends (0 = as before; Phase Prism passes 1).
public let actionGap: Int                                  // init(…, frameAttempts:, actionGap: Int = 0, levelID:, …)
public func step(_ shell: Shell)                           // actionGap steps while active, no port revision
// ExperienceShell.swift: steps as frames would; the summary refreshed without a new revision.
public func run(steps: Int) throws(ExperienceError)
// FaultChecks.swift / FaultChecks+HeldDrag.swift: a hook per action, per pointer event (nil: nothing).
public var beforeEach: (@MainActor () -> Void)?            // ExperiencePortForwarder
public static func pointerActions<P>(_ shell:, _ events:, viewSize:, beforeEach: (@MainActor () -> Void)? = nil) -> Int
```

## Phase Prism (new)

```swift
// PhasePrismScene (pure, Scene target)
public enum PhasePrismFrameProbes {
    public static let pair: BackdropFrameProbes                    // top-left and bottom-left backdrop, class "dark"
    public static let topLeft: String
    public static let bottomLeft: String
    public static let backdropClass: String
    public static let probes: [String: String]
    public static var frameProbes: [FrameProbe] { get }
}
public enum PhasePrismScenarios: ArchivedScenarioMoving {
    public typealias Core = PhasePrismExperienceCore
    public static let experienceID: String                         // r03-g08.phase-prism
    public static let frameProbes: [String: String]                // PhasePrismFrameProbes.probes
    public static let plan: ArchivedScenarioPlan?                  // R03-G08, pp, the 80 archived seeds
    public static let inputGap: Int
    public static func opening(id: ExperienceID) -> ScenarioScript<Core>?
    public static func command(_ move: PrismMove) -> Command       // prism.phase [c, d] or prism.harmonic [p, d]
    public static func inverse(_ move: PrismMove) -> PrismMove     // same dial, −direction
    public static func nudge(_ script: ScenarioScript<Core>) -> Command        // f
    public static func nudgeBack(_ script: ScenarioScript<Core>) -> Command    // f⁻¹
    public static func zeroTickInjections(_ script: ScenarioScript<Core>) -> [Command]   // prism.phase [c, 2]
    public static func nanInjections(_ script: ScenarioScript<Core>) -> [Command]        // prism.phase [c, 0.5]
    public static func negativeInjections(_ script: ScenarioScript<Core>) -> [Command]   // prism.phase [−1, 1]
    public static func excessInjections(_ script: ScenarioScript<Core>) -> [Command]     // [24, 1], [n, 1], harm [m, 1]
    public static let moves: ArchivedScenarioMoves<Core>           // win, playInput, rejections, fail, sweep, target
}
extension ScenarioScript where Core == PhasePrismExperienceCore {
    static func prismOpening(id: ExperienceID) -> ScenarioScript?
    static func witnessMoves(_ entry: PrismCurriculumEntry) -> [PhasePrismScenarios.Command]
    static func compatibilityMoves(_ entry: PrismCurriculumEntry, movesLeft: Int) -> [PrismMove]   // C4 + B3
    func catalogEntry(_ number: Int) -> PrismCurriculumEntry?
    mutating func win(_ number: Int, firstSteps: Int, gap: Int)                // S1 playWitness
    mutating func playInput()
    mutating func playRejections()                                             // R3a list
    mutating func fail()                                                       // C5 + S2, open-ended (game code)
    mutating func sweep(firstSteps: Int)                                       // B2 sweepFirstPair
    mutating func setToTarget(_ number: Int)
}
extension PhasePrismExperienceCore: SchemaOneExampling { }        // id, seed 0, PrismProgress.fresh.encoded()
extension PhasePrismExperienceCore: QualityTierReading { }        // Scene target, empty
extension PrismTutorial: PuzzleTutorialText { }                   // Core target, empty; Rules = PrismLevelRules

// PhasePrismExperience (iOS)
public enum PhasePrismExperience {
    public static let id: ExperienceID?                            // r03-g08.phase-prism
    @MainActor public static func make(id: ExperienceID, storage: ExperienceStorage, reduceMotion: Bool,
                                       reduceFlashing: Bool) -> any Experience
    @MainActor static func make(id: ExperienceID, reduceMotion: Bool = false,
                                reduceFlashing: Bool = false) -> ExperienceShell<PhasePrismPresenter>
}
@MainActor public final class PhasePrismPresenter: ExperiencePresenter {
    public func setup(_ context: RenderContext) throws             // warms the 18 programs; throws → failure view
    public func draw(_ core: PhasePrismExperienceCore, tier: Int, context: RenderContext,
                     frame: FrameInfo) throws                       // fallback flip → showGuide; error → failure view
    public func teardown(_ context: RenderContext)                 // every buffer and program released
    public func shedCaches()                                       // memory warning
    public func probes(_ core: PhasePrismExperienceCore) -> [FrameProbe]   // none before a lit frame or on fallback
    public func describe(_ core: PhasePrismExperienceCore) -> String
    public func makeControls(_ port: ExperienceActionPort) -> AnyView
    public func pointer(_ event: PointerEvent, viewSize: Vec2, port: ExperienceActionPort)
    public func cancelPointers()
    nonisolated static func control(for action: PhasePrismAction) -> (control: String, values: [Double])
    static func drawTier(_ core: PhasePrismExperienceCore) -> Int  // core.drawTier(lookCount: 4 looks)
    static func probeValues(_ core: PhasePrismExperienceCore) -> [String: String]
    static func playRefusalText(_ code: String, chamber: Int?, packet: Int?, level: PhasePrismLevel,
                                state: PrismPlayState) -> String
}
```

Exact protocol member lists follow `ExperiencePresenter` as Bessel Fountain's presenter implements it; names of
private helpers are the implementer's. `PhasePrismLitDrawing: LitFallbackReporting` exists
(`PhasePrismLitDrawing.swift:627`); `PhasePrismInputView` is a `SceneInteractionView`, hence `PuzzleInputHosting`.
No GLSL change; the 20 pinned sources are untouched.

## Scripts

- `scripts/check_package_manifest.py`: one `EXPERIENCES` row `r03-g08.phase-prism` (research R5; `shader_table`
  `pins`, 20 names); no regex change.
- `scripts/check_device_rows.py`: unchanged; accepts the id from its inputs.
- `scripts/release_check.py`: steps `package-manifest-r03-g08` and `device-rows-r03-g08`; UI chunk `n8`
  (`PhasePrismUITests`) in `UI_CHUNKS` and `SERIAL_CHUNKS`.
- `scripts/phase_prism_regression.py`: `Settings.for_game(…, extra_runs=(("Presenter", "Fault"),),
  memory_suites=("Memory", "PresenterMemory"), experience="r03-g08.phase-prism")`, dropping the explicit `parts=`,
  so the parts become host, sim27, sim26, memory, stills, package (Bessel Fountain's settings shape).
- `scripts/test_scripts.py`: the linked-products list gains the three products; `PhasePrismRegressionTests` gains
  `EXPERIENCE` and `PRESENTER` and the package part; a package-manifest case plants the `pins` table and its decoy.
