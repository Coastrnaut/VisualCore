// HarmonicHelixInputView — feature R03-G01-06 T-R03G0106-017 (agent C) (FR-R03G0106-001, 006, 007; research D8;
// plan §Architecture and data flow; contracts/interaction.md, section "HarmonicHelixExperience (iOS)"). The UIKit
// bridge of the pure `HarmonicHelixInteraction`: it holds no rules and draws nothing.
//
// - Touches become `PointerEvent`s in view points with `UITouch.timestamp` (never a clock read). Each touch gets the
//   smallest id ≥ 1 not held by another live touch, stable for the touch's life; a cancelled touch is sent as
//   `cancelled`. Leaving the window or the app resigning active cancels the whole gesture (`cancel()`).
// - `keyCommands` are the 11 commands of the `HelixKeyCommand` key table (data-model.md): Tab / ⇧Tab, → / ←,
//   Return, Escape, ⌘Z / ⇧⌘Z, ⌘R, Space and 0. Arrows are never mirrored for right-to-left layouts.
// - Accessibility: one element per visible dial from `SceneAccessibility.elements(for:in:showsResetView:handler:)`
//   over `controls(state:)`, framed by the shared projection (`SceneControls.elements`) of the snapshot's pickables
//   through the interaction's camera at the view's size; a frame smaller than the HUD touch target (44 pt × the text
//   size factor, `HUDScale`) is grown about its centre. "Reset view" is a container action while `orbit.isMoved`.
//   Increment, decrement and activate select the dial first when needed (`select(dial:)`), then send pending up,
//   pending down or apply; the named actions Undo, Redo, Restart and Check send their commands. Moving VoiceOver focus
//   onto a dial selects it; moving it off the dials clears a selection that focus made.
// - Every output of the interaction goes to `handler`, in order. The caller applies the actions, reports refusals
//   with `HarmonicHelixInteraction.rejected(_:action:)` and calls `update(snapshot:state:tick:)`.
//
// The entry points `send(_:)`, `perform(_:)`, `performAccessibility(id:action:)`, `accessibilityFocus(dial:)` and
// `time(now:)` let simulator tests drive the view without real `UITouch` objects.
//
// Shared kit (R03-G02-06 T-R03G0206-024, research D1): the key commands come from `SceneKeyCommands.make` over
// `HelixKeyBinding.sceneTable` (each command's property list is its table row), the touch target from
// `SceneTextSize.minimumTarget(for:)` and the grown frames from `SceneElement.grown(minimum:viewport:)`; nothing here
// is copied into another game. R03-G05-06 T-R03G0506-010 (research D9): the touch forwarding (pointer ids), the focus
// and resign-active observers and the accessibility refresh, ring elements included, are `SceneInputHost`'s.
// R03-G06-06 T-R03G0606-038 (agent Q, lift L9): the whole body (entry points, gesture timeouts and cancel, touches,
// key commands, lifecycle, the accessibility refresh with its projection, grown frames and trailing ring elements, and
// the "selected by focus" rule) is `SceneInteractionView`'s, driven through the conformance of
// `HarmonicHelixInteraction` to `SceneInteractionDriving` at the end of this file. The key titles, the accessibility
// dispatch (`performAccessibility(id:action:)`, which selects the dial first as its own delivery) and the element
// models (dials, rings) stay here.
// R03-G08-06 T-R03G0806-007 (research D8, lift M4): the five history key titles ("Undo", "Redo", "Restart level",
// "Check", "Reset view") are the shared `SceneHistoryCommand.title` and `SceneHistoryCommand.resetViewTitle`, and
// `namedCommand(_:)` forwards to the shared `HelixKeyCommand.command(action:)` (the same four names).
#if os(iOS)
import Foundation
import HarmonicHelixCore
import HarmonicHelixScene
import UIKit
import VisualCoreExperience
import VisualCoreMath
import VisualCoreScenes
import VisualCoreUI

