// RippleClockworkInputView — feature R03-G02-06 T-R03G0206-021 (agent E) (FR-R03G0206; spec clarification 2;
// research D2, D5, D8; data-model.md §ClockKeyCommand, §Accessibility element of gear g; contracts/interaction.md,
// section "RippleClockworkExperience (iOS)"). The UIKit bridge of the pure `RippleClockworkInteraction`: it holds no
// rules and draws nothing. Every helper a second game would copy comes from the shared bridge in `VisualCoreUI`
// (`ScenePointerIDs`, `SceneKeyCommands`, `SceneAccessibility`), so nothing here is copied from Harmonic Helix.
//
// - Touches become `PointerEvent`s in view points with `UITouch.timestamp` (never a clock read). Each touch gets the
//   smallest id ≥ 1 not held by another live touch (`ScenePointerIDs`), stable for the touch's life; a cancelled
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
// The internal entry points `send(_:)`, `perform(_:)`, `performAccessibility(id:action:)`,
// `accessibilityFocus(gear:)` and `time(now:)` let simulator tests drive the view without real `UITouch` objects.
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
/// pure interaction's outputs out (see the file header).
///
/// Cost: O(1) per touch or key plus the interaction's own cost; an accessibility refresh is O(pickables + gears).
/// Deterministic: the same events, commands and updates give the same outputs, in the same order.
@MainActor
public final class RippleClockworkInputView: UIView {
    /// The pure interaction (selection, pending turn, camera orbit) after the last event.
    public private(set) var interaction: RippleClockworkInteraction

    /// Receives every output of the interaction, in order.
    private let handler: @MainActor (ClockInteractionOutput) -> Void

    /// The snapshot of the last `update`, nil before the first.
    private var snapshot: ClockSceneSnapshot?
    /// The play state of the last `update`, nil before the first.
    private var state: RippleClockworkState?
    /// The tick of the last `update`.
    private var tick: Int = 0
    /// The pickables of `snapshot` (recomputed only when the snapshot changes).
    private(set) var pickables: [Pickable] = []

    /// Live touches and their pointer ids.
    private var touchIDs: ScenePointerIDs = ScenePointerIDs()

    /// The element model of the last accessibility refresh (internal; tests): one entry per controllable gear, hidden
    /// entries included, frames already grown to the minimum touch target.
    private(set) var accessibilityModel: [SceneElement] = []
    /// The UIKit elements of the visible entries of `accessibilityModel`, in model order (internal; tests).
    private(set) var objectElements: [UIAccessibilityElement] = []
    /// One read-only element per visible node, then per visible capsule, after the gear elements (internal; tests;
    /// R03-G02-07): trait `.staticText`, framed at the part's projected bounds grown to the minimum touch target.
    private(set) var partElements: [UIAccessibilityElement] = []
    /// The part entries behind `partElements` (visible only), so an unchanged part layout keeps its elements.
    private var partModel: [SceneElement] = []
    /// The gear index of each element of `objectElements`.
    private var elementIDs: [Int] = []
    /// Whether the container offers "Reset view" now (internal; tests).
    private(set) var showsResetView: Bool = false
    /// True while the selection was made by moving accessibility focus onto a gear.
    private var selectedByFocus: Bool = false

    private var focusToken: (any NSObjectProtocol)?
    private var resignToken: (any NSObjectProtocol)?

