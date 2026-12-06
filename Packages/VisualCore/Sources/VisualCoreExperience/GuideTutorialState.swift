// GuideTutorialState — feature R03-G06-10 T-R03G0610-003 (agent B) (FR-R03G0610-012; research R2 Q1; contract
// specs/r03-g06-10-implementation-lock-and-device-read/contracts/api.md). The tutorial step and the dismissed idea
// cards the five round-three presenters (Harmonic Helix, Ripple Clockwork, Prism Symphony, Harmonic Archipelago,
// Color Alchemy Spires) each held as `tutorialStep` and `dismissedCards`, with the lines that read and changed them,
// word for word apart from the game's tutorial type:
//
//   follow        `tutorialStep = max(tutorialStep, core.progress.tutorialStep)` (in `follow(_:)`);
//   instruction   `<Tutorial>.instruction(progress: <Tutorial>.restore(step: tutorialStep), levelID:, enabled:)`
//                 (the first lines of `describe` and `showGuide`);
//   card          nil when `dismissedCards` holds the level, else `<Tutorial>.ideaCard(levelID:progress:enabled:)`
//                 (the next lines of `showGuide`);
//   acknowledge   `GuideAcknowledgement.decide(cardShown: <the undismissed-filtered card> != nil, cardDismissed:,
//                 tutorialStep:)`: dismiss inserts the level, finish sets step 4 (HH wrote 4, the others
//                 `GuideAcknowledgement.lastTutorialStep + 1`, the same value), nothing changes nothing; the
//                 decision is returned so the presenter says its "nothing to acknowledge" words or shows the guide;
//   advance       `GuideTutorialSteps.advance` (R03-G05-10 P7) with the game's move controls and two tutorial levels,
//                 fixed at `init`.
//
// Strings, integers and sets only; no clock, no random source, no UIKit.
import VisualCoreSimulation

/// The tutorial step and dismissed idea cards of a round-three presenter over the tutorial texts `Text` (see the
/// file header).
///
/// Cost: O(1) per member plus the tutorial's own cost. Deterministic.
public struct GuideTutorialState<Text: PuzzleTutorialText>: Sendable, Equatable {
    /// The tutorial step shown, 0 … 4 (4 finished); only grows.
    public private(set) var step: Int = 0
    /// The levels whose idea card was acknowledged (hidden until the presenter is made again).
    public private(set) var dismissedCards: Set<String> = []
    /// The play move controls that complete step 0 (not undo, redo, restart or commit).
    public let moveControls: Set<String>
    /// The tutorial's first level, for example "ha-001".
    public let first: String
    /// The tutorial's second level, for example "ha-002".
    public let second: String

    /// A state on step 0 with no dismissed card, advancing on the move controls `moveControls` and the solves of the
    /// tutorial levels `first` and `second`.
    ///
    /// Cost: O(1). Deterministic.
    public init(moveControls: Set<String>, first: String, second: String) {
        self.moveControls = moveControls
        self.first = first
        self.second = second
    }

    /// Takes the stored step of `progress` in: ``step`` becomes the larger of the two.
    ///
    /// Cost: O(1). Deterministic.
    public mutating func follow(_ progress: LevelProgress<Text.Rules>) {
        step = max(step, progress.tutorialStep)
    }

    /// The tutorial instruction on level `levelID`: `Text.instruction` of `Text.restore(step: step)`; nil off the
    /// tutorial levels, when not `enabled` or once finished.
    ///
    /// Cost: O(step). Deterministic.
    public func instruction(levelID: String, enabled: Bool) -> String? {
        Text.instruction(progress: Text.restore(step: step), levelID: levelID, enabled: enabled)
    }

    /// The idea card shown on level `levelID`: nil when its card was dismissed, else `Text.ideaCard`.
    ///
    /// Cost: O(cards). Deterministic.
    public func card(levelID: String, progress: LevelProgress<Text.Rules>, enabled: Bool) -> String? {
        guard !dismissedCards.contains(levelID) else { return nil }
        return Text.ideaCard(levelID: levelID, progress: progress, enabled: enabled)
    }

    /// The guide's acknowledge button on level `levelID`: decides with `GuideAcknowledgement.decide` (the card as
    /// `Text.ideaCard` gives it, whether it was dismissed, the step), then dismisses the card or finishes the tutorial
    /// (step 4); `.nothing` changes nothing.
    ///
    /// - Returns: the decision; on `.nothing` the presenter says its words and does not refresh the guide, else it
    ///   shows the guide.
    ///
    /// Cost: O(cards). Deterministic.
    @discardableResult
    public mutating func acknowledge(levelID: String, progress: LevelProgress<Text.Rules>,
                                     enabled: Bool) -> GuideAcknowledgement {
        let card: String? = Text.ideaCard(levelID: levelID, progress: progress, enabled: enabled)
        let decision: GuideAcknowledgement = GuideAcknowledgement.decide(
            cardShown: card != nil, cardDismissed: dismissedCards.contains(levelID), tutorialStep: step)
        switch decision {
        case .dismissCard: dismissedCards.insert(levelID)
        case .finishTutorial: step = GuideAcknowledgement.lastTutorialStep + 1
        case .nothing: break
        }
        return decision
    }

    /// Advances ``step`` after the accepted control `control` (`GuideTutorialSteps.advance` with ``moveControls``,
    /// ``first`` and ``second``); `solved` and `levelID` are the open play's after the action.
    ///
    /// Cost: O(1) plus one set lookup. Deterministic.
    public mutating func advance(after control: String, solved: Bool, levelID: String) {
        step = GuideTutorialSteps.advance(step: step, control: control, moveControls: moveControls, solved: solved,
                                          levelID: levelID, first: first, second: second)
    }
}
