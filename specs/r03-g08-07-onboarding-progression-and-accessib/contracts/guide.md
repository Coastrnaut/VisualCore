# Contract: shared clue shape words, Prism guide (R03-G08-07)

All types are `Sendable` and deterministic: no clock, random source or device read. Every public declaration has `///`
docs stating its range, cost and determinism. The shared progression, hint route, tutorial helpers, sentences,
comfort, views, surface clues and marks, clue uniform writer and framing of R03-G02-07 … R03-G07-07 are used as they
are.

## VisualCoreParameters — `ClueShapeWords.swift` (new, N1)

```swift
extension ClueShape {
    public var spokenName: String     // "circle", "square", "triangle", "diamond", "hexagon", "plus", "ring", "star"
}
extension SurfaceClueMark {
    public init(shape: ClueShape, pattern: CluePattern)   // name: "<shape word>, <pattern word>"
}
```

**Guarantees:** eight distinct non-empty words; the initialiser's name equals
`shape.spokenName + ", " + pattern.spokenName`.

**Adopters:** Bessel Fountain (`FountainClueSet.mark(_:)` returns `SurfaceClueMark(shape:pattern:)`) and Harmonic
Archipelago (its bridge marks use `SurfaceClueMark(shape:pattern:)`; `bridgeShapeNames` is removed or derived from
`spokenName`); their names, tests and pinned digests are unchanged.

## PhasePrismCore

```swift
public enum PrismLevelRules: LevelProgressRules { … }   // pp-001 … pp-100, r3-g08.progress
public typealias PrismProgress = LevelProgress<PrismLevelRules>
public typealias PrismLevelList = LevelList<PrismLevelRules>
public enum PrismTutorial {
    public static let contract: TutorialContract            // phase-prism-basics
    public static let cardLevels: [String]
    public static func text(stepID: String) -> String
    public static func event(for action: PhasePrismAction) -> TutorialEvent?
    public static func restore(step: Int) -> TutorialContractProgress
    public static func instruction(progress: TutorialContractProgress, levelID: String, enabled: Bool) -> String?
    public static func ideaCard(levelID: String, progress: PrismProgress, enabled: Bool) -> String?
}
public enum PrismRingShortfall {
    public static func shortfall(ring: Int, level: PhasePrismLevel, setting: PrismSetting) -> Int?
}
public enum PrismHint: Sendable, Equatable { … }
public enum PrismGuideFeedback {
    public static let outOfMovesSentence: String           // GuideSentences.outOfMoves
    public static let nothingToAcknowledge: String         // GuideSentences.nothingToAcknowledge
    public static func isOutOfMoves(_ play: PhasePrismPlay) -> Bool
    public static func sentence(for play: PhasePrismPlay, level: PhasePrismLevel) -> String?   // nil while open
    public static func hint(level: PhasePrismLevel, play: PhasePrismPlay, ladderLevel: Int) -> PrismHint
    public static func hintSentence(_ hint: PrismHint) -> String
}
```

## PhasePrismScene

```swift
public enum PrismClueKind: Sendable, Equatable, Hashable {
    case packet(Int), ringFull, ringDim, cageDark, cageLit
}
public enum PrismClueSet {
    public static let packetCell: Double    // 0.10
    public static let ringCell: Double      // 0.06
    public static let cageCell: Double      // 0.05
    public static let antialias: Double     // 0.08
    public static let darkening: Double     // 0.45
    public static func mark(_ kind: PrismClueKind) -> SurfaceClueMark
    public static func cell(_ kind: PrismClueKind) -> Double
    public static func ringKinds(snapshot: PrismSceneSnapshot) -> [PrismClueKind]
    public static func cageKinds(snapshot: PrismSceneSnapshot) -> [PrismClueKind]
}
public enum PrismComfortMapping {
    refusalCue(_:), cue(_:comfort:), beat(_:comfort:), notice(cluesOn:fallbackActive:),
    notice(comfort:fallbackActive:), fallbackNotice            // GuideSentences.marksNeedRenderer("Crystal")
}
extension PrismShading {
    clueCoverage(kind: PrismClueKind?, position:, normal:) -> Double
    linear(…, highlight:, clueCoverage: Double) / color(…, highlight:, clueCoverage: Double)
}
extension PhasePrismInputMap {
    public static func ringShortfall(_ ring: Int, level:, setting:) -> String        // "short by 8 of 16" or ""
    public static func ringHint(_ ring: Int, level:, setting:) -> String?   // "Short by 8 of 16." or nil when full
    // the ring elements carry ringHint as ObjectControl.hint; their value, ringValue and ringReading are unchanged
}
```

## PhasePrismExperience (iOS)

`PhasePrismLitDrawing.setClues(_ on: Bool)` and `setCelebration(factor:)`; the program classes `cagesClueProgram` 11,
`sourcesClueProgram` 12, `ringsClueProgram` 13, `lightsClueProgram` 14, `cagesClueHighlightProgram` 15,
`sourcesClueHighlightProgram` 16 and `ringsClueHighlightProgram` 17 (`PRISM_CLUE`, with `PRISM_HIGHLIGHT` for
15 … 17) include `vc/clue3d.glsl` and declare `u_clueOn`, `u_clueCell`, `u_clueShape` and `u_cluePattern`; classes
0 … 10 are unchanged after preprocessing. `PhasePrismLevelListView` and `PhasePrismGuideView` are the shared views
with the prefix "pp".
