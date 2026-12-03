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
// Shared kit (R03-G02-06 T-R03G0206-024, research D1): pointer ids come from `ScenePointerIDs`, the key commands from
// `SceneKeyCommands.make` over `HelixKeyBinding.sceneTable` (each command's property list is its table row), the
// touch target from `SceneTextSize.minimumTarget(for:)` and the grown frames from `SceneElement.grown(minimum:
// viewport:)`; nothing here is copied into another game.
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

    /// Live touches and their pointer ids (the shared allocation: smallest free id ≥ 1).
    private var touchIDs: ScenePointerIDs = ScenePointerIDs()

    /// The element model of the last accessibility refresh (internal; tests): one entry per dial control, hidden
    /// entries included, frames already grown to the minimum touch target.
    private(set) var accessibilityModel: [SceneElement] = []
    /// The UIKit elements of the visible entries of `accessibilityModel`, in model order (internal; tests).
    private(set) var objectElements: [UIAccessibilityElement] = []
    /// One read-only element per visible ring, after the dial elements (internal; tests): label "ring k of spiral n,
    /// shape", trait `.staticText`, framed at the ring's projected bounds grown to the minimum touch target like the
    /// dials (R03-G01-07 FR-009). A ring wholly outside the view has no element, as a hidden dial has none.
    private(set) var ringElements: [UIAccessibilityElement] = []
    /// The ring entries behind `ringElements` (visible only), so an unchanged ring layout keeps its elements.
    private var ringModel: [SceneElement] = []
    /// The dial id of each element of `objectElements`.
    private var elementIDs: [Int] = []
    /// Whether the container offers "Reset view" now.
    private(set) var showsResetView: Bool = false
    /// True while the selection was made by moving accessibility focus onto a dial.
    private var selectedByFocus: Bool = false

    private var focusToken: (any NSObjectProtocol)?
    private var resignToken: (any NSObjectProtocol)?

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
        touchIDs.removeAll()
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

    /// Turns UIKit touches into pointer events, oldest first (ties by pointer id, then position).
    private func forward(_ phase: PointerPhase, _ touches: Set<UITouch>) {
        let ordered: [UITouch] = touches.sorted { (a: UITouch, b: UITouch) -> Bool in
            if a.timestamp != b.timestamp { return a.timestamp < b.timestamp }
            let ia: Int = touchIDs.existingID(for: ObjectIdentifier(a)) ?? Int.max
            let ib: Int = touchIDs.existingID(for: ObjectIdentifier(b)) ?? Int.max
            if ia != ib { return ia < ib }
            let pa: CGPoint = a.location(in: self), pb: CGPoint = b.location(in: self)
            return pa.x != pb.x ? pa.x < pb.x : pa.y < pb.y
        }
        for touch in ordered {
            let key: ObjectIdentifier = ObjectIdentifier(touch)
            let id: Int
            if let known = touchIDs.existingID(for: key) {
                id = known
            } else {
                guard phase == .began else { continue }   // a move or end of a touch never seen began
                id = touchIDs.id(for: key)
            }
            if phase == .ended || phase == .cancelled { touchIDs.release(key) }
            let point: CGPoint = touch.location(in: self)
            send(PointerEvent(id: id, phase: phase, location: Vec2(Double(point.x), Double(point.y)),
                              timestamp: touch.timestamp))
        }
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
            stopObserving()
            if !touchIDs.isEmpty { cancelGesture() }
        }
    }

    /// Refreshes the accessibility frames when the size changes.
    public override func layoutSubviews() {
        super.layoutSubviews()
        refreshAccessibility()
    }

    private func observe() {
        let center: NotificationCenter = NotificationCenter.default
        if focusToken == nil {
            focusToken = center.addObserver(forName: UIAccessibility.elementFocusedNotification, object: nil,
                                            queue: .main) { [weak self] (note: Notification) in
                // Only the element's identity crosses into the main-actor block (Sendable).
                let focused: AnyObject? = note.userInfo?[UIAccessibility.focusedElementUserInfoKey] as AnyObject?
                let identity: ObjectIdentifier? = focused.map { ObjectIdentifier($0) }
                MainActor.assumeIsolated {
                    self?.focusMoved(to: identity)
                }
            }
        }
        if resignToken == nil {
            resignToken = center.addObserver(forName: UIApplication.willResignActiveNotification, object: nil,
                                             queue: .main) { [weak self] _ in
                MainActor.assumeIsolated {
                    guard let self, !self.touchIDs.isEmpty else { return }
                    self.cancelGesture()
                }
            }
        }
    }

    private func stopObserving() {
        if let focusToken { NotificationCenter.default.removeObserver(focusToken) }
        if let resignToken { NotificationCenter.default.removeObserver(resignToken) }
        focusToken = nil
        resignToken = nil
    }

    /// Maps a focused accessibility element to a dial id (one of ours) or nil (anything else).
    private func focusMoved(to identity: ObjectIdentifier?) {
        guard let identity,
              let index = objectElements.firstIndex(where: { ObjectIdentifier($0) == identity }) else {
            accessibilityFocus(dial: nil)
            return
        }
        accessibilityFocus(dial: elementIDs[index])
    }

    // MARK: Accessibility

    /// The HUD touch target in points for `category` (`HUDScale.touchTarget`, 44 pt at the default text size):
    /// `SceneTextSize.minimumTarget(for:)` (internal; tests).
    static func minimumTarget(for category: UIContentSizeCategory) -> Double {
        SceneTextSize.minimumTarget(for: category)
    }

    /// Rebuilds the element model from the dial controls, the pickables, the interaction's camera and the view's
    /// size; updates the existing UIKit elements in place when the visible dials, kinds and actions are unchanged
    /// (so VoiceOver keeps its focus), otherwise makes new ones and posts a layout change. "Reset view" follows
    /// `orbit.isMoved`.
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
        if reset != showsResetView || accessibilityCustomActions == nil {
            showsResetView = reset
            accessibilityCustomActions = SceneAccessibility.containerActions(showsResetView: reset) {
                [weak self] (id: Int, action: ControlAction) in
                self?.performAccessibility(id: id, action: action)
            }
        }
        let rings: [SceneElement] = HarmonicHelixInteraction.ringControls(level: interaction.level)
            .elements(pickables: pickables, viewProjection: viewProjection, viewport: viewport)
            .filter { !$0.isHidden }
            .map { (element: SceneElement) -> SceneElement in element.grown(minimum: minimum, viewport: viewport) }
        let ringsChanged: Bool = refreshRings(rings)
        guard model != accessibilityModel else {
            if ringsChanged {
                accessibilityElements = objectElements + ringElements
                UIAccessibility.post(notification: .layoutChanged, argument: nil)
            }
            return
        }
        let visible: [SceneElement] = model.filter { !$0.isHidden }
        let old: [SceneElement] = accessibilityModel.filter { !$0.isHidden }
        accessibilityModel = model
        if Self.sameShape(visible, old), objectElements.count == visible.count {
            for (element, entry) in zip(objectElements, visible) {
                element.accessibilityLabel = entry.label
                element.accessibilityValue = entry.value
                element.accessibilityHint = entry.hint
                element.accessibilityFrameInContainerSpace = CGRect(x: entry.frame.x, y: entry.frame.y,
                                                                    width: entry.frame.width,
                                                                    height: entry.frame.height)
            }
            if ringsChanged {
                accessibilityElements = objectElements + ringElements
                UIAccessibility.post(notification: .layoutChanged, argument: nil)
            }
            return
        }
        objectElements = SceneAccessibility.elements(for: model, in: self, showsResetView: reset) {
            [weak self] (id: Int, action: ControlAction) in
            self?.performAccessibility(id: id, action: action)
        }
        elementIDs = visible.map(\.id)
        accessibilityElements = objectElements + ringElements
        UIAccessibility.post(notification: .layoutChanged, argument: nil)
    }

    /// Makes one static-text element per entry of `rings` when the list changed; returns whether it did.
    /// Cost: O(rings). Deterministic.
    private func refreshRings(_ rings: [SceneElement]) -> Bool {
        guard rings != ringModel else { return false }
        ringModel = rings
        ringElements = rings.map { (entry: SceneElement) -> UIAccessibilityElement in
            let element: UIAccessibilityElement = UIAccessibilityElement(accessibilityContainer: self)
            element.accessibilityLabel = entry.label
            element.accessibilityTraits = .staticText
            element.accessibilityFrameInContainerSpace = CGRect(x: entry.frame.x, y: entry.frame.y,
                                                                width: entry.frame.width, height: entry.frame.height)
            return element
        }
        return true
    }

    /// True when both lists hold the same ids, kinds and named actions in the same order.
    private static func sameShape(_ a: [SceneElement], _ b: [SceneElement]) -> Bool {
        guard a.count == b.count else { return false }
        for (x, y) in zip(a, b) where x.id != y.id || x.kind != y.kind || x.actions != y.actions { return false }
        return true
    }
}
#endif
