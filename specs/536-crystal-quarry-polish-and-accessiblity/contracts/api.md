# API contract: R02-G24-06 (CrystalQuarryCore additions, in Core/Presentation)

```swift
public struct CrystalQuarryFeedbackPlan: Sendable, Equatable {
    public let text: String?; public let kind: AnnouncementKind?; public let haptic: HapticKind?
    public let trigger: String                                 // control, bare refusal code, "hint" or "level"
    public init(text: String?, kind: AnnouncementKind?, haptic: HapticKind?, trigger: String); public static let none
    public static let rulePrefix: String                       // "action.rule."
    public static let defaultRefusalText: String               // "That action is not available now."
    public static let outcomeHold: Double                      // 0.5 s
    public static func after(old: CrystalQuarryExperienceCore, new: CrystalQuarryExperienceCore) -> Self
    public static func refused(code: String) -> Self           // rejection + error; sentences of clarification Q1
    public static func bareCode(_ code: String) -> String      // the prefix and "r02-g24." read off
    public static func refusalText(code: String) -> String     // the same sentence for the panel
    public static func hint(text: String) -> Self               // a revealed hint: state, no haptic
    public static func speaks(_ kind: AnnouncementKind, at time: Double, lastOutcomeAt: Double?) -> Bool
                                                               // false for state/rejection within outcomeHold
    public static func summaryText(core: CrystalQuarryExperienceCore, cursor: CrystalQuarryCell) -> String
    public static func targetsExposed(_ play: CrystalQuarryPlay) -> (exposed: Int, total: Int)  // target nodes only
    public static func progressTail(_ play: CrystalQuarryPlay) -> String
        // " t of n target gems exposed, energy e of E left, committing now would win (or would fail), a actions left."
    public static func planeValue(_ play: CrystalQuarryPlay) -> String    // "plane i of P, <plane words>"
    public static func modeName(_ mode: CrystalQuarryMode) -> String      // campaign, practice or daily
    public static func control(of kind: CrystalQuarryRecord.Kind) -> String? }
public struct CrystalQuarryFeedbackEntry: Sendable, Equatable {
    public let kind: AnnouncementKind?; public let text: String?; public let haptic: HapticKind?
    public let trigger: String
    public init(_ plan: CrystalQuarryFeedbackPlan) }
public struct CrystalQuarryLights: Sendable, Equatable {
    public static let normalDuration = 0.15, reducedFlashDuration = 0.45
    public static let glowPlaying = 0.7, glowWon = 1.0, glowFailed = 0.35
    public init(reducedFlash: Bool)
    public private(set) var glow: Double; public private(set) var won: Double
    public private(set) var shells: [CrystalQuarryShellKey: Double]   // gem node i, seam i, fracture i; 0 … 1
    public mutating func settle(to snapshot: CrystalQuarrySceneSnapshot)
    public mutating func step(toward snapshot: CrystalQuarrySceneSnapshot, elapsed: Double)
    public var isSettled: Bool
    public static func maxHalfRangeCrossingsPerSecond(_ samples: [[Double]], frameRate: Double) -> Double
    public static func shortestHalfRangeChange(_ samples: [[Double]], frameRate: Double) -> Double }
public enum CrystalQuarryShellKey: Sendable, Hashable { case gem(Int), seam(Int), fracture(Int) }
public struct CrystalQuarryPartial: Sendable, Equatable { public let frequency: Double; public let gain: Double }
public struct CrystalQuarryAudition: Sendable, Equatable {
    public let partials: [CrystalQuarryPartial]
    public static let duration = 0.6, baseHertz = 220.0, toneGain = 0.04, fifthRatio = 1.5, beatHertz = 3.0
    public static let semitonesPerColumn = 2, maxColumn = 7
    public static func step(column: Int) -> Int               // 2 × min(column, 7) (column clamped ≥ 0), 0 … 14
    public static func tone(column: Int) -> Double            // 220 Hz × 2^(step / 12)
    public static func canAct(_ cell: CrystalQuarryCell, play: CrystalQuarryPlay) -> Bool
                                                               // playing, and split(p, selected) or lift(p) legal
    public static func of(column: Int, canAct: Bool) -> CrystalQuarryAudition }
public enum CrystalQuarrySoundRecipe {
    public static let rootHertz = 110, baseAmplitude = 0.6, baseGain = 0.2
    public static func rootStep(actionsLeft: Int, budget: Int) -> Int          // 0 … 3, integer comparisons
    public static func reachedQuarters(_ play: CrystalQuarryPlay) -> Int    // ⌊4 × t / n⌋ of target gems, 0 … 4
    public static func energyShare(_ play: CrystalQuarryPlay) -> Double     // max(e, 0) / E; 0 when e ≤ 0
    public static func loopSeconds(play: CrystalQuarryPlay) -> Int          // 4 … 16, whole cycles
    public static func recipe(play: CrystalQuarryPlay) -> AmbientLoopRecipe }
extension CrystalQuarrySceneGeometry {
    public static func glowKeys(_ snapshot: CrystalQuarrySceneSnapshot) -> [CrystalQuarryShellKey]  // drawing order
    public static func glow(_ snapshot: CrystalQuarrySceneSnapshot, tier: CrystalQuarryTier,
                            shells: [CrystalQuarryShellKey: Double]?) -> Mesh   // nil: today's factors, bit for bit
    public static func glowPart(_ snapshot: CrystalQuarrySceneSnapshot, tier: CrystalQuarryTier,
                                shells: [CrystalQuarryShellKey: Double]?) -> CrystalQuarryColouredMesh }
// The scene passes `lights.won` × `wonLight(won: true, limit:)` as `u_won` to both programs, multiplies the glow gain
// by `lights.glow`, builds the glow mesh with `lights.shells` (only the glow mesh rebuilt when a level crosses a 1/32
// step, the set of shells changes or the lights settle) and passes `u_motion` 0 under Reduce Motion or Reduce
// Flashing; the presenter passes `reduceMotion || reduceFlashing` to `snapshot(time:reduceMotion:)`. The fallback is
// unchanged (no blaze or glow). Nil lights draw the snapshot's levels at once.
```

Experience (`CrystalQuarryExperience`, internal): `CrystalQuarryPresenter.feedback` (`ExperienceFeedback.shared`
by default), `feedbackClock` (`CACurrentMediaTime` by default), `feedbackLog` (`[CrystalQuarryFeedbackEntry]`, at
most 256), `lights`, `sound`, `route(_:)`, `setSound(on:)`, `controlsAppeared()`, `controlsDisappeared()`,
`sceneActive(_:)`, `summaryText`; `CrystalQuarrySound` (`setWanted`, `setOnScreen`, `setActive`, `offer(_:)`,
`audition(_:)`, `shouldPlay`) over `AmbientLoopPlayer` and `SoundEffectPlayer` seams; `CrystalQuarryBoardScene.lights`;
`CrystalQuarryControls.readableWidth` 520; `CrystalQuarryMirror.refusalText(code:)` forwards to the feedback plan.
