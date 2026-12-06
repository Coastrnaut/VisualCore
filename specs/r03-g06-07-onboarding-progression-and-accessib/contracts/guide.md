# Contract: shared hint route and card notes, Locksmith guide (R03-G06-07)

All types are `Sendable` and deterministic: no clock, random source or device read. Every public declaration has `///`
docs stating its range, cost and determinism. The shared progression, tutorial helpers, sentences, comfort, views, hue
glyph clues, clue uniform writer and framing of R03-G02-07 … R03-G05-07 are used as they are.

## VisualCoreSimulation — `GuideHintRoute.swift` (new, L1)

```swift
public enum GuideSolveOutcome<Witness: Sendable>: Sendable { case solved(Witness), trivial, unsolvable, undecided }
public enum GuidePlayEnd<Failure: Sendable & Equatable>: Sendable, Equatable { case solved, failed(Failure) }
public enum GuideHintRoute<Witness: Sendable, Failure: Sendable & Equatable>: Sendable {
    case none, solvedAlready, failed(Failure), ready, undecided, unsolvable, notEnoughMoves
    case witness(Witness, level: Int)
    public static func route(ladderLevel: Int, ended: GuidePlayEnd<Failure>?, movesLeft: Int,
                             cost: (Witness) -> Int,
                             solve: () throws -> GuideSolveOutcome<Witness>) -> GuideHintRoute
}
```

**Guarantees:** `solve` is not called below ladder level 1 or for an ended play, and at most once otherwise; a throw is
`undecided`; `notEnoughMoves` exactly when `cost(w) > movesLeft`; the witness level is `min(ladderLevel,
HintLadder.maximumLevel)`.

## VisualCoreSimulation — `LevelProgress+CardNotes.swift` (new, L2)

```swift
extension LevelProgress {
    public static func cardNotes(catalogNotes: [String?]) -> [String: String]
}
```

**Guarantees:** keys ⊆ `Rules.cardIDs`; the value of id is `catalogNotes[number(of: id)! − 1]` when that index exists
and is not nil.

**Adopters:** Harmonic Helix, Ripple Clockwork, Prism Symphony, Harmonic Archipelago and Color Alchemy Spires delegate
their hint dispatch and their card-notes loader; their public APIs, hint enums, sentences and pinned digests are
unchanged.

## GradientLocksmithCore

```swift
public enum LockLevelRules: LevelProgressRules { … }
public typealias LockProgress = LevelProgress<LockLevelRules>
public typealias LockLevelList = LevelList<LockLevelRules>
public enum LockTutorial {
    public static let contract: TutorialContract            // gradient-locksmith-basics
    public static let cardLevels: [String]
    public static func text(stepID: String) -> String
    public static func event(for action: GradientLocksmithAction) -> TutorialEvent?
    public static func restore(step: Int) -> TutorialContractProgress
    public static func instruction(progress: TutorialContractProgress, levelID: String, enabled: Bool) -> String?
    public static func ideaCard(levelID: String, progress: LockProgress, enabled: Bool) -> String?
}
public enum LockHint: Sendable, Equatable { … }
public enum LockGuideFeedback {
    public static let outOfMovesSentence: String           // GuideSentences.outOfMoves
    public static let nothingToAcknowledge: String         // GuideSentences.nothingToAcknowledge
    public static func sentence(for status: LockStatus, level: GradientLocksmithLevel,
                                offsets: LockOffsets) -> String?   // nil while playing
    public static func hint(level: GradientLocksmithLevel, play: GradientLocksmithPlay, ladderLevel: Int) -> LockHint
    public static func hintSentence(_ hint: LockHint, level: GradientLocksmithLevel) -> String
}
```

## GradientLocksmithScene

```swift
public enum LockClueSet {
    public static let blockCell: Double     // 0.16
    public static let pegCell: Double       // 0.14
    public static let antialias: Double     // 0.08
    public static let darkening: Double     // 0.45
    public static func clue(hue: Int) -> HueGlyphClue?
    public static func carriesClue(_ partClass: LockPartClass) -> Bool
    public static func cell(for partClass: LockPartClass) -> Double?
}
public enum LockComfortMapping {
    refusalCue(_:), cue(_:comfort:), beat(_:comfort:), notice(cluesOn:fallbackActive:),
    notice(comfort:fallbackActive:), fallbackNotice
}
extension LockShading {
    clueCoverage(_ partClass:, position:, normal:, hue: Int) -> Double
    linear(…, highlight:, clueCoverage: Double) / color(…, highlight:, clueCoverage: Double)
}
extension GradientLocksmithInputMap {
    public static func clashes(_ wheel: Int, level:, offsets:) -> String   // "same hue as …" groups or ""
    // wheelValue appends "; " + clashes when it is not empty
}
```

## GradientLocksmithExperience (iOS)

`GradientLocksmithLitDrawing.setClues(_ on: Bool)` and `setCelebration(factor:)`; the program classes
`wheelClueProgram` 8, `pinsClueProgram` 9, `wheelHighlightClueProgram` 10 and `pinsHighlightClueProgram` 11
(`LOCK_CLUE`, with `LOCK_HIGHLIGHT` for 10 and 11) include `vc/hueclue.glsl` and declare the six clue uniforms;
classes 0 … 7 are unchanged after preprocessing. `GradientLocksmithLevelListView` and `GradientLocksmithGuideView` are
the shared views with the prefix "gl".
