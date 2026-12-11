// GradientLocksmithInputView — feature R03-G06-06 T-R03G0606-027 (agent K) (FR-R03G0606-001, 007 … 010; research D2,
// D7, D8 lift L9; plan "Implement round 1 amendments" I5; data-model.md §Accessibility elements; contracts/
// interaction.md, section "GradientLocksmithExperience (iOS)"). The UIKit bridge of the pure
// `GradientLocksmithInteraction`: it holds no rules and draws nothing. Its body — touches as `PointerEvent`s with
// `UITouch.timestamp`, the hardware keys, the accessibility actions, the quiet `time(now:)` filter, the gesture
// cancel on leaving the window or the app resigning active, the element refresh and "Reset view" — is
// `SceneInteractionView`'s (VisualCoreUI, lift L9), shared with Prism Symphony, Harmonic Archipelago and Color Alchemy
// Spires; this file supplies only what is Gradient Locksmith's:
//
// - `update(level:snapshot:state:tick:)`: a level other than the last one gets a new driver (`replaceDriver(_:)`:
//   nothing selected, nothing pending, the authored view framed for the view's aspect; nothing persisted), the frame
//   pickables are recomputed when the snapshot changed (or the level is new), then `setScene` stores the snapshot, the
//   state and the tick of the following events (`tick`, or the state's `lastTick`, so no event is refused as stale)
//   and refreshes the elements.
// - The element model (research D2, D7): one element per entry of `GradientLocksmithInputMap.controls(level:state:)`
//   (per wheel an adjustable element, id w; per pin a static element, id 1000 + p), framed by the shared projection
//   (`projectedElements(controls:framing:)`) of `GradientLocksmithPicking.elementPickables(_:level:)` — the wheel
//   meshes and, per pin, the sphere of radius 0.18 about its peg centre — through the driver's camera at the view's
//   size, each grown to the HUD touch target for the text size. Element identifiers are the host's.
// - The focus rule: moving VoiceOver focus selects nothing (research D7 names no focus rule; activate, increment and
//   decrement go through the controller's `accessibility(_:control:state:tick:)`, which selects), so the default
//   `accessibilityFocus(id:)` is kept.
// - The `SceneInteractionDriving` conformance of `GradientLocksmithInteraction` (at the end of this file; the Scene
//   module cannot import VisualCoreUI): the key table `GradientLocksmithInputMap.bindings` (14 rows, 13 kinds) titled
//   by `title(_:)`, "Reset view" as `.resetView` and the quiet rule (no action, no camera change, no feedback, and the
//   same selection and pending turn as the driver before the call; since R03-G07-06 lift L5 the shared default of
//   `SceneInteractionDriving` through `TwistSelectionOutput` and `TwistSelectionState`); `reframe(viewport:)` is the
//   controller's own.
//
// The caller applies the delivered actions, reports refusals with `rejected(_:action:state:)`, draws
// `previewOffsets(_:) ?? state.offsets` (`GradientLocksmithLitDrawing.update(offsets:)`), sets the drawing's highlight
// (`GradientLocksmithLitDrawing.setHighlight(_:gain:)` with `settings.highlightGain`) and calls `update` again.
//
// R03-G08-06 T-R03G0806-007 (agent C1) (research D8, lift M4): the key titles "Undo", "Redo", "Restart level",
// "Check" and "Reset view" are the shared `SceneHistoryCommand.title` (VisualCoreScenes), the same strings.
#if os(iOS)
import Foundation
import GradientLocksmithCore
import GradientLocksmithScene
import UIKit
import VisualCoreMath
import VisualCoreScenes
import VisualCoreUI

/// The UIKit input bridge of Gradient Locksmith: touches, hardware keys and VoiceOver or Switch Control actions in,
/// the pure interaction's outputs out (see the file header; the body is `SceneInteractionView`'s).
///
/// Cost: O(1) per touch or key plus the interaction's own cost; an accessibility refresh is O(pickables + controls)
/// (at most 66 of each). Deterministic: the same updates, events and commands give the same outputs, in the same
/// order.
@MainActor
public final class GradientLocksmithInputView: SceneInteractionView<GradientLocksmithInteraction> {
    /// The input settings every interaction of this view is made with (step travel, touch radius, highlight gain).
    ///
    /// Range: validated settings. Cost: O(1) to read. Deterministic.
    public let settings: LockInputSettings

    /// The pure interaction after the last event (the base's `driver`); nil before the first `update`.
    ///
    /// Range: nil or an interaction of the last level. Cost: O(1) to read. Deterministic.
    public var interaction: GradientLocksmithInteraction? { driver }

    /// The level of the last `update`, nil before the first.
    ///
    /// Range: nil or a validated level. Cost: O(1) to read. Deterministic.
    public private(set) var level: GradientLocksmithLevel?

    /// The accessibility frame pickables of the last snapshot (`GradientLocksmithPicking.elementPickables`),
    /// recomputed only when the snapshot or the level changes (internal; tests).
    private(set) var framing: [Pickable] = []

    /// An input view whose interactions use `settings`, named "gradient-locksmith-input" for UI tests. Nothing is
    /// delivered before the first `update(level:snapshot:state:tick:)`.
    ///
    /// Range: any validated settings. Cost: O(1). Deterministic.
    public init(settings: LockInputSettings = .standard) {
        self.settings = settings
        super.init(accessibilityIdentifier: "gradient-locksmith-input")
    }

