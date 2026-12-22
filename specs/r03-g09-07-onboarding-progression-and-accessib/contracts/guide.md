# Contract: shared counted phrase, Polar guide (R03-G09-07)

All types are `Sendable` and deterministic: no clock, random source or device read. Every public declaration has `///`
docs stating its range, cost and determinism. The shared progression, hint route, tutorial helpers, sentences,
comfort, views, surface clues and marks, clue uniform writer and framing of R03-G02-07 … R03-G08-07 are used as they
are.

## VisualCoreSimulation — `GuideSentences.swift` (edited, N1)

```swift
extension GuideSentences {   // inside the existing enum
    public static func counted(_ count: Int, _ noun: String, plural: String? = nil) -> String
    // counted(1, "step") == "1 step"; counted(3, "step") == "3 steps"; counted(2, "child", plural: "children")
}
```

**Guarantees:** the result is the count's decimal digits, one space and the noun (count 1) or the plural (otherwise).

**Adopters:** the level-3 hint sentences of Bessel Fountain, Gradient Locksmith, Harmonic Archipelago, Color Alchemy
Spires, Phase Prism, Ripple Clockwork and Prism Symphony build "(… )" around `GuideSentences.counted`; their sentences,
tests and pinned digests are unchanged.

## PolarWaveglassCore

```swift
public enum PolarLevelRules: LevelProgressRules { … }   // pw-001 … pw-100, r3-g09.progress
public typealias PolarProgress = LevelProgress<PolarLevelRules>
public typealias PolarLevelList = LevelList<PolarLevelRules>
public enum PolarTutorial {
    public static let contract: TutorialContract            // polar-waveglass-basics
    public static let cardLevels: [String]
    public static func text(stepID: String) -> String
    public static func event(for action: PolarWaveglassAction) -> TutorialEvent?
    public static func restore(step: Int) -> TutorialContractProgress
    public static func instruction(progress: TutorialContractProgress, levelID: String, enabled: Bool) -> String?
    public static func ideaCard(levelID: String, progress: PolarProgress, enabled: Bool) -> String?
}
extension PolarTutorial: PuzzleTutorialText {}
public enum PolarHint: Sendable, Equatable { … }
public enum PolarGuideFeedback {
    public static let outOfMovesSentence: String           // GuideSentences.outOfMoves
    public static let nothingToAcknowledge: String         // GuideSentences.nothingToAcknowledge
    public static func isOutOfMoves(_ play: PolarWaveglassPlay) -> Bool
    public static func sentence(for play: PolarWaveglassPlay) -> String?   // nil while open with moves left
    public static func hint(level: PolarWaveglassLevel, play: PolarWaveglassPlay, ladderLevel: Int) -> PolarHint
    public static func hintSentence(_ hint: PolarHint) -> String
    public static func degrees(_ steps: Int) -> String     // "15°" for 1
}
```

## PolarWaveglassScene

```swift
public enum PolarClueKind: Sendable, Equatable, Hashable {
    case beadHeld, beadMisplaced, beadStray, gateHolds, gateOpen, shardClear, shardCrossed
}
public enum PolarClueSet {
    public static let beadCell: Double      // 0.16
    public static let gateCell: Double      // 0.07
    public static let shardCell: Double     // 0.06
    public static let antialias: Double     // 0.08
    public static let darkening: Double     // 0.45
    public static func mark(_ kind: PolarClueKind) -> SurfaceClueMark
    public static func cell(_ kind: PolarClueKind) -> Double
    public static func beadKinds(snapshot: PolarSceneSnapshot, level: PolarWaveglassLevel) -> [PolarClueKind]
    public static func gateKinds(snapshot: PolarSceneSnapshot) -> [PolarClueKind]
    public static func shardKinds(snapshot: PolarSceneSnapshot) -> [PolarClueKind]
}
public enum PolarComfortMapping {
    refusalCue(_: ActionRejected.Cue), cue(_:comfort:), beat(_:comfort:), notice(cluesOn:fallbackActive:),
    notice(comfort:fallbackActive:), fallbackNotice            // GuideSentences.marksNeedRenderer("Iris")
}
extension WaveglassShading {
    clueCoverage(kind: PolarClueKind?, position:, normal:) -> Double
    linear(…, highlight:, clueCoverage: Double)                 // × (1 − 0.45 · coverage) after the class cap
}
extension PolarWaveglassInputMap {
    public static func gateHint(_ gate: Int, snapshot: PolarSceneSnapshot) -> String?
    // the gate elements carry gateHint as ObjectControl.hint; their value, gateValue and gateReading are unchanged;
    // degrees(_:) forwards to PolarGuideFeedback.degrees(_:)
}
```

## PolarWaveglassExperience (iOS)

`PolarWaveglassLitDrawing.setClues(_ on: Bool)` and `setCelebration(factor:)`; the program classes `shardsClueProgram`
11, `gatesClueProgram` 12, `rimClueProgram` 13, `shardsClueHighlightProgram` 14, `gatesClueHighlightProgram` 15 and
`rimClueHighlightProgram` 16 (`PW_CLUE`, with `PW_HIGHLIGHT` for 14 … 16) include `vc/clue3d.glsl` and declare
`u_clueOn`, `u_clueCell`, `u_clueShape` and `u_cluePattern`; classes 0 … 10 are unchanged after preprocessing.
`PolarWaveglassLevelListView` and `PolarWaveglassGuideView` are the shared views with the prefix "pw".
