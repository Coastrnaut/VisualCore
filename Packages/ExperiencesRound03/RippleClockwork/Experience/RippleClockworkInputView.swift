// RippleClockworkInputView — feature R03-G02-06 T-R03G0206-021 (agent E) (FR-R03G0206; spec clarification 2;
// research D2, D5, D8; data-model.md §ClockKeyCommand, §Accessibility element of gear g; contracts/interaction.md,
// section "RippleClockworkExperience (iOS)"). The UIKit bridge of the pure `RippleClockworkInteraction`: it holds no
// rules and draws nothing. Every helper a second game would copy comes from the shared bridge in `VisualCoreUI`
// (`SceneInputHost`, `SceneKeyCommands`, `SceneAccessibility`), so nothing here is copied from Harmonic Helix. Since
// R03-G05-06 T-010 the touch forwarding, the focus and resign-active observers and the accessibility refresh (gear
// elements, then the part elements as the host's trailing elements) are `SceneInputHost`'s. Since R03-G06-06
// T-R03G0606-038 (agent Q, lift L9) the whole body (entry points, gesture timeouts and cancel, touches, key commands,
// lifecycle, the accessibility refresh with its projection, grown frames and trailing part elements, and the
// "selected by focus" rule) is `SceneInteractionView`'s, driven through the conformance of
// `RippleClockworkInteraction` to `SceneInteractionDriving` at the end of this file. The key titles, the
// accessibility dispatch (`performAccessibility(id:action:)`, which selects the gear first as its own delivery) and
// the element models (gears, parts) stay here.
//
// - Touches become `PointerEvent`s in view points with `UITouch.timestamp` (never a clock read). Each touch gets the
//   smallest id ≥ 1 not held by another live touch (`SceneInputHost`), stable for the touch's life; a cancelled
//   touch is sent as `cancelled`. Leaving the window or the app resigning active cancels the whole gesture.
// - `keyCommands` are the 13 rows of the `ClockKeyCommand.table` key table (data-model.md §ClockKeyCommand): Tab /
//   ⇧Tab, → / ←, ↑ / ↓, Return, Escape, ⌘Z / ⇧⌘Z, ⌘R, Space and 0, built by `SceneKeyCommands.make`. Arrows are
//   never mirrored for right-to-left layouts.
// - Accessibility: one element per controllable gear from `SceneAccessibility.elements(for:in:showsResetView:handler:)`
//   over `controls(state:)`, framed by the shared projection (`SceneControls.elements`) of the snapshot's pickables
//   (ring pickable id = gear index = element id) through the interaction's camera at the view's size; a frame smaller
//   than the HUD touch target (44 pt × the text size factor, `HUDScale`) is grown about its centre
//   (`SceneElement.grown(minimum:viewport:)`). "Reset view" is a container action while `orbit.isMoved`. Increment and
//   decrement select the gear first when needed (`select(gear:state:)`), then send pending up or pending down on a
//   gear with a phase dial, faster or slower on a selector-only gear (research D8); activate selects the gear and, on
//   a dial gear, sends apply. The named actions Faster and Slower select the gear first; Undo, Redo, Restart and
//   Check send their commands. Moving VoiceOver focus onto a gear selects it; moving it off the gears clears a
//   selection that focus made.
// - Part elements — feature R03-G02-07 T-R03G0207-022 (agent G) (FR-R03G0207-009; US4 scenario 3; contracts/guide.md
//   §iOS), as Harmonic Helix's ring elements of R03-G01-07: after the gear elements, one read-only element (trait
//   `.staticText`, no actions) per visible node, labelled `RippleClockworkInteraction.nodeLabel(level:node:)` ("Node 2
//   of 3, triangle, tick 288"), then one per visible capsule, labelled `capsuleLabel(level:volume:)` ("Capsule 1,
//   crosses"). Their frames are the projected bounds of the node spheres (pickable id 100 + n) and volume capsules
//   (200 + v) through the same camera as the gears, grown to the minimum touch target the same way
//   (`SceneElement.grown(minimum:viewport:)`); a part wholly outside the view has no element. An unchanged part
//   layout keeps its elements, so VoiceOver keeps its focus.
// - Every output of the interaction goes to `handler`, in order. The caller applies the actions, reports refusals
//   with `RippleClockworkInteraction.rejected(_:action:state:)`, sets the drawing's highlight and preview and calls
//   `update(snapshot:state:tick:)`.
//
// The entry points `send(_:)`, `perform(_:)`, `performAccessibility(id:action:)`, `accessibilityFocus(gear:)` and
// `time(now:)` let simulator tests drive the view without real `UITouch` objects.
// R03-G08-06 T-R03G0806-007 (research D8, lift M4): the five history key titles ("Undo", "Redo", "Restart level",
// "Check", "Reset view") are the shared `SceneHistoryCommand.title` and `SceneHistoryCommand.resetViewTitle`.
#if os(iOS)
import Foundation
import RippleClockworkCore
import RippleClockworkScene
import UIKit
import VisualCoreExperience
import VisualCoreMath
import VisualCoreScenes
import VisualCoreUI

