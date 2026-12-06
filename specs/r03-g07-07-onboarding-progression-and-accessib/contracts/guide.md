# Contract: shared surface clue mark, Fountain guide (R03-G07-07)

All types are `Sendable` and deterministic: no clock, random source or device read. Every public declaration has `///`
docs stating its range, cost and determinism. The shared progression, hint route, tutorial helpers, sentences,
comfort, views, surface clues, clue uniform writer and framing of R03-G02-07 … R03-G06-07 are used as they are.

## VisualCoreParameters — `SurfaceClueMark.swift` (new, L1)

```swift
public struct SurfaceClueMark: Sendable, Equatable {
    public let shape: ClueShape
    public let pattern: CluePattern
    public let name: String
    public init(shape: ClueShape, pattern: CluePattern, name: String)
}
extension CluePattern {
    public var spokenName: String          // "solid", "stripes", "dots", "crosshatch"
}
```

**Guarantees:** unchecked value; equality is field equality.

**Adopters:** Harmonic Helix (`public typealias HelixClue = SurfaceClueMark`), Ripple Clockwork (`ClockClue`) and
Harmonic Archipelago (`ArchipelagoClue`, whose internal `ArchipelagoClueSet.patternName` returns `spokenName`);
their call sites, names, tests and pinned digests are unchanged.

## BesselFountainCore

```swift
public enum FountainLevelRules: LevelProgressRules { … }   // bf-001 … bf-100, r3-g07.progress
public typealias FountainProgress = LevelProgress<FountainLevelRules>
public typealias FountainLevelList = LevelList<FountainLevelRules>
public enum FountainTutorial {
    public static let contract: TutorialContract            // bessel-fountain-basics
    public static let cardLevels: [String]
    public static func text(stepID: String) -> String
    public static func event(for action: BesselFountainAction) -> TutorialEvent?
    public static func restore(step: Int) -> TutorialContractProgress
    public static func instruction(progress: TutorialContractProgress, levelID: String, enabled: Bool) -> String?
    public static func ideaCard(levelID: String, progress: FountainProgress, enabled: Bool) -> String?
}
public enum FountainCrownSide: Sendable, Equatable {
    case reached, below(by: Int), above(by: Int)
    public static func side(of crown: Int, level: BesselFountainLevel, setting: FountainSetting) -> FountainCrownSide?
    public static func sides(level: BesselFountainLevel, setting: FountainSetting) -> [FountainCrownSide]
}
public enum FountainHint: Sendable, Equatable { … }
public enum FountainGuideFeedback {
    public static let outOfMovesSentence: String           // GuideSentences.outOfMoves
    public static let nothingToAcknowledge: String         // GuideSentences.nothingToAcknowledge
    public static func sentence(for status: FountainStatus, level: BesselFountainLevel,
                                setting: FountainSetting) -> String?   // nil while playing
    public static func hint(level: BesselFountainLevel, play: BesselFountainPlay, ladderLevel: Int) -> FountainHint
    public static func hintSentence(_ hint: FountainHint, level: BesselFountainLevel) -> String
}
```

## BesselFountainScene

```swift
public enum FountainClueState: Sendable, Equatable, CaseIterable {
    case crownReached, crownBelow, crownAbove, lidClear, lidTouched
}
public enum FountainClueSet {
    public static let crownCell: Double     // 0.10
    public static let slabCell: Double      // 0.15
    public static let antialias: Double     // 0.08
    public static let darkening: Double     // 0.45
    public static func mark(_ state: FountainClueState) -> SurfaceClueMark
    public static func crownStates(level: BesselFountainLevel, setting: FountainSetting) -> [FountainClueState]
    public static func slabStates(level: BesselFountainLevel, setting: FountainSetting) -> [FountainClueState]
}
public struct FountainClueUniforms: Sendable, Equatable {
    public static let crownSideUniform: String   // "u_crownSide"
    public static let crownCount: Int            // 17
    public let crownSide: [Float]                // 0 reached, 1 below, 2 above; exactly 17 entries
    public init(level: BesselFountainLevel, setting: FountainSetting)
}
public enum FountainComfortMapping {
    refusalCue(_:), target(_:), cue(_:comfort:), beat(_:comfort:), notice(cluesOn:fallbackActive:),
    notice(comfort:fallbackActive:), fallbackNotice            // GuideSentences.marksNeedRenderer("Crown")
}
extension FountainShading {
    clueCoverage(_ role:, position:, normal:, state: FountainClueState?) -> Double
    linear(…, highlight:, clueCoverage: Double) / color(…, highlight:, clueCoverage: Double)
}
extension BesselFountainInputMap {
    public static func crownDirection(_ crown: Int, level:, setting:) -> String   // "raise by 0.25" or "" when reached
    public static func crownAccessibilityValue(_ crown: Int, level:, setting:) -> String  // crownValue, direction
    // the crown elements use crownAccessibilityValue; crownValue (the tap reading) is unchanged
}
```

## BesselFountainExperience (iOS)

`BesselFountainLitDrawing.setClues(_ on: Bool)` and `setCelebration(factor:)`; the program classes
`crownsClueProgram` 10, `lidsClueProgram` 11, `crownsClueHighlightProgram` 12 and `lidsClueHighlightProgram` 13
(`FOUNTAIN_CLUE`, with `FOUNTAIN_HIGHLIGHT` for 12 and 13) include `vc/clue3d.glsl` and declare `u_clueOn`,
`u_clueCell` and, for crowns, `u_crownSide[17]`; classes 0 … 9 are unchanged after preprocessing.
`BesselFountainLevelListView` and `BesselFountainGuideView` are the shared views with the prefix "bf".
