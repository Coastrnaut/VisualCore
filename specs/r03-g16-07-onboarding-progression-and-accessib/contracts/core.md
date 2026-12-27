# Contract: `ColorVaultsCore` additions (R03-G16-07)

Proposed. All types are pure, `Sendable` and deterministic: no clock, random source or device state. Every public
declaration gets `///` documentation with range and cost.

```swift
// ColorVaultsProgress.swift
import VisualCoreSimulation

public enum VaultLevelRules: LevelProgressRules {
    public static var idPrefix: String { get }        // "cv-"
    public static var levelCount: Int { get }         // 100
    public static var perBand: Int { get }            // 20
    public static var bandOpening: Int { get }        // 10
    public static var finishedStep: Int { get }       // 4
    public static var cardIDs: [String] { get }       // cv-021, 022, 041, 042, 061, 062, 081, 082
    public static var reasonCode: String { get }      // "r3-g16.progress"
    public static var completeHeader: String { get }  // "Every vault is open"
}
public typealias VaultProgress = LevelProgress<VaultLevelRules>
public typealias VaultLevelList = LevelList<VaultLevelRules>
```

```swift
// ColorVaultsTutorial.swift
public enum VaultTutorial {
    public static let contract: TutorialContract
    public static let cardLevels: [String]
    public static func text(stepID: String) -> String
    public static func event(for action: ColorVaultsAction) -> TutorialEvent?
    public static func restore(step: Int) -> TutorialContractProgress
    public static func instruction(progress: TutorialContractProgress, levelID: String, enabled: Bool) -> String?
    public static func ideaCard(levelID: String, progress: VaultProgress, enabled: Bool) -> String?
}
// ColorVaultsTutorial+Text.swift (imports VisualCoreExperience)
extension VaultTutorial: PuzzleTutorialText {}
```

- `text` of an unknown step is empty. `event` is `.moved` for `.turn` and nil for undo, redo, restart and commit; the
  caller sends it only for an accepted action.
- `cardNotes: [String: String]` stays internal and is empty when the curriculum does not load.

```swift
// ColorVaultsFeedback.swift
public enum VaultHint: Sendable, Equatable {
    case gate(Int)
    case turn(Int, direction: Int)
    case target(Int, hue: HueStep, turns: Int)
    case ready, notEnoughMoves, solved, impossible, undecided, unsolvable, none
}
public enum VaultGuideFeedback {
    public static let outOfMovesSentence: String       // GuideSentences.outOfMoves
    public static let nothingToAcknowledge: String     // GuideSentences.nothingToAcknowledge
    public static func isOutOfMoves(_ play: ColorVaultsPlay) -> Bool
    public static func sentence(for play: ColorVaultsPlay) -> String?
    public static func hint(level: ColorVaultsLevel, play: ColorVaultsPlay, ladderLevel: Int,
                            budget: Int = ColorVaultsSolver.defaultBudget) -> VaultHint
    public static func hintSentence(_ hint: VaultHint) -> String
    public static func roomHint(_ chamber: Int, readout: VaultReadout) -> String?
}
```

Guarantees:

- `hint` never changes the play. A ladder level of 0 or less gives `.none`; above 3 counts as 3.
- The caller passes the play's own level. A `level` that differs from `play.level` gives `.none` (tasks P15).
- `hint` names only turnable gates. In `.target`, the hue is that of chamber k at the witness target and the turns are
  the witness's turns of gate k.
- `budget` exists so that tests can reach `.undecided`.
- `roomHint` is nil for a chamber outside the readout, without a target, or whose target holds.
- `isOutOfMoves` is true exactly when the play has not ended (`!play.outcome.hasEnded`, so also after a failed check)
  and `play.moves` ≥ `play.level.budget`.
- `sentence` reads the judgement of the last commit; it is nil for the outcome `.open` with moves left.
