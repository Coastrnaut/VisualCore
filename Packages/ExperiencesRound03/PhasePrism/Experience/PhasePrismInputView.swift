// PhasePrismInputView — feature R03-G08-06 T-R03G0806-024 (agent F) (FR-R03G0806-004, 007 … 010; research D7,
// D8 lift M4; data-model.md §Accessibility elements; contracts/interaction.md, section "PhasePrismExperience (iOS)").
// The UIKit bridge of the pure `PhasePrismInteraction`: it holds no rules and draws nothing. Its body — touches as
// `PointerEvent`s with `UITouch.timestamp`, the hardware keys, the accessibility actions, the quiet `time(now:)`
// filter, the gesture cancel on leaving the window or the app resigning active, the element refresh and "Reset view" —
// is `SceneInteractionView`'s (VisualCoreUI), shared with the earlier round-three games; this file supplies only what
// is Phase Prism's:
//
// - `update(level:snapshot:state:tick:)`: a level other than the last one gets a new driver (`replaceDriver(_:)`:
//   nothing selected, nothing pending, the authored view framed for the view's aspect; nothing persisted), the frame
//   pickables are recomputed when the snapshot changed (or the level is new), then `setScene` stores the snapshot, the
//   state and the tick of the following events (`tick`, or the state's `lastTick`, so no event is refused as stale)
//   and refreshes the elements.
// - The element model (research D7, data-model.md §Accessibility elements): one element per entry of
//   `PhasePrismInputMap.controls(level:state:)` (per chamber an adjustable element i, per source an adjustable
//   element 100 + p — locked dials too, so an adjustment can answer —, per target ring a static element 1000 + r, per
//   trap cage a static element 2000 + t; each with the custom actions Undo, Redo, Restart and Check), framed by the
//   shared projection (`projectedElements(controls:framing:)`) of `PhasePrismPicking.elementPickables(_:level:)` (the
//   chamber and source parts, the coded box of one ring band or one cage's bars) through the driver's camera at the
//   view's size, each grown to the HUD touch target for the text size. A control whose pickable is hidden gives a
//   hidden element. Element identifiers are the host's; the shared "Reset view" is the container's.
// - The focus rule, as Bessel Fountain's and Gradient Locksmith's: moving VoiceOver focus selects nothing (research D7
//   names no focus rule; activate, increment and decrement go through the controller's
//   `accessibility(_:control:state:tick:)`, which selects), so the default `accessibilityFocus(id:)` is kept.
// - The `SceneInteractionDriving` conformance of `PhasePrismInteraction` (at the end of this file; the Scene module
//   cannot import VisualCoreUI): the key table `PhasePrismInputMap.bindings` (16 rows, 15 kinds) titled by
//   `title(_:)` — the five history commands through the shared `SceneHistoryCommandMap.title(of:)` of
//   `PhasePrismInputMap.history` (lift M4), the game's own commands here —, "Reset view" as `.resetView` and the quiet
//   rule (no action, no camera change, no feedback, and the same selection and pending step as the driver before the
//   call) as the shared default of `SceneInteractionDriving` through `TwistSelectionOutput` and `TwistSelectionState`;
//   `reframe(viewport:)` is the controller's own.
//
// The caller applies the delivered actions, reports refusals with `rejected(_:action:state:)`, draws
// `previewSetting(_:) ?? state.setting` (`PhasePrismLitDrawing.update(setting:)`), sets the drawing's highlight
// (`PhasePrismLitDrawing.setHighlight(_:gain:)` with `settings.highlightGain`) and calls `update` again.
#if os(iOS)
import Foundation
import PhasePrismCore
import PhasePrismScene
import UIKit
import VisualCoreMath
import VisualCoreScenes
import VisualCoreUI

/// The UIKit input bridge of Phase Prism: touches, hardware keys and VoiceOver or Switch Control actions in, the pure
/// interaction's outputs out (see the file header; the body is `SceneInteractionView`'s).
///
/// Cost: O(1) per touch or key plus the interaction's own cost; an accessibility refresh is O(pickables + controls)
/// (at most 63 controls and 63 frame pickables). Deterministic: the same updates, events and commands give the same
/// outputs, in the same order.
@MainActor
public final class PhasePrismInputView: SceneInteractionView<PhasePrismInteraction> {
    /// The input settings every interaction of this view is made with (step travel, touch radius, highlight gain).
    ///
    /// Range: validated settings. Cost: O(1) to read. Deterministic.
    public let settings: PrismInputSettings

    /// The pure interaction after the last event (the base's `driver`); nil before the first `update`.
    ///
    /// Range: nil or an interaction of the last level. Cost: O(1) to read. Deterministic.
    public var interaction: PhasePrismInteraction? { driver }

    /// The level of the last `update`, nil before the first.
    ///
    /// Range: nil or a validated level. Cost: O(1) to read. Deterministic.
    public private(set) var level: PhasePrismLevel?

    /// The accessibility frame pickables of the last snapshot (`PhasePrismPicking.elementPickables`), recomputed only
    /// when the snapshot or the level changes (internal; tests).
    private(set) var framing: [Pickable] = []

    /// An input view whose interactions use `settings`, named "phase-prism-input" for UI tests. Nothing is delivered
    /// before the first `update(level:snapshot:state:tick:)`.
    ///
    /// Range: any validated settings. Cost: O(1). Deterministic.
    public init(settings: PrismInputSettings = .standard) {
        self.settings = settings
        super.init(accessibilityIdentifier: "phase-prism-input")
    }

