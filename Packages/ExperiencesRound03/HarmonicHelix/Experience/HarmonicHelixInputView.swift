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
// The internal entry points `send(_:)`, `perform(_:)`, `performAccessibility(id:action:)`,
// `accessibilityFocus(dial:)` and `time(now:)` let simulator tests drive the view without real `UITouch` objects.
//
// Shared kit (R03-G02-06 T-R03G0206-024, research D1): the key commands come from `SceneKeyCommands.make` over
// `HelixKeyBinding.sceneTable` (each command's property list is its table row), the touch target from
// `SceneTextSize.minimumTarget(for:)` and the grown frames from `SceneElement.grown(minimum:viewport:)`; nothing here
// is copied into another game. R03-G05-06 T-R03G0506-010 (research D9): the touch forwarding (pointer ids), the focus
// and resign-active observers and the accessibility refresh, ring elements included, are `SceneInputHost`'s;
// dispatch, key titles and the element models stay here.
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
/// pure interaction's outputs out (see the file header).
///
/// Cost: O(1) per touch or key plus the interaction's own cost; an accessibility refresh is O(pickables + dials).
/// Deterministic: the same events, commands and updates give the same outputs, in the same order.
@MainActor
public final class HarmonicHelixInputView: UIView {
    /// The pure interaction (selection, pending turn, camera orbit) after the last event.
    public private(set) var interaction: HarmonicHelixInteraction

    /// Receives every output of the interaction, in order.
    private let handler: @MainActor (HelixInteractionOutput) -> Void

    /// The snapshot of the last `update`, nil before the first.
    private var snapshot: HelixSceneSnapshot?
    /// The play state of the last `update`, nil before the first.
    private var state: HarmonicHelixState?
    /// The tick of the last `update`.
    private var tick: Int = 0
    /// The pickables of `snapshot` (recomputed only when the snapshot changes).
    private var pickables: [Pickable] = []

    /// The shared touch, observer and accessibility plumbing: live touches and their pointer ids (smallest free
    /// id ≥ 1), the focus and resign-active observers, the UIKit elements and the "Reset view" action.
    // R03-G05-06 T-010: plumbing in SceneInputHost
    private let host: SceneInputHost = SceneInputHost()

    /// The element model of the last accessibility refresh (internal; tests): one entry per dial control, hidden
    /// entries included, frames already grown to the minimum touch target.
    var accessibilityModel: [SceneElement] { host.elementModel }
    /// The UIKit elements of the visible entries of `accessibilityModel`, in model order (internal; tests).
    var objectElements: [UIAccessibilityElement] { host.objectElements }
    /// One read-only element per visible ring, after the dial elements (internal; tests): label "ring k of spiral n,
    /// shape", trait `.staticText`, framed at the ring's projected bounds grown to the minimum touch target like the
    /// dials (R03-G01-07 FR-009). A ring wholly outside the view has no element, as a hidden dial has none.
    private(set) var ringElements: [UIAccessibilityElement] = []
    /// The ring entries behind `ringElements` (visible only), so an unchanged ring layout keeps its elements.
    private var ringModel: [SceneElement] = []
    /// Whether the container offers "Reset view" now (internal; tests).
    var showsResetView: Bool { host.showsResetView }
    /// True while the selection was made by moving accessibility focus onto a dial.
    private var selectedByFocus: Bool = false

