# Contract: hue clue uniforms, Spires guide (R03-G05-07)

All types are `Sendable` (the uniform writer is `@MainActor`) and deterministic: no clock, random source or device
read. Every public declaration has `///` docs stating its range, cost and determinism. The shared progression,
comfort, views, hue glyph clues and framing of R03-G02-07, R03-G03-07 and R03-G04-07 are used as they are.

## VisualCoreRendering — `HueClueUniforms.swift` (new, iOS)

```swift
public enum HueClueUniforms {
    public static let on: String = "u_clues"
    public static let cell: String = "u_clueCell"
    public static let antialias: String = "u_clueAA"
    public static let darkening: String = "u_clueDark"
    public static let rootShape: String = "u_clueShape"
    public static let rootPattern: String = "u_cluePattern"
    @MainActor public static func write(_ program: ShaderProgram, on: Bool, cell: Double, antialias: Double,
                                        darkening: Double, root: HueGlyphClue?)
}
```

**Guarantees:** every call writes all six uniforms (`setIfPresent`) in the order above, so no draw inherits the
previous draw's clue; `u_clues` is 1 only for `on` with a finite cell > 0; the root's shape and pattern are their raw
values or −1. `PrismSymphonyShaders.setClue(_:on:root:)` delegates with `PrismClueSet.cell`, `antialias` and
`darkening`, and its writes are unchanged.

## ColorAlchemySpiresCore

```swift
public enum SpireLevelRules: LevelProgressRules { … }
public typealias SpireProgress = LevelProgress<SpireLevelRules>
public typealias SpireLevelList = LevelList<SpireLevelRules>
public enum SpireTutorial {
    public static let contract: TutorialContract            // color-alchemy-spires-basics
    public static func text(stepID: String) -> String
    public static func event(for action: ColorAlchemySpiresAction, after state: ColorAlchemySpiresState,
                             levelID: String) -> TutorialEvent?
    public static func restore(step: Int) -> TutorialContractProgress
    public static func instruction(progress: TutorialContractProgress, levelID: String, enabled: Bool) -> String?
    public static func ideaCard(levelID: String, progress: SpireProgress, enabled: Bool) -> String?
}
public enum SpireHint: Sendable, Equatable { … }
public enum SpireGuideFeedback {
    public static func sentence(for status: SpireStatus, level: ColorAlchemySpiresLevel,
                                stacks: SpireStacks) -> String?   // nil while playing
    public static func hint(level: ColorAlchemySpiresLevel, play: ColorAlchemySpiresPlay,
                            ladderLevel: Int) -> SpireHint
    public static func hintSentence(_ hint: SpireHint, level: ColorAlchemySpiresLevel) -> String
}
```

## ColorAlchemySpiresScene

```swift
public enum SpireClueSet {
    public static let cell: Double          // 0.09
    public static let antialias: Double     // 0.08
    public static let darkening: Double     // 0.45
    public static func clue(hue: Int) -> HueGlyphClue?
    public static func carriesClue(_ partClass: SpirePartClass) -> Bool
}
public enum SpireComfortMapping {
    refusalCue(_:), cue(_:comfort:), beat(_:comfort:), notice(cluesOn:fallbackActive:),
    notice(comfort:fallbackActive:), fallbackNotice
}
extension SpireShading {
    clueCoverage(_ partClass:, position:, normal:, hue: Int) -> Double
    linear(…, highlight:, clueCoverage: Double) / color(…, highlight:, clueCoverage: Double)
}
extension ColorAlchemySpiresInputMap {
    public static func beamPassages(_ cell: Int, level:, stacks:) -> String   // "beams: …" or ""
    // cellValue appends "; " + beamPassages when it is not empty
}
```

## ColorAlchemySpiresExperience (iOS)

`ColorAlchemySpiresLitDrawing.setClues(_ on: Bool)` and `setCelebration(factor:)`; the program classes
`beamClueProgram` 7 and `beamHighlightClueProgram` 8 (`CAS_CLUE`, with `CAS_HIGHLIGHT` for 8) include
`vc/hueclue.glsl` and declare the six clue uniforms; classes 0 … 6 are unchanged after preprocessing.
`ColorAlchemySpiresLevelListView` and `ColorAlchemySpiresGuideView` are the shared views with the prefix "cas".