    /// An input view driving `interaction`; `handler` receives every output. Nothing is delivered before the first
    /// `update(snapshot:state:tick:)`. Cost: O(1).
    public init(interaction: RippleClockworkInteraction,
                handler: @escaping @MainActor (ClockInteractionOutput) -> Void) {
        self.interaction = interaction
        self.handler = handler
        super.init(frame: .zero)
        isMultipleTouchEnabled = true
        isOpaque = false
        backgroundColor = .clear
        isAccessibilityElement = false
        accessibilityIdentifier = "ripple-clockwork-input"
        let traits: [UITrait] = [UITraitPreferredContentSizeCategory.self]
        registerForTraitChanges(traits) { (view: RippleClockworkInputView, _: UITraitCollection) in
            view.refreshAccessibility()
        }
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
    func perform(_ command: ClockKeyCommand) {
        guard let state else { return }
        deliver(interaction.handle(command, state: state, tick: tick))
    }

    /// Routes one accessibility action of gear `id` (or "Reset view", id −1) exactly as VoiceOver and Switch Control
    /// do (research D8): increment and decrement select the gear first when it is not selected, then send pending up
    /// or pending down on a gear with a phase dial, faster or slower on a selector-only gear; activate selects the
    /// gear and sends apply on a dial gear; Faster and Slower select the gear, then shift; Undo, Redo, Restart and
    /// Check send their commands; reset view sends `resetView`.
    func performAccessibility(id: Int, action: ControlAction) {
        guard state != nil else { return }
        if case .activate = action, id == SceneAccessibility.resetViewID {
            perform(.resetView)
            return
        }
        guard let command = interaction.accessibilityCommand(action, gear: id) else { return }
        switch command {
        case .pendingUp, .pendingDown, .apply, .faster, .slower: focusGear(id)
        default: break
        }
        perform(command)
    }

    /// Accessibility focus moved onto gear `gear` (nil: off the gears): selects that gear when it is not selected;
    /// nil clears the selection only when focus made it. The focus notification calls this; tests call it directly.
    func accessibilityFocus(gear: Int?) {
        guard let state else { return }
        if let gear {
            guard interaction.selection != gear else { return }
            deliver(interaction.select(gear: gear, state: state))
            selectedByFocus = true
        } else if selectedByFocus {
            selectedByFocus = false
            guard interaction.selection != nil else { return }
            deliver(interaction.select(gear: nil, state: state))
        }
    }

    /// Advances the interaction's gesture timeouts (double tap) to `now`, the event-clock time in seconds the
    /// presenter's frame passes in; delivers the output when anything happened. The presenter calls it once per
    /// frame so the arbiter's double-tap window (0.3 s) expires on time; a tap itself resolves at release.
    ///
    /// Range: any time on the `UITouch.timestamp` clock; a non-finite time changes nothing. Cost: O(1) plus the
    /// arbiter. Deterministic for the same events and times.
    public func time(now: Double) {
        let selection: Int? = interaction.selection, pending: ClockPendingTurn? = interaction.pending
        let output: ClockInteractionOutput = interaction.time(now: now)
        if Self.isQuiet(output), output.selection == selection, output.pending == pending { return }
        deliver(output)
    }

    /// Cancels the gesture in progress (system cancel, teardown) and forgets every live touch: a twist ends with no
    /// action and no pending turn from the drag.
    ///
    /// Range: any time. Cost: O(1). Deterministic.
    public func cancelGesture() {
        touchIDs.removeAll()
        deliver(interaction.cancel())
    }

    // MARK: Output

    /// Refreshes the accessibility elements and hands `output` to the handler.
    private func deliver(_ output: ClockInteractionOutput) {
        if output.selection == nil { selectedByFocus = false }
        refreshAccessibility()
        handler(output)
    }

    /// True when `output` carries no action, no camera change and no feedback (the caller compares the selection
    /// and the pending turn).
    private static func isQuiet(_ output: ClockInteractionOutput) -> Bool {
        output.actions.isEmpty && !output.cameraChanged && output.feedback.isEmpty
    }

    /// Selects gear `id` through `select(gear:state:)` when it is not the selected gear.
    private func focusGear(_ id: Int) {
        guard let state, interaction.selection != id else { return }
        deliver(interaction.select(gear: id, state: state))
    }

    // MARK: Touches

    /// Turns UIKit touches into pointer events, oldest first (ties by pointer id, then position).
    private func forward(_ phase: PointerPhase, _ touches: Set<UITouch>) {
        let ids: ScenePointerIDs = touchIDs
        let ordered: [UITouch] = touches.sorted { (a: UITouch, b: UITouch) -> Bool in
            if a.timestamp != b.timestamp { return a.timestamp < b.timestamp }
            let ia: Int = ids.existingID(for: ObjectIdentifier(a)) ?? Int.max
            let ib: Int = ids.existingID(for: ObjectIdentifier(b)) ?? Int.max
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

    /// The 13 key commands of the `ClockKeyCommand.table` key table, in table order.
    public override var keyCommands: [UIKeyCommand]? { Self.keyCommandTable }

    /// The key commands, built once from the shared table (`SceneKeyCommands.make`).
    private static let keyCommandTable: [UIKeyCommand] = SceneKeyCommands.make(
        table: ClockKeyCommand.table, action: #selector(RippleClockworkInputView.handleKeyCommand(_:)),
        title: RippleClockworkInputView.title(_:))

    /// The discoverability title of `command` (shown in the hardware-keyboard overlay). Cost: O(1). Deterministic.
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
        case .undo: return "Undo"
        case .redo: return "Redo"
        case .restart: return "Restart level"
        case .check: return "Check"
        case .resetView: return "Reset view"
        }
    }

    /// The command of a UIKit key command made from `ClockKeyCommand.table`, nil for any other (internal; tests).
    static func command(of key: UIKeyCommand) -> ClockKeyCommand? {
        guard let row = SceneKeyCommands.index(of: key), row < ClockKeyCommand.table.count else { return nil }
        return ClockKeyCommand.table[row].command
    }

    /// The action of every key command: sends its `ClockKeyCommand`.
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

    /// Maps a focused accessibility element to a gear index (one of ours) or nil (anything else).
    private func focusMoved(to identity: ObjectIdentifier?) {
        guard let identity,
              let index = objectElements.firstIndex(where: { ObjectIdentifier($0) == identity }) else {
            accessibilityFocus(gear: nil)
            return
        }
        accessibilityFocus(gear: elementIDs[index])
    }

    // MARK: Accessibility

    /// Rebuilds the element model from the gear controls, the pickables, the interaction's camera and the view's
    /// size; updates the existing UIKit elements in place when the visible gears, kinds and actions are unchanged (so
    /// VoiceOver keeps its focus), otherwise makes new ones and posts a layout change. "Reset view" follows
    /// `orbit.isMoved`. The node and capsule elements (R03-G02-07) follow the gear elements and are rebuilt only when
    /// their entries change.
    func refreshAccessibility() {
        guard snapshot != nil, let state else { return }
        let viewport: Vec2 = Vec2(Double(bounds.width), Double(bounds.height))
        let aspect: Double = viewport.y > 0 ? viewport.x / viewport.y : 1
        let viewProjection: Mat4 = interaction.camera.viewProjection(aspect: aspect)
        let minimum: Double = SceneTextSize.minimumTarget(for: traitCollection.preferredContentSizeCategory)
        let model: [SceneElement] = interaction.controls(state: state)
            .elements(pickables: pickables, viewProjection: viewProjection, viewport: viewport)
            .map { (element: SceneElement) -> SceneElement in element.grown(minimum: minimum, viewport: viewport) }
        let reset: Bool = interaction.orbit.isMoved
        if reset != showsResetView || accessibilityCustomActions == nil {
            showsResetView = reset
            accessibilityCustomActions = SceneAccessibility.containerActions(showsResetView: reset) {
                [weak self] (id: Int, action: ControlAction) in
                self?.performAccessibility(id: id, action: action)
            }
        }
        let parts: [SceneElement] = Self.partControls(level: interaction.level)
            .elements(pickables: pickables, viewProjection: viewProjection, viewport: viewport)
            .filter { !$0.isHidden }
            .map { (element: SceneElement) -> SceneElement in element.grown(minimum: minimum, viewport: viewport) }
        let partsChanged: Bool = refreshParts(parts)
        guard model != accessibilityModel else {
            if partsChanged { publishElements() }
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
            if partsChanged { publishElements() }
            return
        }
        objectElements = SceneAccessibility.elements(for: model, in: self, showsResetView: reset) {
            [weak self] (id: Int, action: ControlAction) in
            self?.performAccessibility(id: id, action: action)
        }
        elementIDs = visible.map(\.id)
        publishElements()
    }

    /// Sets the container's elements to the gear elements followed by the node and capsule elements and posts a
    /// layout change.
    private func publishElements() {
        accessibilityElements = objectElements + partElements
        UIAccessibility.post(notification: .layoutChanged, argument: nil)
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

    /// Makes one static-text element per entry of `parts` when the list changed; returns whether it did.
    /// Cost: O(parts). Deterministic.
    private func refreshParts(_ parts: [SceneElement]) -> Bool {
        guard parts != partModel else { return false }
        partModel = parts
        partElements = parts.map { (entry: SceneElement) -> UIAccessibilityElement in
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
