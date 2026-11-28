# API contract: R02-G22-06 (MyceliumArchitectCore additions, in Core/Presentation)

```swift
public struct MyceliumArchitectFeedbackPlan: Sendable, Equatable {
    public let text: String?; public let kind: AnnouncementKind?; public let haptic: HapticKind?
    public let trigger: String                                 // control, bare refusal code, "hint" or "level"
    public init(text: String?, kind: AnnouncementKind?, haptic: HapticKind?, trigger: String); public static let none
    public static let rulePrefix: String                       // "action.rule."
    public static func after(old: MyceliumArchitectExperienceCore, new: MyceliumArchitectExperienceCore) -> Self
    public static func refused(code: String) -> Self           // rejection + error; sentences of clarification Q1
    public static func refusalText(code: String) -> String     // the same sentence for the panel (prefix read)
    public static func hint(text: String) -> Self               // a revealed hint: state, no haptic
    public static func summaryText(core: MyceliumArchitectExperienceCore, cursor: MyceliumArchitectCell) -> String
    public static func terminalsReached(_ play: MyceliumArchitectPlay) -> Int
    public static func modeName(_ mode: MyceliumArchitectMode) -> String }  // campaign, practice or daily
public struct MyceliumArchitectLights: Sendable, Equatable {
    public static let normalDuration = 0.15, reducedFlashDuration = 0.45
    public static let glowPlaying = 0.7, glowWon = 1.0, glowFailed = 0.35
    public init(reducedFlash: Bool)
    public private(set) var glow: Double; public private(set) var won: Double
    public private(set) var shells: [MyceliumArchitectShellKey: Double]   // root, terminal t, bloom at cell c; 0 … 1
    public mutating func settle(to snapshot: MyceliumArchitectSceneSnapshot)
    public mutating func step(toward snapshot: MyceliumArchitectSceneSnapshot, elapsed: Double)
    public var isSettled: Bool
    public static func maxHalfRangeCrossingsPerSecond(_ samples: [[Double]], frameRate: Double) -> Double
    public static func shortestHalfRangeChange(_ samples: [[Double]], frameRate: Double) -> Double }
public enum MyceliumArchitectShellKey: Sendable, Hashable { case root, terminal(Int), bloom(MyceliumArchitectCell) }
public struct MyceliumArchitectPartial: Sendable, Equatable { public let frequency: Double; public let gain: Double }
public struct MyceliumArchitectAudition: Sendable, Equatable {
    public let partials: [MyceliumArchitectPartial]
    public static let duration = 0.6, baseHertz = 220.0, toneGain = 0.04, fifthRatio = 1.5, beatHertz = 3.0
    public static let maxColumn = 7
    public static func step(column: Int) -> Int               // 2 × min(column, 7) (column clamped ≥ 0), 0 … 14
    public static func tone(column: Int) -> Double            // 220 Hz × 2^(step / 12)
    public static func canChange(_ cell: MyceliumArchitectCell, play: MyceliumArchitectPlay) -> Bool
    public static func of(column: Int, canChange: Bool) -> MyceliumArchitectAudition }
public enum MyceliumArchitectSoundRecipe {
    public static func rootStep(actionsLeft: Int, budget: Int) -> Int          // 0 … 3, integer comparisons
    public static func reachedQuarters(_ play: MyceliumArchitectPlay) -> Int   // ⌊4 × t / n⌋, 0 … 4
    public static func weightShare(_ play: MyceliumArchitectPlay) -> Double    // min(weight, limit) / limit; 0 at 0
    public static func loopSeconds(play: MyceliumArchitectPlay) -> Int         // 4 … 16, whole cycles
    public static func recipe(play: MyceliumArchitectPlay) -> AmbientLoopRecipe }
extension MyceliumArchitectSceneGeometry {
    public static func glow(_ snapshot: MyceliumArchitectSceneSnapshot, tier: MyceliumArchitectTier,
                            shells: [MyceliumArchitectShellKey: Double]?) -> Mesh   // nil: today's factors, bit for bit
    public static func glowPart(…, shells: [MyceliumArchitectShellKey: Double]?) }  // same rule on the existing part
// The scene passes `lights.won` as `u_won`, multiplies the glow gain by `lights.glow`, builds the glow mesh with
// `lights.shells` (rebuilt when a level crosses a 1/32 step), passes `u_motion` 0 under Reduce Motion or Reduce
// Flashing, and blends the fallback's not-won and won colours by `lights.won` (rebuilt when it crosses a tenth). Nil
// lights draw the snapshot's levels at once.
```

Experience (`MyceliumArchitectExperience`, internal): `MyceliumArchitectPresenter.feedback` (`ExperienceFeedback.shared`
by default), `feedbackLog`, `lights`, `sound`, `route(_:)`, `setSound(on:)`, `controlsAppeared()`,
`controlsDisappeared()`, `sceneActive(_:)`, `summaryText`; `MyceliumArchitectSound` (`setWanted`, `setOnScreen`,
`setActive`, `offer(_:)`, `audition(_:)`, `shouldPlay`) over `AmbientLoopPlayer` and `SoundEffectPlayer` seams;
`MyceliumArchitectControls.readableWidth` 520; `MyceliumArchitectMirror.refusalText(code:)` forwards to the feedback plan.
