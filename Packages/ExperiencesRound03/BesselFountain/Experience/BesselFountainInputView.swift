// BesselFountainInputView — feature R03-G07-06 T-R03G0706-024 (agent F) (FR-R03G0706-004, 007 … 010; research D7,
// D8 lift L5; data-model.md §Accessibility elements; contracts/interaction.md, section "BesselFountainExperience
// (iOS)"). The UIKit bridge of the pure `BesselFountainInteraction`: it holds no rules and draws nothing. Its body —
// touches as `PointerEvent`s with `UITouch.timestamp`, the hardware keys, the accessibility actions, the quiet
// `time(now:)` filter, the gesture cancel on leaving the window or the app resigning active, the element refresh and
// "Reset view" — is `SceneInteractionView`'s (VisualCoreUI), shared with the earlier round-three games; this file
// supplies only what is Bessel Fountain's:
//
// - `update(level:snapshot:state:tick:)`: a level other than the last one gets a new driver (`replaceDriver(_:)`:
//   nothing selected, nothing pending, the authored view framed for the view's aspect; nothing persisted), the frame
//   pickables are recomputed when the snapshot changed (or the level is new), then `setScene` stores the snapshot, the
//   state and the tick of the following events (`tick`, or the state's `lastTick`, so no event is refused as stale)
//   and refreshes the elements.
// - The element model (research D7, data-model.md §Accessibility elements): one element per entry of
//   `BesselFountainInputMap.controls(level:state:)` (per slot an adjustable element per dial, mode 1000 + 2s and level
//   1001 + 2s, or one static element 1000 + 2s for a fixed slot; per crown a static element 2000 + c; per slab a
//   static element 3000 + l; the pump 400), framed by the shared projection (`projectedElements(controls:framing:)`)
//   of `BesselFountainPicking.elementPickables(_:level:)` through the driver's camera at the view's size, each grown
//   to the HUD touch target for the text size. A control whose pickable is hidden gives a hidden element. Element
//   identifiers are the host's.
// - The focus rule, as Gradient Locksmith's: moving VoiceOver focus selects nothing (research D7 names no focus rule;
//   activate, increment and decrement go through the controller's `accessibility(_:control:state:tick:)`, which
//   selects), so the default `accessibilityFocus(id:)` is kept.
// - The `SceneInteractionDriving` conformance of `BesselFountainInteraction` (at the end of this file; the Scene
//   module cannot import VisualCoreUI): the key table `BesselFountainInputMap.bindings` (16 rows, 13 kinds) titled by
//   `title(_:)`, "Reset view" as `.resetView` and the quiet rule (no action, no camera change, no feedback, and the
//   same selection and pending step as the driver before the call) as the shared default of `SceneInteractionDriving`
//   through `TwistSelectionOutput` and `TwistSelectionState` (lift L5); `reframe(viewport:)` is the controller's own.
//
// The caller applies the delivered actions, reports refusals with `rejected(_:action:state:)`, draws
// `previewSetting(_:) ?? state.setting` (`BesselFountainLitDrawing.update(setting:)`), sets the drawing's highlight
// (`BesselFountainLitDrawing.setHighlight(_:gain:)` with `settings.highlightGain`) and calls `update` again.
//
// R03-G08-06 T-R03G0806-007 (agent C1) (research D8, lift M4): the key titles "Undo", "Redo", "Restart level",
// "Check" and "Reset view" are the shared `SceneHistoryCommand.title` (VisualCoreScenes), the same strings.
#if os(iOS)
import BesselFountainCore
import BesselFountainScene
import Foundation
import UIKit
import VisualCoreMath
import VisualCoreScenes
import VisualCoreUI

/// The UIKit input bridge of Bessel Fountain: touches, hardware keys and VoiceOver or Switch Control actions in, the
/// pure interaction's outputs out (see the file header; the body is `SceneInteractionView`'s).
///
/// Cost: O(1) per touch or key plus the interaction's own cost; an accessibility refresh is O(pickables + controls)
/// (at most 42 of each). Deterministic: the same updates, events and commands give the same outputs, in the same
/// order.
@MainActor
public final class BesselFountainInputView: SceneInteractionView<BesselFountainInteraction> {
    /// The input settings every interaction of this view is made with (step travel, touch radius, highlight gain).
    ///
    /// Range: validated settings. Cost: O(1) to read. Deterministic.
    public let settings: FountainInputSettings

    /// The pure interaction after the last event (the base's `driver`); nil before the first `update`.
    ///
    /// Range: nil or an interaction of the last level. Cost: O(1) to read. Deterministic.
    public var interaction: BesselFountainInteraction? { driver }

    /// The level of the last `update`, nil before the first.
    ///
    /// Range: nil or a validated level. Cost: O(1) to read. Deterministic.
    public private(set) var level: BesselFountainLevel?

    /// The accessibility frame pickables of the last snapshot (`BesselFountainPicking.elementPickables`),
    /// recomputed only when the snapshot or the level changes (internal; tests).
    private(set) var framing: [Pickable] = []