/// The UIKit input bridge of Harmonic Helix: touches, hardware keys and VoiceOver or Switch Control actions in, the
/// pure interaction's outputs out (see the file header). The body is `SceneInteractionView`'s; this class supplies the
/// element models, the accessibility dispatch and the key titles.
///
/// Cost: O(1) per touch or key plus the interaction's own cost; an accessibility refresh is O(pickables + dials).
/// Deterministic: the same events, commands and updates give the same outputs, in the same order.
@MainActor
public final class HarmonicHelixInputView: SceneInteractionView<HarmonicHelixInteraction> {
    /// The pure interaction (selection, pending turn, camera orbit) after the last event: the base's `driver`, set
    /// at init, so never absent.
    ///
    /// Range: an interaction of the level the view was made for. Cost: O(1) to read. Deterministic.
    public var interaction: HarmonicHelixInteraction { driver ?? initialInteraction }

    /// The interaction the view was made with (the fallback of `interaction`; the base's `driver` is set at init).
    private let initialInteraction: HarmonicHelixInteraction

    /// The pickables of the last snapshot (recomputed only when the snapshot changes).
    private var pickables: [Pickable] = []

    /// One read-only element per visible ring, after the dial elements (internal; tests): label "ring k of spiral n,
    /// shape", trait `.staticText`, framed at the ring's projected bounds grown to the minimum touch target like the
    /// dials (R03-G01-07 FR-009). A ring wholly outside the view has no element, as a hidden dial has none. The
    /// base's `trailingObjectElements`.
    var ringElements: [UIAccessibilityElement] { trailingObjectElements }

    /// An input view driving `interaction`; `handler` receives every output. Nothing is delivered before the first
    /// `update(snapshot:state:tick:)`. Cost: O(1).
    public init(interaction: HarmonicHelixInteraction,
                handler: @escaping @MainActor (HelixInteractionOutput) -> Void) {
        initialInteraction = interaction
        super.init(accessibilityIdentifier: "harmonic-helix-input", selectsOnFocus: true)
        replaceDriver(interaction)
        onOutput = { (output: HelixInteractionOutput) in handler(output) }
    }