    /// Hands the view the level, the snapshot being drawn and the current play state, and refreshes the accessibility
    /// elements. A level other than the last one starts a new interaction (nothing selected or pending, the authored
    /// view framed for the view's aspect; nothing persisted). `tick` is the tick of the following events; nil uses
    /// `state.lastTick`. Events before the first update are ignored.
    ///
    /// Range: a snapshot compiled from `level`. Cost: O(parts + pins) when the snapshot changed (new frame
    /// pickables), then O(pickables + controls) plus one judgement for the pin values. Deterministic.
    public func update(level: GradientLocksmithLevel, snapshot: LockSceneSnapshot, state: GradientLocksmithState,
                       tick: Int? = nil) {
        var newLevel: Bool = false
        if self.level != level || driver == nil {
            replaceDriver(GradientLocksmithInteraction(level: level, snapshot: snapshot, settings: settings,
                                                       aspect: framingAspect))
            self.level = level
            newLevel = true
        }
        if newLevel || self.snapshot != snapshot {
            framing = GradientLocksmithPicking.elementPickables(snapshot, level: level)
        }
        setScene(snapshot: snapshot, state: state, tick: tick ?? state.lastTick)
    }

    /// The element model: `GradientLocksmithInputMap.controls(level:state:)` framed by `framing` through the shared
    /// projection (see the file header); empty before the first `update`.
    ///
    /// Range: wheels + pins elements (≤ 66). Cost: O(controls + pickables). Deterministic.
    public override func elementModel() -> [SceneElement] {
        guard let level, let state else { return [] }
        return projectedElements(controls: GradientLocksmithInputMap.controls(level: level, state: state),
                                 framing: framing)
    }

    /// Not supported: the view is made in code only.
    @available(*, unavailable)
    public required init?(coder: NSCoder) {
        fatalError("GradientLocksmithInputView is made in code only")
    }

    // MARK: Key titles

    /// The discoverability title of `command` (shown in the hardware-keyboard overlay): "Select outer wheel",
    /// "Select inner wheel", "Next free wheel", "Previous free wheel", "Next pin", "Previous pin", "Turn clockwise"
    /// (+1), "Turn anticlockwise" (−1; any other count "Turn"), "Clear selection", "Undo", "Redo", "Restart level",
    /// "Check" and "Reset view".
    ///
    /// Range: any command; 14 distinct titles over the key table. Cost: O(1). Deterministic.
    public nonisolated static func title(_ command: LockKeyCommand) -> String {
        switch command {
        case .selectOutward: return "Select outer wheel"
        case .selectInward: return "Select inner wheel"
        case .nextFree: return "Next free wheel"
        case .previousFree: return "Previous free wheel"
        case .nextPin: return "Next pin"
        case .previousPin: return "Previous pin"
        case .turn(let direction):
            if direction > 0 { return "Turn clockwise" }
            if direction < 0 { return "Turn anticlockwise" }
            return "Turn"
        case .clearSelection: return "Clear selection"
        // R03-G08-06 lift M4: the five history titles are the shared `SceneHistoryCommand.title`.
        case .undo: return SceneHistoryCommand.undo.title
        case .redo: return SceneHistoryCommand.redo.title
        case .restart: return SceneHistoryCommand.restart.title
        case .check: return SceneHistoryCommand.check.title
        case .resetView: return SceneHistoryCommand.resetViewTitle
        }
    }
}

/// Gradient Locksmith's interaction as the driver of `SceneInteractionView` (lift L9): `orbit`, `camera`,
/// `handle(_:viewport:snapshot:state:tick:)`, `command(_:state:tick:)`, `accessibility(_:control:state:tick:)`,
/// `time(now:)`, `cancel()` and `reframe(viewport:)` are the controller's own; this adds the key table, its titles
/// and the reset command (the quiet rule is `SceneInteractionDriving`'s default, R03-G07-06 lift L5).
extension GradientLocksmithInteraction: SceneInteractionDriving {
    /// The command "Reset view" on the container sends: `.resetView`. Range: fixed. Cost: O(1). Deterministic.
    public static var resetViewCommand: LockKeyCommand { .resetView }

    /// The hardware-key table: `GradientLocksmithInputMap.bindings` (14 rows). Range: fixed. Cost: O(1).
    /// Deterministic.
    public static var keyBindings: [SceneKeyBinding<LockKeyCommand>] { GradientLocksmithInputMap.bindings }

    /// The discoverability title of `command`: `GradientLocksmithInputView.title(_:)`. Range: any command.
    /// Cost: O(1). Deterministic.
    public static func keyTitle(_ command: LockKeyCommand) -> String {
        GradientLocksmithInputView.title(command)
    }
}

/// `LockInteractionOutput` under the shared quiet rule (R03-G07-06 T-R03G0706-009, lift L5): its stored `actions`,
/// `cameraChanged`, `feedback`, `selection` and `pending` are the witnesses.
extension LockInteractionOutput: TwistSelectionOutput {}

/// `GradientLocksmithInteraction`'s `selection` and `pending` for the shared quiet rule (R03-G07-06 lift L5), so
/// `isQuiet(_:before:)` is `SceneInteractionDriving`'s default.
extension GradientLocksmithInteraction: TwistSelectionState {}
#endif
