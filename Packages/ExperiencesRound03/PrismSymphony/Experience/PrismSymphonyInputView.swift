// PrismSymphonyInputView — feature R03-G03-06 T-R03G0306-020 (agent E) (FR-R03G0306-006, 007, 008; spec
// clarifications 3 and 5; research D6; data-model.md §PrismKeyCommand, §Accessibility elements; contracts/
// interaction.md, section "PrismSymphonyExperience (iOS)"). The UIKit bridge of the pure `PrismSymphonyInteraction`:
// it holds no rules and draws nothing. Every helper a second game would copy comes from the shared bridge in
// `VisualCoreUI`, so nothing here is copied from another game. Since R03-G06-06 T-R03G0606-012 (lift L9) the body
// (dispatch of touches, keys and accessibility actions, the gesture timeouts and cancel, the observers, the key
// commands and the accessibility refresh) is `SceneInteractionView`'s, driven through the conformance of
// `PrismSymphonyInteraction` to `SceneInteractionDriving` at the end of this file; the plumbing below it is
// `SceneInputHost`'s.
//
// - Touches become `PointerEvent`s in view points with `UITouch.timestamp` (never a clock read). Each touch gets the
//   smallest id ≥ 1 not held by another live touch (`SceneInputHost`), stable for the touch's life; a cancelled
//   touch is sent as `cancelled`. Leaving the window or the app resigning active cancels the whole gesture.
// - `keyCommands` are the 22 rows (14 kinds) of `PrismSymphonyInputMap.bindings` (data-model.md §PrismKeyCommand):
//   Tab / ⇧Tab, R / ⇧R, → / ←, 1 … 9, Return, Escape, ⌘Z / ⇧⌘Z, ⌘R, Space and 0, built by
//   `SceneKeyCommands.make` and titled by `title(_:)`. Arrows are never mirrored for right-to-left layouts.
// - Accessibility: one element per entry of `PrismSymphonyInputMap.controls(level:state:pending:)` (adjustable
//   prisms, fixed prisms, chord rings; control id = pickable id: prism p is p, ring j is 100 + j), framed by the
//   shared projection (`projectedElements(controls:framing:)`) of the snapshot's pickables
//   (`PrismSymphonyPicking.pickables`) through the interaction's camera at the view's size; a frame smaller than the
//   HUD touch target (44 pt × the text size factor) is grown about its centre. "Reset view" is a container action
//   while `orbit.isMoved`. On an adjustable prism, increment and decrement select the prism first when needed
//   (`select(prism:state:)`), then send pending up or pending down; activate selects it and sends apply. Activating
//   a ring selects it (`select(ring:state:)`); a fixed prism's activation is left to the interaction's refusal path
//   (nothing is sent here). The named actions Undo, Redo, Restart and Check send their commands. Moving VoiceOver
//   focus onto an adjustable prism or a ring selects it.
// - The tick of every event is the one handed to `update`, by default the state's `lastTick` (the play accepts a tick
//   ≥ `lastTick`, so no event is refused as stale).
// - Every output of the interaction goes to `onOutput`, in order. The caller applies the actions, reports refusals
//   with `PrismSymphonyInteraction.rejected(_:action:state:)`, sets the drawing's highlight
//   (`PrismSymphonyLitDrawing.setHighlight(_:gain:)`) and preview (`previewSettings`) and calls `update` again.
//
// The entry points `send(_:)`, `perform(_:)`, `performAccessibility(id:action:)`, `accessibilityFocus(id:)` and
// `time(now:)` let simulator tests drive the view without real `UITouch` objects.
// R03-G08-06 T-R03G0806-007 (research D8, lift M4): the five history key titles ("Undo", "Redo", "Restart level",
// "Check", "Reset view") are the shared `SceneHistoryCommand.title` and `SceneHistoryCommand.resetViewTitle`.
#if os(iOS)
import Foundation
import PrismSymphonyCore
import PrismSymphonyScene
import UIKit
import VisualCoreMath
import VisualCoreScenes
import VisualCoreUI

