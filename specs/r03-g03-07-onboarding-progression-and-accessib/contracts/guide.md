# Contract: hue-glyph clue, panel note, Prism guide (R03-G03-07)

All types are `Sendable` and deterministic: no clock, random source or device read. Every public declaration has
`///` docs stating its range, cost and determinism. The shared progression, comfort and views of R03-G02-07 are used
as they are (see `specs/r03-g02-07-onboarding-progression-and-accessib/contracts/guide.md`).

## VisualCoreParameters — `HueGlyphClue.swift` (new; the target gains `VisualCoreMath`)

```swift
public struct HueGlyphClue: Sendable, Equatable {
    public let shape: ClueShape                  // glyph shape 0 circle, 1 triangle, 2 square, 3 diamond
    public let pattern: CluePattern              // marks 1 solid, 2 stripes, 3 dots
    public init(glyph: HueGlyph)                 // total over HueGlyph
    public init(step: HueStep)                   // = init(glyph: step.glyph)
    public static func root(_ glyph: HueGlyph) -> HueGlyphClue   // same shape, crosshatch
    public static func step(wheelStep s: Double) -> HueStep?     // floor(s + 0.5) mod 12; nil if not finite
    public static func coverage(position: SIMD3<Double>, normal: SIMD3<Double>, cell: Double, wheelStep: Double,
                                antialias: Double) -> Double     // SurfaceClue.coverage of step(wheelStep:)'s clue
}
```

**Guarantees:**

- The 12 steps give 12 distinct (shape, pattern) pairs, none crosshatched.
- `root` never equals a voice clue.
- A non-finite `wheelStep` gives coverage 0.

## VisualCoreRendering — `GLSL/vc/hueclue.glsl` (new)

```glsl
#include "vc/clue3d.glsl"
int vc_hueClueStep(highp float wheelStep);       // int(mod(floor(wheelStep + 0.5), 12.0))
int vc_hueClueShape(int step);                   // ClueShape rawValue of HueGlyphClue(step:).shape
int vc_hueCluePattern(int step);                 // CluePattern rawValue of HueGlyphClue(step:).pattern
highp float vc_hueClueSurface(highp vec3 objectPos, highp vec3 normal, highp float cell, highp float wheelStep,
                              highp float aa);   // vc_clueSurface with the step's shape and pattern
```

Each function mirrors `HueGlyphClue` term by term. Parity with the twin is within 2/255 (`HueClueParityTests`).

## VisualCoreUI — `GuidePanelView` (addition)

```swift
public let noteLabel: UILabel                    // identifier "<prefix>.guide.note", wraps, Dynamic Type
public var note: String?                         // nil: label hidden, layout and announcements as before
```

**Behaviour:**

- Setting a non-nil note that differs from the current one announces it once.
- The note never replaces the instruction, card or feedback.

## Prism Symphony Core

```swift
public enum PrismLevelRules: LevelProgressRules  // "ps-", 100, 20, 10, 4, cards ps-021 ps-022 ps-041 ps-042 ps-061
                                                 // ps-062 ps-081 ps-082, "r3-g03.progress", "Every chord in tune"
public typealias PrismProgress = LevelProgress<PrismLevelRules>
public typealias PrismLevelList = LevelList<PrismLevelRules>
public enum PrismTutorial {
    public static let contract: TutorialContract           // "prism-symphony-basics": turn, check, back, free
    public static let cardLevels: [String]                 // PrismLevelRules.cardIDs
    public static func text(stepID: String) -> String
    public static func event(for action: PrismSymphonyAction) -> TutorialEvent?   // accepted turn/set → .moved
    public static func restore(step: Int) -> TutorialContractProgress
    public static func instruction(progress: TutorialContractProgress, levelID: String, enabled: Bool) -> String?
    public static func ideaCard(levelID: String, progress: PrismProgress, enabled: Bool) -> String?
}
public enum PrismHint: Sendable, Equatable {
    case prism(Int), direction(prism: Int, forward: Bool), target(prism: Int, place: Int, of: Int, turns: Int,
         forward: Bool)
    case ready, notEnoughMoves, noAnswer, notFound, solvedAlready, failed(PrismFailure), none
    public var text: String
}
public enum PrismGuideFeedback {
    public static let outOfMovesSentence: String           // SceneAnnouncements.outOfMoves
    public static let nothingToAcknowledge: String         // "Nothing to acknowledge."
    public static func sentence(for status: PrismStatus, level: PrismSymphonyLevel,
                                settings: PrismSettings) -> String?
    public static func hint(level: PrismSymphonyLevel, play: PrismSymphonyPlay, ladderLevel: Int) -> PrismHint
}
```