    /// An input view driving `interaction`; `handler` receives every output. Nothing is delivered before the first
    /// `update(snapshot:state:tick:)`. Cost: O(1).
    public init(interaction: HarmonicHelixInteraction,
                handler: @escaping @MainActor (HelixInteractionOutput) -> Void) {
        self.interaction = interaction
        self.handler = handler
        super.init(frame: .zero)
        isMultipleTouchEnabled = true
        isOpaque = false
        backgroundColor = .clear
        isAccessibilityElement = false
        accessibilityIdentifier = "harmonic-helix-input"
        let traits: [UITrait] = [UITraitPreferredContentSizeCategory.self]
        registerForTraitChanges(traits) { (view: HarmonicHelixInputView, _: UITraitCollection) in
            view.refreshAccessibility()
        }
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
            self.snapshot = snapshot
        }
        self.state = state
        self.tick = tick
        refreshAccessibility()
    }

    // MARK: Test and presenter entry points (internal)

    /// Sends one pointer event (view points, event timestamp) to the interaction and delivers its output; ignored
    /// before the first update. The touch handlers call this; tests call it with synthetic events.
    func send(_ event: PointerEvent) {
        guard let snapshot, let state else { return }
        let viewport: Vec2 = Vec2(Double(bounds.width), Double(bounds.height))
        deliver(interaction.handle(event, viewport: viewport, snapshot: snapshot, state: state, tick: tick))
    }

    /// Sends one key command to the interaction and delivers its output; ignored before the first update. The key
    /// command action calls this; tests call it directly.
    func perform(_ command: HelixKeyCommand) {
        guard let state else { return }
        deliver(interaction.handle(command, state: state, tick: tick))
    }

    /// Routes one accessibility action of dial `id` (or "Reset view", id −1) exactly as VoiceOver and Switch Control
    /// do: increment, decrement and activate select the dial first when it is not selected, then send pending up,
    /// pending down or apply; Undo, Redo, Restart and Check send their commands; reset view sends `resetView`.
    func performAccessibility(id: Int, action: ControlAction) {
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
    /// nil clears the selection only when focus made it. The focus notification calls this; tests call it directly.
    func accessibilityFocus(dial: Int?) {
        guard let state else { return }
        if let dial {
            guard interaction.selection != dial else { return }
            deliver(interaction.select(dial: dial, state: state))
            selectedByFocus = true
        } else if selectedByFocus {
            selectedByFocus = false
            guard interaction.selection != nil else { return }
            deliver(interaction.select(dial: nil, state: state))
        }
    }

    /// Advances the interaction's gesture timeouts (double tap) to `now`, the event-clock time in seconds the
    /// presenter's frame passes in; delivers the output when anything happened. The presenter calls it once per
    /// frame so the arbiter's double-tap window (0.3 s) expires on time; a tap itself resolves at release
    /// (T-R03G0106-027).
    ///
    /// Range: any time on the `UITouch.timestamp` clock; a non-finite time changes nothing. Cost: O(1) plus the
    /// arbiter. Deterministic for the same events and times.
    public func time(now: Double) {
        let selection: Int? = interaction.selection, pending: HelixPendingTurn? = interaction.pending
        let output: HelixInteractionOutput = interaction.time(now: now)
        if Self.isQuiet(output), output.selection == selection, output.pending == pending { return }
        deliver(output)
    }

    /// Cancels the gesture in progress (system cancel, teardown) and forgets every live touch: a dial drag ends with
    /// no action and no pending turn.
    ///
    /// Range: any time. Cost: O(1). Deterministic.
    public func cancelGesture() {
        host.removeAllTouches()
        deliver(interaction.cancel())
    }

    // MARK: Output

    /// Refreshes the accessibility elements and hands `output` to the handler.
    private func deliver(_ output: HelixInteractionOutput) {
        if output.selection == nil { selectedByFocus = false }
        refreshAccessibility()
        handler(output)
    }

    /// True when `output` carries no action, no camera change and no feedback (the caller compares the selection
    /// and the pending turn).
    private static func isQuiet(_ output: HelixInteractionOutput) -> Bool {
        output.actions.isEmpty && !output.cameraChanged && output.feedback.isEmpty
    }

    /// Selects dial `id` through `select(dial:)` when it is not the selected dial.
    private func focusDial(_ id: Int) {
        guard let state, interaction.selection != id else { return }
        deliver(interaction.select(dial: id, state: state))
    }

    /// The command of a named accessibility action of a dial: Undo, Redo, Restart, Check (research D8).
    static func namedCommand(_ name: String) -> HelixKeyCommand? {
        switch name {
        case "Undo": return .undo
        case "Redo": return .redo
        case "Restart": return .restart
        case "Check": return .check
        default: return nil
        }
    }

    // MARK: Touches

    /// Turns UIKit touches into pointer events through the host (oldest first, ties by pointer id, then position) and
    /// sends them in order.
    private func forward(_ phase: PointerPhase, _ touches: Set<UITouch>) {
        for event in host.events(for: touches, phase: phase, in: self) { send(event) }
    }

    /// Forwards new touches as `began`.
    public override func touchesBegan(_ touches: Set<UITouch>, with event: UIEvent?) { forward(.began, touches) }
    /// Forwards moved touches as `moved`.
    public override func touchesMoved(_ touches: Set<UITouch>, with event: UIEvent?) { forward(.moved, touches) }
    /// Forwards lifted touches as `ended`.
    public override func touchesEnded(_ touches: Set<UITouch>, with event: UIEvent?) { forward(.ended, touches) }
    /// Forwards cancelled touches as `cancelled`.
    public override func touchesCancelled(_ touches: Set<UITouch>, with event: UIEvent?) {
        forward(.cancelled, touches)
    }

    // MARK: Keys

    /// True: the view takes the hardware key commands.
    public override var canBecomeFirstResponder: Bool { true }

    /// The 11 key commands of the `HelixKeyCommand` table, in `HelixKeyCommand.allCases` order.
    public override var keyCommands: [UIKeyCommand]? { Self.keyCommandTable }

    /// The key commands, built once from the shared table (`SceneKeyCommands.make` over
    /// `HelixKeyBinding.sceneTable`, in `HelixKeyCommand.allCases` order).
    private static let keyCommandTable: [UIKeyCommand] = SceneKeyCommands.make(
        table: HelixKeyBinding.sceneTable, action: #selector(HarmonicHelixInputView.handleKeyCommand(_:)),
        title: HarmonicHelixInputView.title(_:))

    /// The discoverability title of `command` (shown in the hardware-keyboard overlay). Cost: O(1). Deterministic.
    nonisolated static func title(_ command: HelixKeyCommand) -> String {
        switch command {
        case .nextDial: return "Next spiral"
        case .previousDial: return "Previous spiral"
        case .pendingUp: return "Turn forward"
        case .pendingDown: return "Turn back"
        case .apply: return "Apply turn"
        case .clearPending: return "Cancel turn"
        case .undo: return "Undo"
        case .redo: return "Redo"
        case .restart: return "Restart level"
        case .check: return "Check"
        case .resetView: return "Reset view"
        }
    }

    /// The command of a UIKit key command made from `HelixKeyBinding.sceneTable` (its property list is the table
    /// row), nil for any other (internal; tests).
    static func command(of key: UIKeyCommand) -> HelixKeyCommand? {
        SceneKeyCommands.command(of: key, in: HelixKeyBinding.sceneTable)
    }

    /// The action of every key command: sends its `HelixKeyCommand`.
    @objc private func handleKeyCommand(_ sender: UIKeyCommand) {
        guard let command = Self.command(of: sender) else { return }
        perform(command)
    }

    // MARK: View lifecycle

    /// Entering a window observes accessibility focus and app deactivation and takes the keys; leaving it cancels
    /// the gesture in progress and stops observing.
    public override func didMoveToWindow() {
        super.didMoveToWindow()
        if window != nil {
            observe()
            becomeFirstResponder()
        } else {
            host.stop()
            if host.hasTouches { cancelGesture() }
        }
    }

    /// Refreshes the accessibility frames when the size changes.
    public override func layoutSubviews() {
        super.layoutSubviews()
        refreshAccessibility()
    }

    /// Starts the host's observers: accessibility focus moving onto one of our dial elements goes to
    /// `accessibilityFocus(dial:)` (nil for anything else); the app resigning active while a touch is down cancels
    /// the gesture.
    private func observe() {
        host.start(onFocus: { [weak self] (identity: ObjectIdentifier?) in
            guard let self else { return }
            self.accessibilityFocus(dial: self.host.elementID(for: identity))
        }, onResign: { [weak self] in
            self?.cancelGesture()
        })
    }

    // MARK: Accessibility

    /// The HUD touch target in points for `category` (`HUDScale.touchTarget`, 44 pt at the default text size):
    /// `SceneTextSize.minimumTarget(for:)` (internal; tests).
    static func minimumTarget(for category: UIContentSizeCategory) -> Double {
        SceneTextSize.minimumTarget(for: category)
    }

    /// Rebuilds the element model from the dial controls, the pickables, the interaction's camera and the view's
    /// size and applies it through the host (`SceneInputHost.refresh`, the ring elements trailing): the existing
    /// UIKit elements are updated in place when the visible dials, kinds and actions are unchanged (so VoiceOver
    /// keeps its focus), otherwise new ones are made and a layout change is posted; a changed ring layout alone
    /// republishes the elements. "Reset view" follows `orbit.isMoved`.
    func refreshAccessibility() {
        guard snapshot != nil, let state else { return }
        let viewport: Vec2 = Vec2(Double(bounds.width), Double(bounds.height))
        let aspect: Double = viewport.y > 0 ? viewport.x / viewport.y : 1
        let viewProjection: Mat4 = interaction.camera.viewProjection(aspect: aspect)
        let minimum: Double = SceneTextSize.minimumTarget(for: traitCollection.preferredContentSizeCategory)
        let model: [SceneElement] = interaction.controls(state: state)
            .elements(pickables: HarmonicHelixPicking.dialPickables(level: interaction.level, pickables: pickables),
                      viewProjection: viewProjection, viewport: viewport)
            .map { (element: SceneElement) -> SceneElement in element.grown(minimum: minimum, viewport: viewport) }
        let reset: Bool = interaction.orbit.isMoved
        let rings: [SceneElement] = HarmonicHelixInteraction.ringControls(level: interaction.level)
            .elements(pickables: pickables, viewProjection: viewProjection, viewport: viewport)
            .filter { !$0.isHidden }
            .map { (element: SceneElement) -> SceneElement in element.grown(minimum: minimum, viewport: viewport) }
        if rings != ringModel {
            // A new ring layout makes new elements; an unchanged one keeps the same objects (the host compares the
            // trailing elements by identity).
            ringModel = rings
            ringElements = SceneInputHost.staticTextElements(for: rings, in: self)
        }
        host.refresh(model: model, showsResetView: reset, in: self, trailing: ringElements) {
            [weak self] (id: Int, action: ControlAction) in
            self?.performAccessibility(id: id, action: action)
        }
    }
}
#endif
