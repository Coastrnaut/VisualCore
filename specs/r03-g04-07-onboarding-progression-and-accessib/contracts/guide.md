# Contract: aspect-aware framing, clue uniforms, Archipelago guide (R03-G04-07)

All types are `Sendable` (the uniform writer is `@MainActor`) and deterministic: no clock, random source or device
read. Every public declaration has `///` docs stating its range, cost and determinism. The shared progression,
comfort, views and clues of R03-G02-07 and R03-G03-07 are used as they are.

## VisualCoreScenes — `SphereFraming.swift` (additions)

```swift
extension SphereFraming {
    public static func authoredDistance(radius: Double, aspect: Double) -> Double
    public static func authoredCamera(centre: Vec3, radius: Double, aspect: Double) -> OrbitCamera
    public static func orbitLimits(centre: Vec3, radius: Double, aspect: Double) -> OrbitLimits
    public static let maximumAuthoredDistance: Double   // 550,000
    public static let minimumAspect: Double             // 0.25
    public static func adaptedAspect(_ aspect: Double) -> Double?   // nil unless finite, > 0 and < 1
}
```

**Guarantees:** for a ≥ 1, a not finite or a ≤ 0 the results equal the two-argument functions bit for bit; the
limits always validate and contain the camera; the distance is monotone non-increasing in a.

## VisualCoreRendering — `SurfaceClueUniforms.swift` (new, iOS)

```swift
public enum SurfaceClueUniforms {
    public static let on: String = "u_clueOn"
    public static let shape: String = "u_clueShape"
    public static let pattern: String = "u_cluePattern"
    public static let cell: String = "u_clueCell"
    @MainActor public static func write(_ program: ShaderProgram, shape: ClueShape?, pattern: CluePattern,
                                        cell: Double)
}
```

**Guarantees:** every call writes all four uniforms (`setIfPresent`), so no draw inherits the previous draw's clue.

## HarmonicArchipelagoCore

```swift
public enum ArchipelagoLevelRules: LevelProgressRules { … }
public typealias ArchipelagoProgress = LevelProgress<ArchipelagoLevelRules>
public typealias ArchipelagoLevelList = LevelList<ArchipelagoLevelRules>
public enum ArchipelagoTutorial {
    public static let contract: TutorialContract            // harmonic-archipelago-basics
    public static func text(stepID: String) -> String
    public static func event(for action: HarmonicArchipelagoAction) -> TutorialEvent?
    public static func restore(step: Int) -> TutorialContractProgress
    public static func instruction(progress: TutorialContractProgress, levelID: String, enabled: Bool) -> String?
    public static func ideaCard(levelID: String, progress: ArchipelagoProgress, enabled: Bool) -> String?
}
public enum ArchipelagoHint: Sendable, Equatable { … }
public enum ArchipelagoGuideFeedback {
    public static func sentence(for status: ArchipelagoStatus, level: HarmonicArchipelagoLevel,
                                 settings: ArchipelagoSettings) -> String?   // nil while playing
    public static func hint(level: HarmonicArchipelagoLevel, play: HarmonicArchipelagoPlay,
                            ladderLevel: Int) -> ArchipelagoHint
    public static func hintSentence(_ hint: ArchipelagoHint) -> String
}
```

## HarmonicArchipelagoScene

```swift
public struct ArchipelagoClue: Sendable, Equatable { shape, pattern, name }
public enum ArchipelagoClueSet {
    public static func clue(kind: ArchipelagoPartKind, index: Int, level: HarmonicArchipelagoLevel,
                            settings: ArchipelagoSettings) -> (clue: ArchipelagoClue, cell: Double)?
}
public enum ArchipelagoComfortMapping {
    refusalCue(_:), cue(_:comfort:), beat(_:comfort:), notice(cluesOn:fallbackActive:),
    notice(comfort:fallbackActive:), fallbackNotice                                   // plan I4
}
extension ArchipelagoShading {                                                        // plan I5
    clueCoverage(_ partClass:, position:, normal:, shape: ClueShape?, pattern: CluePattern, cell: Double) -> Double
    color(_ partClass:, select: Double = 0, clueCoverage: Double) -> SIMD3<Double>
}
extension HarmonicArchipelagoInteraction {
    init(level:snapshot:settings:aspect:)
    public mutating func reframe(viewport: Vec2)   // plan I7: called by the input view on layout, no touch down
}
```

Names checked in source at analyze (A1): `ArchipelagoStatus`, `ArchipelagoReason`, `ArchipelagoSettings` (`modes`,
`steps`), `ArchipelagoCue`, `ArchipelagoPartKind` (`island`, `membrane`, `stones`, `storm`), the action `.commit`,
`ArchipelagoWitness` (`target`, `tunes`) and `HarmonicArchipelagoField.judge(_:settings:)` (`failingTick`).

## HarmonicArchipelagoExperience (iOS)

`HarmonicArchipelagoLitDrawing.setClues(level:on:)` and `setCelebration(factor:)`; the fragment of the membrane,
stone and storm classes includes `vc/clue3d.glsl` and declares the four clue uniforms;
`HarmonicArchipelagoLevelListView` and `HarmonicArchipelagoGuideView` are the shared views with the prefix "ha".