**Status sentences** (numbers are counted from 1, and voices are A, B and C):

| Status | Sentence |
|---|---|
| Unsounded chord | "Ring r does not sound its <kind> chord." |
| Unsounded chord, fixed root | "Ring r does not sound its <kind> chord on <HueStep.name>." |
| Linked conflict | "Linked voices X (<pos>) and Y (<pos>) both carry <HueStep.name>." |
| Solved | "Every ring sounds its chord: solved." |
| Out of moves | `SceneAnnouncements.outOfMoves` |
| Impossible | "These chords have no answer." |

A position <pos> reads "after prism k" for k > 0 and "at its source" for k = 0.

**Hint sentences:**

| Hint | Sentence |
|---|---|
| Prism | "Work on prism p." |
| Direction | "Turn prism p forward." or "Turn prism p back." |
| Target | "Set prism p to place i of n (t turn[s] forward\|back)." |
| Ready | "The chords are ready: press Check." |
| Not enough moves | "Not enough moves left to reach an answer: undo or restart." |
| No answer in time | "No answer was found in time: try undo or restart." |
| Not found | "These chords have no answer." |
| Solved already | "The chords are solved." |

## Prism Symphony Scene — `PrismSymphonyClues.swift`

```swift
public enum PrismClueSet {
    public static let darkening: Double                    // 0.45
    public static let antialias: Double                    // 0.08
    public static let cell: Double                         // 2 × PrismSymphonySceneCompiler.voiceRadius = 0.12
    public static func voice(step: HueStep) -> HueGlyphClue
    public static func ring(root: HueStep?) -> HueGlyphClue?          // HueGlyphClue.root, nil without a fixed root
    public static func segments(level: PrismSymphonyLevel, settings: PrismSettings) -> [[HueStep]]  // per voice
}
public enum PrismComfortMapping {
    public static func cue(_ cue: RejectCue, comfort: GuideComfort) -> GuideCuePresentation
    // shakePrism → shake, lockPrism → lock, flashBudget → flashBudget, none → none
    public static func beat(_ beat: Double, comfort: GuideComfort) -> Double     // 0 under Reduce Motion
    public static let fallbackNotice: String               // "Hue marks need the full renderer."
    public static func notice(comfort: GuideComfort, fallbackActive: Bool) -> String?
}
```

`PrismShading` gains a clue overload. It multiplies by 1 − darkening · coverage before clamp and encode, and equals
the R03-G03-05 result with clues off.

**Accessibility values** (`PrismSymphonyInputMap`, clarification 4):

- A ring adds ", hues a (…), b (…), c (…)" for the current settings.
- A prism adds ", voice X to <HueStep.name>" for each voice through it, in voice order.
- The hue clause follows the current-state words and precedes any pending clause, for example "silent, hues 0
  (circle, one mark), 4 (triangle, two marks), 7 (square, two marks), at pending setting sounding" (analyze A1).

## iOS (Prism)

- **`PrismSymphonyShaders`:** includes `vc/hueclue.glsl` and adds the uniforms `u_clues` (0/1), `u_clueCell`,
  `u_clueAA`, `u_clueDark`, `u_clueShape` and `u_cluePattern` (ring root; −1 for none). The voice program derives the
  clue per fragment; the ring program uses the uniforms. With `u_clues` = 0 the output is bit-identical to
  R03-G03-05's.
- **`PrismSymphonyLitDrawing`:** `setClues(_ on: Bool, roots: [Int: HueGlyphClue])` (keyed by ring junction) and
  `beat` filtered by `PrismComfortMapping.beat`.
- **`PrismSymphonyGuideViews`:**
  - `PrismSymphonyLevelListView` = `LevelListView<PrismLevelRules>`, identifiers "ps.levels", "ps.band.b" and
    "ps.level.023";
  - `PrismSymphonyGuideView` = `GuidePanelView`, built by an internal `init()` with prefix "ps".