    /// Hands the view the level, the snapshot being drawn and the current play state, and refreshes the accessibility
    /// elements. A level other than the last one starts a new interaction (nothing selected or pending, the authored
    /// view framed for the view's aspect; nothing persisted). `tick` is the tick of the following events; nil uses
    /// `state.lastTick`. Events before the first update are ignored.
    ///
    /// Range: a snapshot compiled from `level`. Cost: O(Σ ring and cage part vertices) when the snapshot changed (new
    /// frame pickables), then O(pickables + controls) plus one readout per packet for the readings. Deterministic.
    public func update(level: PhasePrismLevel, snapshot: PrismSceneSnapshot, state: PrismPlayState,
                       tick: Int? = nil) {
        var newLevel: Bool = false
        if self.level != level || driver == nil {
            replaceDriver(PhasePrismInteraction(level: level, snapshot: snapshot, settings: settings,
                                                aspect: framingAspect))
            self.level = level
            newLevel = true
        }
        if newLevel || self.snapshot != snapshot {
            framing = PhasePrismPicking.elementPickables(snapshot, level: level)
        }
        setScene(snapshot: snapshot, state: state, tick: tick ?? state.lastTick)
    }

    /// The element model: `PhasePrismInputMap.controls(level:state:)` framed by `framing` through the shared
    /// projection (see the file header); empty before the first `update`.
    ///
    /// Range: chambers + sources + rings + cages elements (≤ 24 + 3 + 24 + 12). Cost: O(controls + pickables).
    /// Deterministic.
    public override func elementModel() -> [SceneElement] {
        guard let level, let state else { return [] }
        return projectedElements(controls: PhasePrismInputMap.controls(level: level, state: state), framing: framing)
    }

    /// Not supported: the view is made in code only.
    @available(*, unavailable)
    public required init?(coder: NSCoder) {
        fatalError("PhasePrismInputView is made in code only")
    }

    // MARK: Key titles

    /// The discoverability title of `command` (shown in the hardware-keyboard overlay): "Next chamber", "Previous
    /// chamber", "Next source", "Previous source", "Next ring", "Previous ring", "Next cage", "Previous cage", "Step
    /// dial forward" (+1), "Step dial back" (−1; any other direction "Step dial"), "Clear selection", and for the five
    /// history commands the shared titles of `PhasePrismInputMap.history` (lift M4: "Undo", "Redo", "Restart level",
    /// "Check", "Reset view").
    ///
    /// Range: any command; 16 distinct titles over the key table. Cost: O(1). Deterministic.
    public nonisolated static func title(_ command: PrismKeyCommand) -> String {
        if let shared = PhasePrismInputMap.history.title(of: command) { return shared }
        switch command {
        case .nextChamber: return "Next chamber"
        case .previousChamber: return "Previous chamber"
        case .nextSource: return "Next source"
        case .previousSource: return "Previous source"
        case .nextRing: return "Next ring"
        case .previousRing: return "Previous ring"
        case .nextCage: return "Next cage"
        case .previousCage: return "Previous cage"
        case .step(let direction):
            if direction > 0 { return "Step dial forward" }
            if direction < 0 { return "Step dial back" }
            return "Step dial"
        case .clearSelection: return "Clear selection"
        case .undo: return SceneHistoryCommand.undo.title
        case .redo: return SceneHistoryCommand.redo.title
        case .restart: return SceneHistoryCommand.restart.title
        case .check: return SceneHistoryCommand.check.title
        case .resetView: return SceneHistoryCommand.resetViewTitle
        }
    }
}

/// Phase Prism's interaction as the driver of `SceneInteractionView`: `orbit`, `camera`,
/// `handle(_:viewport:snapshot:state:tick:)`, `command(_:state:tick:)`, `accessibility(_:control:state:tick:)`,
/// `time(now:)`, `cancel()` and `reframe(viewport:)` are the controller's own; this adds the key table, its titles
/// and the reset command (the quiet rule is `SceneInteractionDriving`'s default).
extension PhasePrismInteraction: SceneInteractionDriving {
    /// The command "Reset view" on the container sends: `.resetView`. Range: fixed. Cost: O(1). Deterministic.
    public static var resetViewCommand: PrismKeyCommand { .resetView }

    /// The hardware-key table: `PhasePrismInputMap.bindings` (16 rows). Range: fixed. Cost: O(1). Deterministic.
    public static var keyBindings: [SceneKeyBinding<PrismKeyCommand>] { PhasePrismInputMap.bindings }

    /// The discoverability title of `command`: `PhasePrismInputView.title(_:)`. Range: any command. Cost: O(1).
    /// Deterministic.
    public static func keyTitle(_ command: PrismKeyCommand) -> String {
        PhasePrismInputView.title(command)
    }
}

/// `PrismInteractionOutput` under the shared quiet rule: its stored `actions`, `cameraChanged`, `feedback`,
/// `selection` and `pending` are the witnesses.
///
/// Cost: none added. Deterministic.
extension PrismInteractionOutput: TwistSelectionOutput {}

/// `PhasePrismInteraction`'s `selection` and `pending` for the shared quiet rule, so `isQuiet(_:before:)` is
/// `SceneInteractionDriving`'s default.
///
/// Cost: none added. Deterministic.
extension PhasePrismInteraction: TwistSelectionState {}
#endif
