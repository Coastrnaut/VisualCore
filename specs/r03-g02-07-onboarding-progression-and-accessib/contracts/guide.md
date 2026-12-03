# Contract: shared progression and comfort, Ripple guide (R03-G02-07)

All types are `Sendable`, deterministic and free of clocks, random sources and device reads. `///` docs state
range, cost and determinism on every public declaration.

## VisualCoreSimulation — `LevelProgression.swift`

```swift
public protocol LevelProgressRules: Sendable {
    static var idPrefix: String { get }          // "hh-", "rc-"; ids are prefix + 3 digits
    static var levelCount: Int { get }           // 100
    static var perBand: Int { get }              // 20
    static var bandOpening: Int { get }          // 10
    static var finishedStep: Int { get }         // 4
    static var cardIDs: [String] { get }         // sorted
    static var reasonCode: String { get }        // "r3-g01.progress", "r3-g02.progress"
    static var completeHeader: String { get }    // "Every braid threaded", "Every clockwork in time"
}
public enum LevelOpenRefusal: Error, Sendable, Equatable {
    case locked(previous: Int); case lockedBand(previous: Int, band: Int); case unknownLevel(String)
    public var text: String
}
public enum LevelProgressError: Error, Sendable, Equatable {
    case damaged, schema(Int), unknownLevel(String), duplicate(String), unaidedNotSolved(String),
         cardNotAuthored(String), tutorialStep(Int), tooLarge
}
public struct LevelProgress<Rules: LevelProgressRules>: Sendable, Equatable {
    public static var schema: Int { get }        // 1
    public static var maxBytes: Int { get }      // 16_384
    public static var fresh: LevelProgress { get }
    public static func id(of number: Int) -> String
    public static func number(of id: String) -> Int?
    public static func band(of number: Int) -> Int
    public let solved: [String], unaided: [String], cards: [String], tutorialStep: Int, last: String?
    public func isOpen(_ number: Int) -> Bool
    public func open(_ id: String) -> Result<LevelProgress, LevelOpenRefusal>
    public func recordSolve(_ id: String, unaided: Bool) -> LevelProgress
    public func markCardSeen(_ id: String) -> LevelProgress
    public func setTutorialStep(_ step: Int) -> LevelProgress
    public func encoded() -> Data
    public var digest: String
    public static func decode(_ data: Data) throws(LevelProgressError) -> LevelProgress
}
public enum LevelState: String, Sendable, Equatable { case locked, open, solved }
public struct LevelListEntry: Sendable, Equatable {
    public let id: String, number: Int, band: Int, state: LevelState, unaided: Bool
    public var accessibilityLabel: String        // "Level 23, band 2, solved, unaided"
}
public struct LevelList<Rules: LevelProgressRules>: Sendable, Equatable {
    public static var completeHeader: String { get }
    public let entries: [LevelListEntry]
    public init(progress: LevelProgress<Rules>)
    public var bands: [[LevelListEntry]]
    public var allSolved: Bool
}
public struct HintLadder: Sendable, Equatable {
    public static let maximumLevel: Int          // 3
    public private(set) var level: Int           // 0 … 3
    public private(set) var aided: Bool
    public init()
    public func advanced() -> HintLadder         // level + 1 (max 3); aided once level 3 is reached
    public func reset() -> HintLadder            // level 0, aided kept
}
```

Encoding (byte for byte the R03-G01-07 form):
`{"cards":[…],"last":"<id>"|null,"schema":1,"solved":[…],"tutorialStep":n,"unaided":[…]}`.

## VisualCoreExperience — `GuideComfort.swift`

```swift
public struct GuideSettings: Sendable, Equatable, Codable {
    public var tutorial: Bool; public var clues: AccessibilityChoice; public static let standard: GuideSettings
    public init(tutorial: Bool = true, clues: AccessibilityChoice = .system)
}
public struct GuideSystemFlags: Sendable, Equatable { differentiateWithoutColor, reduceMotion, reduceFlashing,
    colorVisionStandard; public static let standard; public init(…) }
public enum GuideCameraTransition: Sendable, Equatable { case cut; case glide(Double) }
public struct GuideComfort: Sendable, Equatable {
    public static let glideSeconds: Double       // 0.35
    public let tutorial: Bool, clues: Bool, reduceFlashing: Bool, reduceMotion: Bool
    public init(settings: GuideSettings, shellReduceFlashing: AccessibilityChoice,
                shellReduceMotion: AccessibilityChoice, system: GuideSystemFlags)
    public var cameraTransition: GuideCameraTransition
    public var spinInterpolation: Bool
}
public enum GuideRefusalCue: Sendable, Equatable { case shake, lock, flashBudget, none }
public enum GuideCuePresentation: Sendable, Equatable {
    case shake(Double), wobble(Double), pulse, outlinedCounter(Double), none
}
public enum GuideCelebration {
    // pulseGain 0.6, riseSeconds 0.15, fallEndSeconds 0.6, reducedGain 0.25, reducedSeconds 1.0,
    // shakeSeconds 0.25, wobbleSeconds 0.25, outlineSeconds 1.0
    public static func glowFactor(t: Double, reduced: Bool) -> Double
    public static func cue(_ cue: GuideRefusalCue, comfort: GuideComfort) -> GuideCuePresentation
    // shake → .shake(0.25) | .none (Reduce Motion); lock → .wobble(0.25) | .none (Reduce Motion);
    // flashBudget → .pulse | .outlinedCounter(1.0) (Reduce Flashing); none → .none
}
```

