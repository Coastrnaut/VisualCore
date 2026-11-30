# API contract: R02-G25-06 (StarlightSurveyorsCore additions, in Core/Presentation)

```swift
public struct StarlightSurveyorsFeedbackPlan: Sendable, Equatable {
    public let text: String?; public let kind: AnnouncementKind?; public let haptic: HapticKind?
    public let trigger: String                                 // control, bare refusal code, "hint" or "level"
    public init(text: String?, kind: AnnouncementKind?, haptic: HapticKind?, trigger: String); public static let none
    public static let wonText: String
        // "Every required star sits inside its lens and the constellations crystallize."
    public static let rulePrefix: String                       // "action.rule."
    public static let gamePrefix: String                       // "r02-g25."
    public static let defaultRefusalText: String               // "That action is not available now."
    public static let levelTrigger: String, hintTrigger: String // "level", "hint"
    public static let outcomeHold: Double                      // 0.5 s
    public static func after(old: StarlightSurveyorsExperienceCore, new: StarlightSurveyorsExperienceCore) -> Self
    public static func refused(code: String) -> Self           // rejection + error; sentences of clarification Q1
    public static func bareCode(_ code: String) -> String      // the prefix and "r02-g25." read off
    public static func refusalText(code: String) -> String     // the same sentence for the panel
    public static func hint(text: String) -> Self               // a revealed hint: state, no haptic
    public static func speaks(_ kind: AnnouncementKind, at time: Double, lastOutcomeAt: Double?) -> Bool
                                                               // false for state/rejection within outcomeHold
    public static func summaryText(core: StarlightSurveyorsExperienceCore) -> String
    public static func starsInside(_ play: StarlightSurveyorsPlay) -> (inside: Int, total: Int, checkpoint: Int)?
        // the preview's pairs projected, inside the viewport and inside their lenses; nil with every checkpoint locked
    public static func progressTail(_ play: StarlightSurveyorsPlay) -> String
        // " i of n required stars inside their lenses at checkpoint k, c of K checkpoints locked, committing now
        //   would win (or would fail), a actions left." (glare clauses; " every checkpoint locked, …" with none next)
    public static func gimbalValue(_ axis: StarlightSurveyorsAxis, play: StarlightSurveyorsPlay) -> String  // "−15°"
    public static func zoomValue(_ play: StarlightSurveyorsPlay) -> String     // "2.5×, setting 3 of 4"
    public static func lockValue(_ play: StarlightSurveyorsPlay) -> String
        // "c of K checkpoints locked, checkpoint k would pass" (or "would not pass"), or "every checkpoint locked"
    public static func unlockValue(_ play: StarlightSurveyorsPlay) -> String   // "c of K checkpoints locked"
    public static func commitValue(_ play: StarlightSurveyorsPlay) -> String   // "would win", "would fail: <words>"
    public static func availability(_ available: Bool) -> String            // "available" or "not available"
    public static func modeName(_ mode: StarlightSurveyorsMode) -> String      // campaign, practice or daily
    public static func control(of kind: StarlightSurveyorsRecord.Kind) -> String? }
public struct StarlightSurveyorsFeedbackEntry: Sendable, Equatable {
    public let kind: AnnouncementKind?; public let text: String?; public let haptic: HapticKind?
    public let trigger: String
    public init(_ plan: StarlightSurveyorsFeedbackPlan) }
public struct StarlightSurveyorsLights: Sendable, Equatable {
    public static let normalDuration = 0.15, reducedFlashDuration = 0.45
    public static let glowPlaying = 0.7, glowWon = 1.0, glowFailed = 0.35
    public init(reducedFlash: Bool)
    public let reducedFlash: Bool
    public private(set) var glow: Double; public private(set) var won: Double
    public private(set) var shells: [StarlightSurveyorsShellKey: Double]   // 0 … 1 per glowing element
    public mutating func settle(to snapshot: StarlightSurveyorsSceneSnapshot)
    public mutating func step(toward snapshot: StarlightSurveyorsSceneSnapshot, elapsed: Double)
    public var isSettled: Bool
    public static func maxHalfRangeCrossingsPerSecond(_ samples: [[Double]], frameRate: Double) -> Double
    public static func shortestHalfRangeChange(_ samples: [[Double]], frameRate: Double) -> Double }
public enum StarlightSurveyorsShellKey: Sendable, Hashable {
    case designatedStar(checkpoint: Int, star: Int), heldLens(Int)
    case rayTube(checkpoint: Int, star: Int), constellationLine(checkpoint: Int, line: Int) }
public struct StarlightSurveyorsPartial: Sendable, Equatable { public let frequency: Double; public let gain: Double }
public struct StarlightSurveyorsAudition: Sendable, Equatable {
    public let partials: [StarlightSurveyorsPartial]
    public static let duration = 0.6, baseHertz = 220.0, toneGain = 0.04, fifthRatio = 1.5, beatHertz = 3.0
    public static let semitonesPerQuarter = 3, maxQuarter = 4
    public static func quarters(inside: Int, total: Int) -> Int    // ⌊4 · inside / total⌋ clamped 0 … 4
    public static func tone(quarters: Int) -> Double               // 220 Hz × 2^(3 · q / 12)
    public static func passes(_ play: StarlightSurveyorsPlay) -> Bool
        // Solver.passes for the next checkpoint at the pose; the report winning with every checkpoint locked
    public static func of(quarters: Int, passes: Bool) -> StarlightSurveyorsAudition
    public static func of(play: StarlightSurveyorsPlay) -> StarlightSurveyorsAudition }   // q 4 with none next
public enum StarlightSurveyorsSoundRecipe {
    public static let rootHertz = 110, baseAmplitude = 0.6, baseGain = 0.2, baseSwellCycles = 1, wonSwellCycles = 2
    public static let rootSteps: ClosedRange<Int> = 0...3, maxQuarterPartials = 4
    public static func rootStep(actionsLeft: Int, budget: Int) -> Int       // 0 … 3, integer comparisons
    public static func lockedQuarters(_ play: StarlightSurveyorsPlay) -> Int // ⌊4 · c / K⌋, 0 … 4
    public static func insideShare(_ play: StarlightSurveyorsPlay) -> Double // i / n; 0 with none next or n 0
    public static func loopSeconds(play: StarlightSurveyorsPlay) -> Int      // 4 … 16, whole cycles (16 or 15)
    public static func recipe(play: StarlightSurveyorsPlay) -> AmbientLoopRecipe }
extension StarlightSurveyorsSceneGeometry {
    public static func glowKeys(_ snapshot: StarlightSurveyorsSceneSnapshot) -> [StarlightSurveyorsShellKey]
    public static func glow(_ snapshot: StarlightSurveyorsSceneSnapshot, tier: StarlightSurveyorsTier,
                            shells: [StarlightSurveyorsShellKey: Double]? = nil) -> Mesh  // nil: today's, bit for bit
    public static func glowPart(_ snapshot: StarlightSurveyorsSceneSnapshot, tier: StarlightSurveyorsTier,
                                shells: [StarlightSurveyorsShellKey: Double]? = nil)
        -> StarlightSurveyorsColouredMesh }
// The scene passes `lights.won` × `wonLight(won: true, limit:)` as `u_won` to the instrument and glow programs,
// multiplies the glow gain by `lights.glow`, builds the glow mesh with `lights.shells` (only the glow mesh rebuilt when
// a level crosses a 1/32 step, the set of shells changes or the lights settle) and passes `u_motion` 0 under Reduce
// Motion or Reduce Flashing; the presenter passes `reduceMotion || reduceFlashing` to `snapshot(time:reduceMotion:)`.
// The fallback is unchanged (no blaze or glow). Nil lights draw the snapshot's levels at once.
```