/// The UIKit input bridge of Prism Symphony: touches, hardware keys and VoiceOver or Switch Control actions in, the
/// pure interaction's outputs out (see the file header). The body is `SceneInteractionView`'s; this class builds the
/// interaction, supplies the element model and the focus rule.
///
/// Cost: O(1) per touch or key plus the interaction's own cost; an accessibility refresh is O(pickables + controls).
/// Deterministic: the same updates, events and commands give the same outputs, in the same order.
@MainActor
public final class PrismSymphonyInputView: SceneInteractionView<PrismSymphonyInteraction> {
    /// The input settings every interaction of this view is made with (step travel, touch radius, highlight gain).
    public let settings: PrismSymphonyInputSettings

    /// The pure interaction (selection, pending step, camera orbit) after the last event; nil before the first
    /// `update`. A different level makes a new one (nothing selected, the authored view). The base's `driver`.
    ///
    /// Range: nil or an interaction of the last level. Cost: O(1) to read. Deterministic.
    public var interaction: PrismSymphonyInteraction? { driver }

    /// The level of the last `update`, nil before the first.
    private var level: PrismSymphonyLevel?
    /// The pickables of the last snapshot (recomputed only when the snapshot changes; internal, tests).
    private(set) var pickables: [Pickable] = []

    /// The control id of ring j is `ringIDBase` + j, as `PrismSymphonyPicking` numbers the ring pickables.
    static let ringIDBase: Int = PrismSymphonyPicking.ringBase
    /// The first id past the rings (voices start at 200).
    static let ringIDEnd: Int = 200

    /// An input view whose interactions use `settings`. Nothing is delivered before the first
    /// `update(level:snapshot:state:tick:)`. Cost: O(1).
    public init(settings: PrismSymphonyInputSettings = .standard) {
        self.settings = settings
        super.init(accessibilityIdentifier: "prism-symphony-input")
    }

    /// Not supported: the view is made in code only.
    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("PrismSymphonyInputView is made in code only")
    }

    /// Hands the view the level, the snapshot being drawn (normally the preview snapshot at the pending setting) and
    /// the current play state, and refreshes the accessibility elements. A level other than the last one starts a new
    /// interaction (nothing selected, the authored view; clarification 4: nothing persisted). `tick` is the tick of
    /// the following events; nil uses `state.lastTick`. Events before the first update are ignored.
    ///
    /// Range: a snapshot compiled from `level`. Cost: O(parts) when the snapshot changed (new pickables, at most 34),
    /// then O(pickables + controls). Deterministic.
    public func update(level: PrismSymphonyLevel, snapshot: PrismSceneSnapshot, state: PrismSymphonyState,
                       tick: Int? = nil) {
        if self.level != level || driver == nil {
            replaceDriver(PrismSymphonyInteraction(level: level, snapshot: snapshot, settings: settings))
            self.level = level
        }
        if self.snapshot != snapshot { pickables = PrismSymphonyPicking.pickables(snapshot) }
        setScene(snapshot: snapshot, state: state, tick: tick ?? state.lastTick)
    }

    // MARK: Game hooks

    /// The input map's controls (with the interaction's pending step), framed by the snapshot's pickables through
    /// the interaction's camera at the view's size (`projectedElements(controls:framing:)`).
    ///
    /// Range: one entry per control. Cost: O(pickables + controls). Deterministic.
    public override func elementModel() -> [SceneElement] {
        guard let interaction = driver, let level, let state else { return [] }
        let list: [ObjectControl] = PrismSymphonyInputMap.controls(level: level, state: state,
                                                                   pending: interaction.pending)
        return projectedElements(controls: list, framing: pickables)
    }

    /// Accessibility focus moved onto control `id` (nil: off the controls): an adjustable prism or a ring that is not
    /// selected becomes selected; a fixed prism, nil or an unknown id changes nothing. The focus notification calls
    /// this; tests call it directly.
    ///
    /// Range: nil or any id. Cost: O(controls). Deterministic.
    public override func accessibilityFocus(id: Int?) {
        guard let id else { return }
        if let ring = Self.ring(ofID: id) {
            selectRing(ring)
        } else if isAdjustablePrism(id) {
            selectPrism(id)
        }
    }

    // MARK: Selection

    /// Selects adjustable prism `prism` through `select(prism:state:)` when it is not the selection.
    private func selectPrism(_ prism: Int) {
        apply { (current: inout PrismSymphonyInteraction, state: PrismSymphonyState) -> PrismInteractionOutput? in
            current.selection != .prism(prism) ? current.select(prism: prism, state: state) : nil
        }
    }

    /// Selects ring `ring` through `select(ring:state:)` when it is not the selection.
    private func selectRing(_ ring: Int) {
        apply { (current: inout PrismSymphonyInteraction, state: PrismSymphonyState) -> PrismInteractionOutput? in
            current.selection != .ring(ring) ? current.select(ring: ring, state: state) : nil
        }
    }

    /// The ring index of control id `id` (100 + j), nil for any other id. Cost: O(1). Deterministic.
    static func ring(ofID id: Int) -> Int? {
        (ringIDBase..<ringIDEnd).contains(id) ? id - ringIDBase : nil
    }

    /// True when control `id` is an adjustable prism of the last model (kind `.adjustable`, id below the rings).
    private func isAdjustablePrism(_ id: Int) -> Bool {
        guard id >= 0, id < Self.ringIDBase else { return false }
        return accessibilityModel.contains { $0.id == id && $0.kind == .adjustable }
    }

    // MARK: Keys

    /// The discoverability title of `command` (shown in the hardware-keyboard overlay); the five history commands use
    /// the shared `SceneHistoryCommand` titles "Undo", "Redo", "Restart level", "Check", "Reset view" (R03-G08-06
    /// lift M4). Cost: O(1). Deterministic.
    nonisolated static func title(_ command: PrismKeyCommand) -> String {
        switch command {
        case .nextPrism: return "Next prism"
        case .previousPrism: return "Previous prism"
        case .nextRing: return "Next ring"
        case .previousRing: return "Previous ring"
        case .pendingUp: return "Turn forward"
        case .pendingDown: return "Turn back"
        case .place(let d): return "Place \(d)"
        case .apply: return "Apply turn"
        case .clearPending: return "Cancel turn"
        case .undo: return SceneHistoryCommand.undo.title
        case .redo: return SceneHistoryCommand.redo.title
        case .restart: return SceneHistoryCommand.restart.title
        case .check: return SceneHistoryCommand.check.title
        case .resetView: return SceneHistoryCommand.resetViewTitle
        }
    }
}