/// The UIKit input bridge of Ripple Clockwork: touches, hardware keys and VoiceOver or Switch Control actions in, the
/// pure interaction's outputs out (see the file header). The body is `SceneInteractionView`'s; this class supplies the
/// element models, the accessibility dispatch and the key titles.
///
/// Cost: O(1) per touch or key plus the interaction's own cost; an accessibility refresh is O(pickables + gears).
/// Deterministic: the same events, commands and updates give the same outputs, in the same order.
@MainActor
public final class RippleClockworkInputView: SceneInteractionView<RippleClockworkInteraction> {
    /// The pure interaction (selection, pending turn, camera orbit) after the last event: the base's `driver`, set
    /// at init, so never absent.
    ///
    /// Range: an interaction of the level the view was made for. Cost: O(1) to read. Deterministic.
    public var interaction: RippleClockworkInteraction { driver ?? initialInteraction }

    /// The interaction the view was made with (the fallback of `interaction`; the base's `driver` is set at init).
    private let initialInteraction: RippleClockworkInteraction

    /// The pickables of the last snapshot (recomputed only when the snapshot changes).
    private(set) var pickables: [Pickable] = []

    /// One read-only element per visible node, then per visible capsule, after the gear elements (internal; tests;
    /// R03-G02-07): trait `.staticText`, framed at the part's projected bounds grown to the minimum touch target. The
    /// base's `trailingObjectElements`.
    var partElements: [UIAccessibilityElement] { trailingObjectElements }

    /// An input view driving `interaction`; `handler` receives every output. Nothing is delivered before the first
    /// `update(snapshot:state:tick:)`. Cost: O(1).
    public init(interaction: RippleClockworkInteraction,
                handler: @escaping @MainActor (ClockInteractionOutput) -> Void) {
        initialInteraction = interaction
        super.init(accessibilityIdentifier: "ripple-clockwork-input", selectsOnFocus: true)
        replaceDriver(interaction)
        onOutput = { (output: ClockInteractionOutput) in handler(output) }
    }