Experience (`StarlightSurveyorsExperience`, internal): `StarlightSurveyorsPresenter.feedback`
(`ExperienceFeedback.shared` by default), `feedbackClock` (`CACurrentMediaTime` by default), `feedbackLog`
(`[StarlightSurveyorsFeedbackEntry]`, at most `feedbackLogLimit` 256), `lights`, `sound`, `route(_:)`, `setSound(on:)`,
`controlsAppeared()`, `controlsDisappeared()`, `sceneActive(_:)`, `summaryText`, `adjustGimbal(_:step:port:)` and
`adjustZoom(step:port:)` (one send each through `send(_:_:port:)`); `StarlightSurveyorsSound` (`setWanted`,
`setOnScreen`, `setActive`, `offer(_:)`, `audition(_:)`, `shouldPlay`) over the `StarlightSurveyorsLoopPlaying` and
`StarlightSurveyorsAuditionPlaying` seams (`AmbientLoopPlayer`, `StarlightSurveyorsAuditionVoice` over
`SoundEffectPlayer`); `StarlightSurveyorsInstrumentScene.lights`; `StarlightSurveyorsControls.readableWidth` 520 and
the identifiers `summary`, `gimbal-x`, `gimbal-y`, `gimbal-z`, `zoom`, `sound`; `StarlightSurveyorsMirror.
refusalText(code:control:)` and `refusalMessage(code:control:)` forward to `StarlightSurveyorsFeedbackPlan.
refusalText(code:)`.

## Names added beyond the contract (convergence, T-R02G2506-013)

- `StarlightSurveyorsSoundRecipe.stepRatios`, `quarterRatios` and `shareRatio`
  (`Core/Presentation/StarlightSurveyorsSoundRecipe.swift`): the frequency ratios of the ambient's root steps, of the
  locked-checkpoint quarters and of the stars-inside share, public as in feature 536's recipe so the recipe tests
  restate the partials independently.
