# API contract: R02-G23-06 (ErosionPainterCore additions, in Core/Presentation)

```swift
public struct ErosionPainterFeedbackPlan: Sendable, Equatable {
    public let text: String?; public let kind: AnnouncementKind?; public let haptic: HapticKind?
    public let trigger: String                                 // control, bare refusal code, "hint" or "level"
    public init(text: String?, kind: AnnouncementKind?, haptic: HapticKind?, trigger: String); public static let none
    public static let rulePrefix: String                       // "action.rule."
    public static func after(old: ErosionPainterExperienceCore, new: ErosionPainterExperienceCore) -> Self
    public static func refused(code: String) -> Self           // rejection + error; sentences of clarification Q1
    public static func refusalText(code: String) -> String     // the same sentence for the panel (prefix read)
    public static func hint(text: String) -> Self               // a revealed hint: state, no haptic
    public static func summaryText(core: ErosionPainterExperienceCore, cursor: ErosionPainterCell) -> String
    public static func canyonOnTarget(_ play: ErosionPainterPlay) -> Int
    public static func modeName(_ mode: ErosionPainterMode) -> String }  // campaign, practice or daily
public struct ErosionPainterLights: Sendable, Equatable {
    public static let normalDuration = 0.15, reducedFlashDuration = 0.45
    public static let glowPlaying = 0.7, glowWon = 1.0, glowFailed = 0.35
    public init(reducedFlash: Bool)
    public private(set) var glow: Double; public private(set) var won: Double
    public private(set) var shells: [ErosionPainterShellKey: Double]   // outlet i, pool at c, canyon outline at c; 0 … 1
    public mutating func settle(to snapshot: ErosionPainterSceneSnapshot)
    public mutating func step(toward snapshot: ErosionPainterSceneSnapshot, elapsed: Double)
    public var isSettled: Bool
    public static func maxHalfRangeCrossingsPerSecond(_ samples: [[Double]], frameRate: Double) -> Double
    public static func shortestHalfRangeChange(_ samples: [[Double]], frameRate: Double) -> Double }
public enum ErosionPainterShellKey: Sendable, Hashable { case outlet(Int), pool(ErosionPainterCell), canyon(ErosionPainterCell) }
public struct ErosionPainterPartial: Sendable, Equatable { public let frequency: Double; public let gain: Double }
public struct ErosionPainterAudition: Sendable, Equatable {
    public let partials: [ErosionPainterPartial]
    public static let duration = 0.6, baseHertz = 220.0, toneGain = 0.04, fifthRatio = 1.5, beatHertz = 3.0
    public static let maxColumn = 7
    public static func step(column: Int) -> Int               // 2 × min(column, 7) (column clamped ≥ 0), 0 … 14
    public static func tone(column: Int) -> Double            // 220 Hz × 2^(step / 12)
    public static func canChange(_ cell: ErosionPainterCell, play: ErosionPainterPlay) -> Bool
    public static func of(column: Int, canChange: Bool) -> ErosionPainterAudition }
public enum ErosionPainterSoundRecipe {
    public static func rootStep(actionsLeft: Int, budget: Int) -> Int          // 0 … 3, integer comparisons
    public static func reachedQuarters(_ play: ErosionPainterPlay) -> Int   // ⌊4 × t / n⌋, 0 … 4
    public static func ridgeShare(_ play: ErosionPainterPlay) -> Double     // ridges held / ridges; 0 without ridges
    public static func loopSeconds(play: ErosionPainterPlay) -> Int         // 4 … 16, whole cycles
    public static func recipe(play: ErosionPainterPlay) -> AmbientLoopRecipe }
extension ErosionPainterSceneGeometry {
    public static func glow(_ snapshot: ErosionPainterSceneSnapshot, tier: ErosionPainterTier,
                            shells: [ErosionPainterShellKey: Double]?) -> Mesh   // nil: today's factors, bit for bit
    public static func glowPart(…, shells: [ErosionPainterShellKey: Double]?) }  // same rule on the existing part
// The scene passes `lights.won` as `u_won`, multiplies the glow gain by `lights.glow`, builds the glow mesh with
// `lights.shells` (rebuilt when a level crosses a 1/32 step), passes `u_motion` 0 under Reduce Motion or Reduce
// Flashing, and blends the fallback's not-won and won colours by `lights.won` (rebuilt when it crosses a tenth). Nil
// lights draw the snapshot's levels at once.
```

Experience (`ErosionPainterExperience`, internal): `ErosionPainterPresenter.feedback` (`ExperienceFeedback.shared`
by default), `feedbackLog`, `lights`, `sound`, `route(_:)`, `setSound(on:)`, `controlsAppeared()`,
`controlsDisappeared()`, `sceneActive(_:)`, `summaryText`; `ErosionPainterSound` (`setWanted`, `setOnScreen`,
`setActive`, `offer(_:)`, `audition(_:)`, `shouldPlay`) over `AmbientLoopPlayer` and `SoundEffectPlayer` seams;
`ErosionPainterControls.readableWidth` 520; `ErosionPainterMirror.refusalText(code:)` forwards to the feedback plan.