/// `PrismSymphonyInteraction` as the driver of `SceneInteractionView` (R03-G06-06 lift L9): `orbit`, `camera`,
/// `handle`, `command`, `accessibility`, `time` and `cancel` are the interaction's own; `reframe(viewport:)` is the
/// protocol's no-op default (the first view does not depend on the aspect).
extension PrismSymphonyInteraction: SceneInteractionDriving {
    /// The command "Reset view" on the container sends: `.resetView`.
    ///
    /// Range: `.resetView`. Cost: O(1). Deterministic.
    public static var resetViewCommand: PrismKeyCommand { .resetView }

    /// The hardware-key table: `PrismSymphonyInputMap.bindings` (22 rows).
    ///
    /// Range: the input map's rows. Cost: O(1). Deterministic.
    public static var keyBindings: [SceneKeyBinding<PrismKeyCommand>] { PrismSymphonyInputMap.bindings }

    /// The discoverability title of `command`: `PrismSymphonyInputView.title(_:)`.
    ///
    /// Range: any command. Cost: O(1). Deterministic.
    public static func keyTitle(_ command: PrismKeyCommand) -> String { PrismSymphonyInputView.title(command) }
}

/// `PrismInteractionOutput` under the shared quiet rule (R03-G07-06 T-R03G0706-009, lift L5): its stored `actions`,
/// `cameraChanged`, `feedback`, `selection` and `pending` are the witnesses.
extension PrismInteractionOutput: TwistSelectionOutput {}

/// `PrismSymphonyInteraction`'s `selection` and `pending` for the shared quiet rule (R03-G07-06 lift L5), so
/// `isQuiet(_:before:)` is `SceneInteractionDriving`'s default.
extension PrismSymphonyInteraction: TwistSelectionState {}
#endif