    /// Not supported: the view is made in code only.
    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("HarmonicHelixInputView is made in code only")
    }

    /// Hands the view the snapshot being drawn (normally the preview snapshot at the steps plus the pending turn),
    /// the current play state and tick, and refreshes the accessibility elements. Events before the first update
    /// are ignored.
    ///
    /// Range: any snapshot of the interaction's level. Cost: O(parts) when the snapshot changed (new pickables), then
    /// O(pickables + dials). Deterministic.
    public func update(snapshot: HelixSceneSnapshot, state: HarmonicHelixState, tick: Int) {
        if self.snapshot != snapshot {
            pickables = HarmonicHelixPicking.pickables(level: interaction.level, snapshot: snapshot)
        }
        setScene(snapshot: snapshot, state: state, tick: tick)
    }

    // MARK: Accessibility dispatch

    /// Routes one accessibility action of dial `id` (or "Reset view", id −1) exactly as VoiceOver and Switch Control
    /// do: increment, decrement and activate select the dial first when it is not selected, then send pending up,
    /// pending down or apply; Undo, Redo, Restart and Check send their commands; reset view sends `resetView`.
    ///
    /// Range: any id and action. Cost: O(1) plus the interaction's. Deterministic.
    public override func performAccessibility(id: Int, action: ControlAction) {
        guard state != nil else { return }
        switch action {
        case .resetView:
            perform(.resetView)
        case .increment:
            focusDial(id)
            perform(.pendingUp)
        case .decrement:
            focusDial(id)
            perform(.pendingDown)
        case .activate:
            if id == SceneAccessibility.resetViewID {
                perform(.resetView)
                return
            }
            focusDial(id)
            perform(.apply)
        case .named(let name):
            if let command = Self.namedCommand(name) { perform(command) }
        }
    }

    /// Accessibility focus moved onto dial `dial` (nil: off the dials): selects that dial when it is not selected;
    /// nil clears the selection only when focus made it (the base's "selected by focus" rule). The focus
    /// notification reaches it through `accessibilityFocus(id:)`; tests call it directly.
    func accessibilityFocus(dial: Int?) {
        accessibilityFocus(id: dial)
    }

    /// Selects dial `id` through `select(dial:)` when it is not the selected dial.
    private func focusDial(_ id: Int) {
        apply { (current: inout HarmonicHelixInteraction, state: HarmonicHelixState) -> HelixInteractionOutput? in
            current.selection != id ? current.select(dial: id, state: state) : nil
        }
    }

    /// The command of a named accessibility action of a dial: Undo, Redo, Restart, Check (research D8); any other
    /// name nil. The shared lookup `HelixKeyCommand.command(action:)` (`SceneHistoryCommand.named`, R03-G08-06).
    nonisolated static func namedCommand(_ name: String) -> HelixKeyCommand? {
        HelixKeyCommand.command(action: name)
    }

    // MARK: Keys

    /// The discoverability title of `command` (shown in the hardware-keyboard overlay); the five history commands use
    /// the shared `SceneHistoryCommand` titles "Undo", "Redo", "Restart level", "Check", "Reset view" (R03-G08-06
    /// lift M4). Cost: O(1). Deterministic.
    nonisolated static func title(_ command: HelixKeyCommand) -> String {
        switch command {
        case .nextDial: return "Next spiral"
        case .previousDial: return "Previous spiral"
        case .pendingUp: return "Turn forward"
        case .pendingDown: return "Turn back"
        case .apply: return "Apply turn"
        case .clearPending: return "Cancel turn"
        case .undo: return SceneHistoryCommand.undo.title
        case .redo: return SceneHistoryCommand.redo.title
        case .restart: return SceneHistoryCommand.restart.title
        case .check: return SceneHistoryCommand.check.title
        case .resetView: return SceneHistoryCommand.resetViewTitle
        }
    }

    // MARK: Element models

    /// The HUD touch target in points for `category` (`HUDScale.touchTarget`, 44 pt at the default text size):
    /// `SceneTextSize.minimumTarget(for:)` (internal; tests).
    static func minimumTarget(for category: UIContentSizeCategory) -> Double {
        SceneTextSize.minimumTarget(for: category)
    }

    /// The dial controls of the current state, framed by the dial pickables through the interaction's camera at the
    /// view's size and grown to the minimum touch target (`projectedElements(controls:framing:)`).
    ///
    /// Range: one entry per dial, hidden entries included. Cost: O(pickables + dials). Deterministic.
    public override func elementModel() -> [SceneElement] {
        guard let state else { return [] }
        let framing: [Pickable] = HarmonicHelixPicking.dialPickables(level: interaction.level, pickables: pickables)
        return projectedElements(controls: interaction.controls(state: state), framing: framing)
    }

    /// The ring controls of the level (`HarmonicHelixInteraction.ringControls(level:)`), framed by the snapshot's
    /// pickables the same way; the base keeps one read-only element per visible ring after the dials.
    ///
    /// Range: one entry per ring. Cost: O(pickables + rings). Deterministic.
    public override func trailingElements() -> [SceneElement] {
        projectedElements(controls: HarmonicHelixInteraction.ringControls(level: interaction.level),
                          framing: pickables)
    }
}

/// `HarmonicHelixInteraction` as the driver of `SceneInteractionView` (R03-G06-06 T-R03G0606-038): `orbit`, `camera`,
/// `handle`, `time` and `cancel` are the interaction's own; it does not re-frame on layout (the default).
extension HarmonicHelixInteraction: SceneInteractionDriving {
    /// The container's "Reset view" id, −1 (`SceneAccessibility.resetViewID`, which is main-actor isolated).
    fileprivate static let containerID: Int = -1