    /// Not supported: the view is made in code only.
    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("RippleClockworkInputView is made in code only")
    }

    /// Hands the view the snapshot being drawn (normally the preview snapshot at the settings plus the pending turn),
    /// the current play state and tick, and refreshes the accessibility elements. Events before the first update are
    /// ignored.
    ///
    /// Range: any snapshot of the interaction's level. Cost: O(parts) when the snapshot changed (new pickables, at
    /// most 38), then O(pickables + gears). Deterministic.
    public func update(snapshot: ClockSceneSnapshot, state: RippleClockworkState, tick: Int) {
        if self.snapshot != snapshot {
            pickables = RippleClockworkPicking.pickables(level: interaction.level, snapshot: snapshot)
        }
        setScene(snapshot: snapshot, state: state, tick: tick)
    }

    // MARK: Accessibility dispatch

    /// Routes one accessibility action of gear `id` (or "Reset view", id −1) exactly as VoiceOver and Switch Control
    /// do (research D8): increment and decrement select the gear first when it is not selected, then send pending up
    /// or pending down on a gear with a phase dial, faster or slower on a selector-only gear; activate selects the
    /// gear and sends apply on a dial gear; Faster and Slower select the gear, then shift; Undo, Redo, Restart and
    /// Check send their commands; reset view sends `resetView`.
    ///
    /// Range: any id and action. Cost: O(1) plus the interaction's. Deterministic.
    public override func performAccessibility(id: Int, action: ControlAction) {
        guard state != nil else { return }
        if case .activate = action, id == SceneAccessibility.resetViewID {
            perform(.resetView)
            return
        }
        guard let command = interaction.accessibilityCommand(action, gear: id) else { return }
        if RippleClockworkInteraction.selectsFirst(command) { focusGear(id) }
        perform(command)
    }

    /// Accessibility focus moved onto gear `gear` (nil: off the gears): selects that gear when it is not selected;
    /// nil clears the selection only when focus made it (the base's "selected by focus" rule). The focus
    /// notification reaches it through `accessibilityFocus(id:)`; tests call it directly.
    func accessibilityFocus(gear: Int?) {
        accessibilityFocus(id: gear)
    }

    /// Selects gear `id` through `select(gear:state:)` when it is not the selected gear.
    private func focusGear(_ id: Int) {
        apply { (current: inout RippleClockworkInteraction, state: RippleClockworkState) -> ClockInteractionOutput? in
            current.selection != id ? current.select(gear: id, state: state) : nil
        }
    }

    // MARK: Keys

    /// The discoverability title of `command` (shown in the hardware-keyboard overlay); the five history commands use
    /// the shared `SceneHistoryCommand` titles "Undo", "Redo", "Restart level", "Check", "Reset view" (R03-G08-06
    /// lift M4). Cost: O(1). Deterministic.
    nonisolated static func title(_ command: ClockKeyCommand) -> String {
        switch command {
        case .nextGear: return "Next gear"
        case .previousGear: return "Previous gear"
        case .pendingUp: return "Turn forward"
        case .pendingDown: return "Turn back"
        case .apply: return "Apply turn"
        case .clearPending: return "Cancel turn"
        case .faster: return "Faster"
        case .slower: return "Slower"
        case .undo: return SceneHistoryCommand.undo.title
        case .redo: return SceneHistoryCommand.redo.title
        case .restart: return SceneHistoryCommand.restart.title
        case .check: return SceneHistoryCommand.check.title
        case .resetView: return SceneHistoryCommand.resetViewTitle
        }
    }

    // MARK: Element models

    /// The gear controls of the current state, framed by the snapshot's pickables through the interaction's camera
    /// at the view's size and grown to the minimum touch target (`projectedElements(controls:framing:)`).
    ///
    /// Range: one entry per controllable gear, hidden entries included. Cost: O(pickables + gears). Deterministic.
    public override func elementModel() -> [SceneElement] {
        guard let state else { return [] }
        return projectedElements(controls: interaction.controls(state: state), framing: pickables)
    }

    /// The node, then capsule controls of the level (`partControls(level:)`), framed the same way; the base keeps
    /// one read-only element per visible part after the gears (R03-G02-07).
    ///
    /// Range: one entry per node and volume. Cost: O(pickables + parts). Deterministic.
    public override func trailingElements() -> [SceneElement] {
        projectedElements(controls: Self.partControls(level: interaction.level), framing: pickables)
    }

    /// The pickable id of node n: 100 + n, as `RippleClockworkPicking` numbers the node spheres (its constant is
    /// internal to the scene module).
    static let nodePickableBase: Int = 100
    /// The pickable id of volume v: 200 + v, as `RippleClockworkPicking` numbers the volume capsules.
    static let capsulePickableBase: Int = 200

    /// One read-only control per node of `level` (id 100 + n, label `RippleClockworkInteraction.nodeLabel(level:
    /// node:)`), then one per volume (id 200 + v, label `capsuleLabel(level:volume:)`), no actions (R03-G02-07). An
    /// empty label is left out (`ObjectControl` refuses it), and an invalid set gives no controls.
    ///
    /// Range: any level (at most 12 nodes and 16 volumes). Cost: O(nodes + volumes). Deterministic.
    static func partControls(level: RippleClockworkLevel) -> SceneControls {
        var list: [ObjectControl] = []
        for n in level.nodes.indices {
            let label: String = RippleClockworkInteraction.nodeLabel(level: level, node: n)
            if let control = try? ObjectControl(id: nodePickableBase + n, label: label) { list.append(control) }
        }
        for v in level.volumes.indices {
            let label: String = RippleClockworkInteraction.capsuleLabel(level: level, volume: v)
            if let control = try? ObjectControl(id: capsulePickableBase + v, label: label) { list.append(control) }
        }
        return (try? SceneControls(list)) ?? noPartControls
    }

    /// An empty control set; the force-try cannot trap (no control, no duplicate), as Harmonic Helix's `noControls`.
    static let noPartControls: SceneControls = try! SceneControls([])
}