    /// An input view whose interactions use `settings`, named "bessel-fountain-input" for UI tests. Nothing is
    /// delivered before the first `update(level:snapshot:state:tick:)`.
    ///
    /// Range: any validated settings. Cost: O(1). Deterministic.
    public init(settings: FountainInputSettings = .standard) {
        self.settings = settings
        super.init(accessibilityIdentifier: "bessel-fountain-input")
    }

    /// Hands the view the level, the snapshot being drawn and the current play state, and refreshes the accessibility
    /// elements. A level other than the last one starts a new interaction (nothing selected or pending, the authored
    /// view framed for the view's aspect; nothing persisted). `tick` is the tick of the following events; nil uses
    /// `state.lastTick`. Events before the first update are ignored.
    ///
    /// Range: a snapshot compiled from `level`. Cost: O(Σ part vertices) when the snapshot changed (new frame
    /// pickables), then O(pickables + controls) plus one judgement for the readings. Deterministic.
    public func update(level: BesselFountainLevel, snapshot: FountainSceneSnapshot, state: BesselFountainState,
                       tick: Int? = nil) {
        var newLevel: Bool = false
        if self.level != level || driver == nil {
            replaceDriver(BesselFountainInteraction(level: level, snapshot: snapshot, settings: settings,
                                                    aspect: framingAspect))
            self.level = level
            newLevel = true
        }
        if newLevel || self.snapshot != snapshot {
            framing = BesselFountainPicking.elementPickables(snapshot, level: level)
        }
        setScene(snapshot: snapshot, state: state, tick: tick ?? state.lastTick)
    }

    /// The element model: `BesselFountainInputMap.controls(level:state:)` framed by `framing` through the shared
    /// projection (see the file header); empty before the first `update`.
    ///
    /// Range: dials + crowns + slabs + pump elements (≤ 42). Cost: O(controls + pickables). Deterministic.
    public override func elementModel() -> [SceneElement] {
        guard let level, let state else { return [] }
        return projectedElements(controls: BesselFountainInputMap.controls(level: level, state: state),
                                 framing: framing)
    }

    /// Not supported: the view is made in code only.
    @available(*, unavailable)
    public required init?(coder: NSCoder) {
        fatalError("BesselFountainInputView is made in code only")
    }

    // MARK: Key titles

    /// The discoverability title of `command` (shown in the hardware-keyboard overlay): "Next slot", "Previous slot",
    /// "Next crown", "Previous crown", "Next lid", "Previous lid", "Next mode" (mode +1), "Previous mode" (mode −1),
    /// "Raise level" (level +1), "Lower level" (level −1; any other direction "Step mode" or "Step level"),
    /// "Clear selection", "Undo", "Redo", "Restart level", "Check" and "Reset view".
    ///
    /// Range: any command; 16 distinct titles over the key table. Cost: O(1). Deterministic.
    public nonisolated static func title(_ command: FountainKeyCommand) -> String {
        switch command {
        case .nextSlot: return "Next slot"
        case .previousSlot: return "Previous slot"
        case .nextCrown: return "Next crown"
        case .previousCrown: return "Previous crown"
        case .nextSlab: return "Next lid"
        case .previousSlab: return "Previous lid"
        case .step(let dial, let direction):
            switch dial {
            case .mode:
                if direction > 0 { return "Next mode" }
                if direction < 0 { return "Previous mode" }
                return "Step mode"
            case .level:
                if direction > 0 { return "Raise level" }
                if direction < 0 { return "Lower level" }
                return "Step level"
            }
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

/// Bessel Fountain's interaction as the driver of `SceneInteractionView`: `orbit`, `camera`,
/// `handle(_:viewport:snapshot:state:tick:)`, `command(_:state:tick:)`, `accessibility(_:control:state:tick:)`,
/// `time(now:)`, `cancel()` and `reframe(viewport:)` are the controller's own; this adds the key table, its titles
/// and the reset command (the quiet rule is `SceneInteractionDriving`'s default, lift L5).
extension BesselFountainInteraction: SceneInteractionDriving {
    /// The command "Reset view" on the container sends: `.resetView`. Range: fixed. Cost: O(1). Deterministic.
    public static var resetViewCommand: FountainKeyCommand { .resetView }

    /// The hardware-key table: `BesselFountainInputMap.bindings` (16 rows). Range: fixed. Cost: O(1).
    /// Deterministic.
    public static var keyBindings: [SceneKeyBinding<FountainKeyCommand>] { BesselFountainInputMap.bindings }

    /// The discoverability title of `command`: `BesselFountainInputView.title(_:)`. Range: any command.
    /// Cost: O(1). Deterministic.
    public static func keyTitle(_ command: FountainKeyCommand) -> String {
        BesselFountainInputView.title(command)
    }
}

/// `FountainInteractionOutput` under the shared quiet rule (lift L5): its stored `actions`, `cameraChanged`,
/// `feedback`, `selection` and `pending` are the witnesses.
extension FountainInteractionOutput: TwistSelectionOutput {}

/// `BesselFountainInteraction`'s `selection` and `pending` for the shared quiet rule (lift L5), so
/// `isQuiet(_:before:)` is `SceneInteractionDriving`'s default.
extension BesselFountainInteraction: TwistSelectionState {}
#endif
