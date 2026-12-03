# Contract: guide, progress and clues (R03-G01-07)

Public surface of `HarmonicHelixCore`, `HarmonicHelixScene` and `HarmonicHelixExperience` added by this feature.
Proposals until built; field rules are in [data-model.md](../data-model.md).

## Core

```swift
public struct HelixProgress: Sendable, Equatable {
    public static let schema: Int                       // 1
    public static let maxBytes: Int                     // 16_384
    public static let fresh: HelixProgress
    public let solved: [String]
    public let unaided: [String]
    public let cards: [String]
    public let tutorialStep: Int
    public let last: String?
    public func isOpen(_ number: Int) -> Bool
    public func open(_ id: String) -> Result<HelixProgress, HelixOpenRefusal>
    public func recordSolve(_ id: String, unaided: Bool) -> HelixProgress
    public func markCardSeen(_ id: String) -> HelixProgress
    public func setTutorialStep(_ step: Int) -> HelixProgress
    public func encoded() -> Data
    public var digest: String                           // SHA-256 hex of encoded()
    public static func decode(_ data: Data) throws(HelixProgressError) -> HelixProgress
}

public enum HelixOpenRefusal: Error, Sendable, Equatable {
    case locked(previous: Int)
    case lockedBand(previous: Int, band: Int)
    case unknownLevel(String)
    public var text: String
}

public enum HelixProgressError: Error, Sendable, Equatable {
    case damaged, schema(Int), unknownLevel(String), duplicate(String)
    case unaidedNotSolved(String), cardNotAuthored(String), tutorialStep(Int), tooLarge
}

public struct HelixLevelList: Sendable, Equatable {
    public init(progress: HelixProgress)
    public let entries: [HelixLevelEntry]
    public var bands: [[HelixLevelEntry]]
    public var allSolved: Bool
}

public enum HelixTutorial {
    public static let contract: TutorialContract
    public static let cardLevels: [String]
    public static func text(stepID: String) -> String
    public static func restore(step: Int) -> TutorialContractProgress
    public static func instruction(progress: TutorialContractProgress, levelID: String, enabled: Bool) -> String?
    public static func ideaCard(levelID: String, progress: HelixProgress, enabled: Bool) -> String?
}

public enum HelixFeedback {
    public static func sentence(for status: HelixStatus) -> String
    public static func hint(level: Int, play: HarmonicHelixPlay) -> HelixHint
}
```

Refusal texts: `locked(previous: k)` → "Locked: solve level k first."; `lockedBand(previous: k, band: b)` → "Locked:
solve level k or 10 levels of band b."; `unknownLevel` → "No such level."

## Scene

```swift
public struct HelixClue: Sendable, Equatable {
    public let shape: ClueShape
    public let pattern: CluePattern
    public let name: String
}

public enum HelixClueSet {
    public static let darkening: Double                 // 0.45
    public static let antialias: Double                 // 0.08
    public static func clue(spiral: Int) -> HelixClue?
    public static func cell(for level: HarmonicHelixLevel) -> Double
    public static func fallbackLuminance(spiral: Int) -> Double
}

public struct HelixGuideSettings: Sendable, Equatable, Codable {
    public var tutorial: Bool                           // true
    public var clues: AccessibilityChoice               // .system
    public static let standard: HelixGuideSettings
}

public struct HelixComfort: Sendable, Equatable {
    public init(settings: HelixGuideSettings, shellReduceFlashing: AccessibilityChoice,
                shellReduceMotion: AccessibilityChoice, system: HelixSystemFlags)
    public let tutorial: Bool
    public let clues: Bool
    public let reduceFlashing: Bool
    public let reduceMotion: Bool
    public var cameraTransition: HelixCameraTransition  // .cut under Reduce Motion, else .glide(0.35)
    public var spinInterpolation: Bool                  // false under Reduce Motion
}

public enum HelixCelebration {
    public static func glowFactor(t: Double, reduced: Bool) -> Double
    public static func cue(_ cue: RejectCue, comfort: HelixComfort) -> HelixCuePresentation
}

extension HelixShading {
    public static func shade(_ partClass: HelixPartClass, role: SIMD3<Double>, normal: SIMD3<Double>,
                             toViewer: SIMD3<Double>, look: HelixLook, highlight: Double, clue: HelixClue?,
                             position: SIMD3<Double>, cell: Double) -> SIMD3<Double>
}
```

`AccessibilityChoice` comes from VisualCoreExperience, which the Scene target gains as a dependency.

## Experience (iOS)

```swift
public final class HarmonicHelixLevelListView: UIView {
    public init(list: HelixLevelList)
    public func update(_ list: HelixLevelList)
    public var onOpen: ((String) -> Void)?
    public var onRefused: ((HelixOpenRefusal) -> Void)?
}

public final class HarmonicHelixGuideView: UIView {
    public func show(instruction: String?, card: String?, feedback: String?)
    public func announce(_ text: String)
    public var onAcknowledge: (() -> Void)?
    public var onHint: (() -> Void)?
}

extension HarmonicHelixLitDrawing {
    public func setClues(level: HarmonicHelixLevel?, on: Bool)
    public func setCelebration(factor: Double)          // u_highlight on every spiral; 1 = off (research D8)
}
extension HarmonicHelixGeometryDrawing { public func setClueLightness(_ on: Bool) }
```

GLSL additions (lit): `out vec3 v_world` / `in vec3 v_world`; `uniform int u_clueShape; uniform int u_cluePattern;
uniform float u_clueOn; uniform float u_clueCell;` and the darkening term of research D2.