    /// One key command: the interaction's `handle(_:state:tick:)`.
    ///
    /// Range: any command. Cost: O(1). Deterministic.
    public mutating func command(_ command: HelixKeyCommand, state: HarmonicHelixState,
                                 tick: Int) -> HelixInteractionOutput {
        handle(command, state: state, tick: tick)
    }

    /// The pure form of the view's accessibility dispatch, for host transcripts: increment, decrement and activate
    /// select dial `id` first when it is not selected, then send pending up, pending down or apply; reset view (and
    /// activate on id −1) sends `resetView`; Undo, Redo, Restart and Check send their commands. The output is the
    /// command's (the selection is folded into it); an unknown name changes nothing and returns the current
    /// selection and pending turn. `HarmonicHelixInputView` overrides `performAccessibility(id:action:)` and
    /// delivers the selection as its own output instead of calling this.
    ///
    /// Range: any action and id. Cost: O(1). Deterministic.
    public mutating func accessibility(_ action: ControlAction, control id: Int, state: HarmonicHelixState,
                                       tick: Int) -> HelixInteractionOutput {
        let command: HelixKeyCommand
        var selects: Bool = true
        switch action {
        case .resetView:
            command = .resetView
            selects = false
        case .increment:
            command = .pendingUp
        case .decrement:
            command = .pendingDown
        case .activate:
            selects = id != Self.containerID
            command = selects ? .apply : .resetView
        case .named(let name):
            guard let named = HarmonicHelixInputView.namedCommand(name) else {
                return HelixInteractionOutput(selection: selection, pending: pending)
            }
            command = named
            selects = false
        }
        if selects, selection != id { _ = select(dial: id, state: state) }
        return handle(command, state: state, tick: tick)
    }

    /// The selected dial, for the "selected by focus" rule.
    ///
    /// Range: nil or a dial index. Cost: O(1). Deterministic.
    public var focusSelection: Int? { selection }

    /// Selects dial `id` (nil: clears) through `select(dial:state:)`.
    ///
    /// Range: nil or any id. Cost: O(1). Deterministic.
    public mutating func selectForFocus(_ id: Int?, state: HarmonicHelixState) -> HelixInteractionOutput? {
        select(dial: id, state: state)
    }

    /// True when `output` leaves no dial selected.
    ///
    /// Range: any output. Cost: O(1). Deterministic.
    public static func clearsFocusSelection(_ output: HelixInteractionOutput) -> Bool {
        output.selection == nil
    }

    /// The command "Reset view" on the container sends: `.resetView`.
    ///
    /// Range: `.resetView`. Cost: O(1). Deterministic.
    public static var resetViewCommand: HelixKeyCommand { .resetView }

    /// The hardware-key table: `HelixKeyBinding.sceneTable` (11 rows, in `HelixKeyCommand.allCases` order).
    ///
    /// Range: the table's rows. Cost: O(1). Deterministic.
    public static var keyBindings: [SceneKeyBinding<HelixKeyCommand>] { HelixKeyBinding.sceneTable }

    /// The discoverability title of `command`: `HarmonicHelixInputView.title(_:)`.
    ///
    /// Range: any command. Cost: O(1). Deterministic.
    public static func keyTitle(_ command: HelixKeyCommand) -> String {
        HarmonicHelixInputView.title(command)
    }
}

/// `HelixInteractionOutput` under the shared quiet rule (R03-G07-06 T-R03G0706-009, lift L5): its stored `actions`,
/// `cameraChanged`, `feedback`, `selection` and `pending` are the witnesses.
extension HelixInteractionOutput: TwistSelectionOutput {}

/// `HarmonicHelixInteraction`'s `selection` and `pending` for the shared quiet rule (R03-G07-06 lift L5), so
/// `isQuiet(_:before:)` is `SceneInteractionDriving`'s default.
extension HarmonicHelixInteraction: TwistSelectionState {}
#endif