/// `RippleClockworkInteraction` as the driver of `SceneInteractionView` (R03-G06-06 T-R03G0606-038): `orbit`,
/// `camera`, `handle`, `time` and `cancel` are the interaction's own; it does not re-frame on layout (the default).
extension RippleClockworkInteraction: SceneInteractionDriving {
    /// The container's "Reset view" id, −1 (`SceneAccessibility.resetViewID`, which is main-actor isolated).
    fileprivate static let containerID: Int = -1

    /// True when an accessibility action sending `command` selects its gear first: pending up or down, apply,
    /// faster, slower (research D8).
    ///
    /// Range: any command. Cost: O(1). Deterministic.
    static func selectsFirst(_ command: ClockKeyCommand) -> Bool {
        switch command {
        case .pendingUp, .pendingDown, .apply, .faster, .slower: return true
        default: return false
        }
    }

    /// One key command: the interaction's `handle(_:state:tick:)`.
    ///
    /// Range: any command. Cost: O(gears). Deterministic.
    public mutating func command(_ command: ClockKeyCommand, state: RippleClockworkState,
                                 tick: Int) -> ClockInteractionOutput {
        handle(command, state: state, tick: tick)
    }

    /// The pure form of the view's accessibility dispatch, for host transcripts: activate on id −1 sends
    /// `resetView`; otherwise the command is `accessibilityCommand(_:gear:)`, and pending up or down, apply, faster
    /// and slower select gear `id` first when it is not selected. The output is the command's (the selection is
    /// folded into it); no command changes nothing and returns the current selection and pending turn.
    /// `RippleClockworkInputView` overrides `performAccessibility(id:action:)` and delivers the selection as its own
    /// output instead of calling this.
    ///
    /// Range: any action and id. Cost: O(gears). Deterministic.
    public mutating func accessibility(_ action: ControlAction, control id: Int, state: RippleClockworkState,
                                       tick: Int) -> ClockInteractionOutput {
        if case .activate = action, id == Self.containerID { return handle(.resetView, state: state, tick: tick) }
        guard let command = accessibilityCommand(action, gear: id) else {
            return ClockInteractionOutput(selection: selection, pending: pending)
        }
        if Self.selectsFirst(command), selection != id { _ = select(gear: id, state: state) }
        return handle(command, state: state, tick: tick)
    }

    /// The selected gear, for the "selected by focus" rule.
    ///
    /// Range: nil or a gear index. Cost: O(1). Deterministic.
    public var focusSelection: Int? { selection }

    /// Selects gear `id` (nil: clears) through `select(gear:state:)`.
    ///
    /// Range: nil or any id. Cost: O(1). Deterministic.
    public mutating func selectForFocus(_ id: Int?, state: RippleClockworkState) -> ClockInteractionOutput? {
        select(gear: id, state: state)
    }

    /// True when `output` leaves no gear selected.
    ///
    /// Range: any output. Cost: O(1). Deterministic.
    public static func clearsFocusSelection(_ output: ClockInteractionOutput) -> Bool {
        output.selection == nil
    }

    /// The command "Reset view" on the container sends: `.resetView`.
    ///
    /// Range: `.resetView`. Cost: O(1). Deterministic.
    public static var resetViewCommand: ClockKeyCommand { .resetView }

    /// The hardware-key table: `ClockKeyCommand.table` (13 rows).
    ///
    /// Range: the table's rows. Cost: O(1). Deterministic.
    public static var keyBindings: [SceneKeyBinding<ClockKeyCommand>] { ClockKeyCommand.table }

    /// The discoverability title of `command`: `RippleClockworkInputView.title(_:)`.
    ///
    /// Range: any command. Cost: O(1). Deterministic.
    public static func keyTitle(_ command: ClockKeyCommand) -> String {
        RippleClockworkInputView.title(command)
    }
}

/// `ClockInteractionOutput` under the shared quiet rule (R03-G07-06 T-R03G0706-009, lift L5): its stored `actions`,
/// `cameraChanged`, `feedback`, `selection` and `pending` are the witnesses.
extension ClockInteractionOutput: TwistSelectionOutput {}

/// `RippleClockworkInteraction`'s `selection` and `pending` for the shared quiet rule (R03-G07-06 lift L5), so
/// `isQuiet(_:before:)` is `SceneInteractionDriving`'s default.
extension RippleClockworkInteraction: TwistSelectionState {}
#endif