## Harmonic Helix adoption

`HelixProgress = LevelProgress<HelixLevelRules>`, `HelixOpenRefusal = LevelOpenRefusal`,
`HelixProgressError = LevelProgressError`, `HelixLevelState = LevelState`, `HelixLevelEntry = LevelListEntry`,
`HelixLevelList = LevelList<HelixLevelRules>`, `HelixGuideSettings = GuideSettings`,
`HelixSystemFlags = GuideSystemFlags`, `HelixComfort = GuideComfort`, `HelixCameraTransition =
GuideCameraTransition`, `HelixCuePresentation = GuideCuePresentation`. `HelixCelebration` keeps its constants and
`glowFactor` (forwarding) and `cue(_ cue: RejectCue, comfort: HelixComfort)`. Every Helix test passes unchanged.

## Ripple Clockwork

```swift
public enum ClockLevelRules: LevelProgressRules            // "rc-", cards rc-021 … rc-082, "r3-g02.progress"
public typealias ClockProgress = LevelProgress<ClockLevelRules>
public typealias ClockLevelList = LevelList<ClockLevelRules>
public enum ClockTutorial {
    public static let contract: TutorialContract           // "ripple-clockwork-basics", 4 steps
    public static let cardLevels: [String]
    public static func text(stepID: String) -> String
    public static func restore(step: Int) -> TutorialContractProgress
    public static func instruction(progress: TutorialContractProgress, levelID: String, enabled: Bool) -> String?
    public static func ideaCard(levelID: String, progress: ClockProgress, enabled: Bool) -> String?
}
public enum ClockHintControl: Sendable, Equatable { case dial(Int), selector(Int) }
public enum ClockHint: Sendable, Equatable {
    case control(ClockHintControl), direction(ClockHintControl, forward: Bool)
    case dialTarget(dial: Int, step: Int), selectorTarget(selector: Int, ratio: Int, shifts: Int)
    case ready, notEnoughMoves, noAnswer, notFound, solvedAlready, failed(ClockFailure), none
    public var text: String
}
public enum ClockFeedback {
    public static func sentence(for status: ClockStatus) -> String?
    public static func hint(level: RippleClockworkLevel, play: RippleClockworkPlay, ladderLevel: Int) -> ClockHint
    public static let nothingToAcknowledge: String         // "Nothing to acknowledge."
}
public struct ClockClue: Sendable, Equatable { shape: ClueShape; pattern: CluePattern; name: String }
public enum ClockClueSet {
    public static let darkening: Double                    // 0.45
    public static let antialias: Double                    // 0.08
    public static func node(order: Int) -> ClockClue?      // 0 … 3
    public static let capsule: ClockClue
    public static func gear(dial: Int) -> ClockClue?       // 0 … 2
    public static func cell(nodeRadius:) / cell(capsuleRadius:) / cell(ringTubeRadius:) -> Double
    public static func fallbackLuminance(_ kind: ClockPartKind) -> Double?
}
public enum ClockComfortMapping {
    public static func cue(_ cue: RejectCue, comfort: GuideComfort) -> GuideCuePresentation
    public static func previewStepTicks(comfort: GuideComfort) -> Int      // 16 | 1
}
```

Hint texts: control "Work on dial d." / "Work on selector k."; direction "Turn dial d forward." / "… back." /
"Shift selector k faster." / "… slower."; targets per research D7; ready "The clockwork is ready: press Check.";
notEnoughMoves "Not enough moves left to reach an answer: undo or restart."; noAnswer "No answer was found in time:
try undo or restart."; notFound "This clockwork has no answer."; solvedAlready "The clockwork is solved.".

## iOS (Ripple)

- `RippleClockworkShaders`: `v_world`, `u_clueOn`, `u_clueShape`, `u_cluePattern`, `u_clueCell`; darkening before
  clamp and encode; clues off → bit-identical R03-G02-05 output.
- `RippleClockworkLitDrawing.setClues(_ clues: [ClockPartKind: …])` per part; `GeometryDrawing` fallback lightness.
- `RippleClockworkLevelListView(list:progress:)`, `update(_:progress:)`, 44-pt cells, `onOpen`, refusal
  announcement; `RippleClockworkGuideView`: instruction, idea card, feedback, hint button ("Hint", value = level).
