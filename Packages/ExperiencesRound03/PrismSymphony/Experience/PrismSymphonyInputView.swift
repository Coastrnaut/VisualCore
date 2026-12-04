// PrismSymphonyInputView — feature R03-G03-06 T-R03G0306-020 (agent E) (FR-R03G0306-006, 007, 008; spec
// clarifications 3 and 5; research D6; data-model.md §PrismKeyCommand, §Accessibility elements; contracts/
// interaction.md, section "PrismSymphonyExperience (iOS)"). The UIKit bridge of the pure `PrismSymphonyInteraction`:
// it holds no rules and draws nothing. Every helper a second game would copy comes from the shared bridge in
// `VisualCoreUI` (`ScenePointerIDs`, `SceneKeyCommands`, `SceneAccessibility`, `SceneTextSize`), as Ripple
// Clockwork's input view of R03-G02-06, so nothing here is copied from another game.
//
// - Touches become `PointerEvent`s in view points with `UITouch.timestamp` (never a clock read). Each touch gets the
//   smallest id ≥ 1 not held by another live touch (`ScenePointerIDs`), stable for the touch's life; a cancelled
//   touch is sent as `cancelled`. Leaving the window or the app resigning active cancels the whole gesture.
// - `keyCommands` are the 16 kinds of `PrismSymphonyInputMap.bindings` (data-model.md §PrismKeyCommand): Tab / ⇧Tab,
//   R / ⇧R, → / ←, 1 … 9, Return, Escape, ⌘Z / ⇧⌘Z, ⌘R, Space and 0, built by `SceneKeyCommands.make`. Arrows are
//   never mirrored for right-to-left layouts.
// - Accessibility: one element per entry of `PrismSymphonyInputMap.controls(level:state:pending:)` (adjustable
//   prisms, fixed prisms, chord rings; control id = pickable id: prism p is p, ring j is 100 + j), framed by the
//   shared projection (`SceneControls.elements`) of the snapshot's pickables (`PrismSymphonyPicking.pickables`)
//   through the interaction's camera at the view's size; a frame smaller than the HUD touch target (44 pt × the text
//   size factor) is grown about its centre (`SceneElement.grown(minimum:viewport:)`). "Reset view" is a container
//   action while `orbit.isMoved`. On an adjustable prism, increment and decrement select the prism first when needed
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
// The internal entry points `send(_:)`, `perform(_:)`, `performAccessibility(id:action:)`,
// `accessibilityFocus(id:)` and `time(now:)` let simulator tests drive the view without real `UITouch` objects.
#if os(iOS)
import Foundation
import PrismSymphonyCore
import PrismSymphonyScene
import UIKit
import VisualCoreMath
import VisualCoreScenes
import VisualCoreUI

/// The UIKit input bridge of Prism Symphony: touches, hardware keys and VoiceOver or Switch Control actions in, the
/// pure interaction's outputs out (see the file header).
///
/// Cost: O(1) per touch or key plus the interaction's own cost; an accessibility refresh is O(pickables + controls).
/// Deterministic: the same updates, events and commands give the same outputs, in the same order.
@MainActor
public final class PrismSymphonyInputView: UIView {
    /// Receives every output of the interaction, in order; nil drops them (the interaction still advances).
    public var onOutput: ((PrismInteractionOutput) -> Void)?

    /// The input settings every interaction of this view is made with (step travel, touch radius, highlight gain).
    public let settings: PrismSymphonyInputSettings

    /// The pure interaction (selection, pending step, camera orbit) after the last event; nil before the first
    /// `update`. A different level makes a new one (nothing selected, the authored view).
    public private(set) var interaction: PrismSymphonyInteraction?

    /// The level of the last `update`, nil before the first.
    private var level: PrismSymphonyLevel?
    /// The snapshot of the last `update`, nil before the first.
    private var snapshot: PrismSceneSnapshot?
    /// The play state of the last `update`, nil before the first.
    private var state: PrismSymphonyState?
    /// The tick of the last `update` (its `tick`, or the state's `lastTick`).
    private(set) var tick: Int = 0
    /// The pickables of `snapshot` (recomputed only when the snapshot changes; internal, tests).
    private(set) var pickables: [Pickable] = []

    /// Live touches and their pointer ids.
    private var touchIDs: ScenePointerIDs = ScenePointerIDs()

    /// The element model of the last accessibility refresh (internal; tests): one entry per control, hidden entries
    /// included, frames already grown to the minimum touch target.
    private(set) var accessibilityModel: [SceneElement] = []
    /// The UIKit elements of the visible entries of `accessibilityModel`, in model order (internal; tests).
    private(set) var objectElements: [UIAccessibilityElement] = []
    /// The control id of each element of `objectElements`.
    private var elementIDs: [Int] = []
    /// Whether the container offers "Reset view" now (internal; tests).
    private(set) var showsResetView: Bool = false

    private var focusToken: (any NSObjectProtocol)?
    private var resignToken: (any NSObjectProtocol)?

    /// The control id of ring j is `ringIDBase` + j, as `PrismSymphonyPicking` numbers the ring pickables.
    static let ringIDBase: Int = 100
    /// The first id past the rings (voices start at 200).
    static let ringIDEnd: Int = 200

    /// An input view whose interactions use `settings`. Nothing is delivered before the first
    /// `update(level:snapshot:state:tick:)`. Cost: O(1).
    public init(settings: PrismSymphonyInputSettings = .standard) {
        self.settings = settings
        super.init(frame: .zero)
        isMultipleTouchEnabled = true
        isOpaque = false
        backgroundColor = .clear
        isAccessibilityElement = false
        accessibilityIdentifier = "prism-symphony-input"
        let traits: [UITrait] = [UITraitPreferredContentSizeCategory.self]
        registerForTraitChanges(traits) { (view: PrismSymphonyInputView, _: UITraitCollection) in
            view.refreshAccessibility()
        }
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
        if self.level != level || interaction == nil {
            if !touchIDs.isEmpty { touchIDs.removeAll() }
            interaction = PrismSymphonyInteraction(level: level, snapshot: snapshot, settings: settings)
            self.level = level
        }
        if self.snapshot != snapshot {
            pickables = PrismSymphonyPicking.pickables(snapshot)
            self.snapshot = snapshot
        }
        self.state = state
        self.tick = tick ?? state.lastTick
        refreshAccessibility()
    }

    // MARK: Test and presenter entry points (internal)

    /// Sends one pointer event (view points, event timestamp) to the interaction and delivers its output; ignored
    /// before the first update. The touch handlers call this; tests call it with synthetic events.
    func send(_ event: PointerEvent) {
        guard var current = interaction, let snapshot, let state else { return }
        let viewport: Vec2 = Vec2(Double(bounds.width), Double(bounds.height))
        let output: PrismInteractionOutput = current.handle(event, viewport: viewport, snapshot: snapshot,
                                                            state: state, tick: tick)
        interaction = current
        deliver(output)
    }

    /// Sends one key command to the interaction and delivers its output; ignored before the first update. The key
    /// command action calls this; tests call it directly.
    func perform(_ command: PrismKeyCommand) {
        guard var current = interaction, let state else { return }
        let output: PrismInteractionOutput = current.command(command, state: state, tick: tick)
        interaction = current
        deliver(output)
    }

    /// Routes one accessibility action of control `id` (or "Reset view", id −1) exactly as VoiceOver and Switch
    /// Control do (research D6): on an adjustable prism, increment and decrement select it first when it is not
    /// selected, then send pending up or pending down, and activate selects it and sends apply; activating a ring
    /// selects it; Undo, Redo, Restart and Check send their commands; reset view sends `resetView`. A fixed prism
    /// and an unknown id send nothing but the named actions.
    func performAccessibility(id: Int, action: ControlAction) {
        guard interaction != nil, state != nil else { return }
        if id == SceneAccessibility.resetViewID {
            if action == .resetView || action == .activate { perform(.resetView) }
            return
        }
        switch action {
        case .resetView:
            perform(.resetView)
        case .named(let name):
            guard let command = Self.namedCommand(name) else { return }
            perform(command)
        case .increment, .decrement, .activate:
            if let ring = Self.ring(ofID: id) {
                if action == .activate { selectRing(ring) }
                return
            }
            guard isAdjustablePrism(id) else { return }
            selectPrism(id)
            switch action {
            case .increment: perform(.pendingUp)
            case .decrement: perform(.pendingDown)
            default: perform(.apply)
            }
        }
    }

    /// Accessibility focus moved onto control `id` (nil: off the controls): an adjustable prism or a ring that is not
    /// selected becomes selected; a fixed prism, nil or an unknown id changes nothing. The focus notification calls
    /// this; tests call it directly.
    func accessibilityFocus(id: Int?) {
        guard let id else { return }
        if let ring = Self.ring(ofID: id) {
            selectRing(ring)
        } else if isAdjustablePrism(id) {
            selectPrism(id)
        }
    }

    /// Advances the interaction's gesture timeouts (double tap) to `now`, the event-clock time in seconds the
    /// presenter's frame passes in; delivers the output when anything happened. The presenter calls it once per
    /// frame so the arbiter's double-tap window expires on time.
    ///
    /// Range: any time on the `UITouch.timestamp` clock; a non-finite time changes nothing. Cost: O(1) plus the
    /// arbiter. Deterministic for the same events and times.
    public func time(now: Double) {
        guard var current = interaction else { return }
        let selection: PrismSelection? = current.selection, pending: PrismPendingStep? = current.pending
        let output: PrismInteractionOutput = current.time(now: now)
        interaction = current
        if Self.isQuiet(output), output.selection == selection, output.pending == pending { return }
        deliver(output)
    }

    /// Cancels the gesture in progress (system cancel, teardown) and forgets every live touch: a twist ends with no
    /// action and no pending step from the drag.
    ///
    /// Range: any time. Cost: O(1). Deterministic.
    public func cancelGesture() {
        touchIDs.removeAll()
        guard var current = interaction else { return }
        let output: PrismInteractionOutput = current.cancel()
        interaction = current
        deliver(output)
    }

    // MARK: Output

    /// Refreshes the accessibility elements and hands `output` to `onOutput`.
    private func deliver(_ output: PrismInteractionOutput) {
        refreshAccessibility()
        onOutput?(output)
    }

    /// True when `output` carries no action, no camera change and no feedback (the caller compares the selection
    /// and the pending step).
    private static func isQuiet(_ output: PrismInteractionOutput) -> Bool {
        output.actions.isEmpty && !output.cameraChanged && output.feedback.isEmpty
    }

    /// Selects adjustable prism `prism` through `select(prism:state:)` when it is not the selection.
    private func selectPrism(_ prism: Int) {
        guard var current = interaction, let state, current.selection != .prism(prism) else { return }
        let output: PrismInteractionOutput = current.select(prism: prism, state: state)
        interaction = current
        deliver(output)
    }

    /// Selects ring `ring` through `select(ring:state:)` when it is not the selection.
    private func selectRing(_ ring: Int) {
        guard var current = interaction, let state, current.selection != .ring(ring) else { return }
        let output: PrismInteractionOutput = current.select(ring: ring, state: state)
        interaction = current
        deliver(output)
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

    /// The command of a named custom action ("Undo", "Redo", "Restart", "Check"), nil for any other name.
    /// Cost: O(1). Deterministic.
    nonisolated static func namedCommand(_ name: String) -> PrismKeyCommand? {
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

    /// One key command per row of `PrismSymphonyInputMap.bindings`, in table order.
    public override var keyCommands: [UIKeyCommand]? { Self.keyCommandTable }

    /// The key commands, built once from the shared table (`SceneKeyCommands.make`).
    private static let keyCommandTable: [UIKeyCommand] = SceneKeyCommands.make(
        table: PrismSymphonyInputMap.bindings, action: #selector(PrismSymphonyInputView.handleKeyCommand(_:)),
        title: PrismSymphonyInputView.title(_:))

    /// The discoverability title of `command` (shown in the hardware-keyboard overlay). Cost: O(1). Deterministic.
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
        case .undo: return "Undo"
        case .redo: return "Redo"
        case .restart: return "Restart level"
        case .check: return "Check"
        case .resetView: return "Reset view"
        }
    }

    /// The command of a UIKit key command made from `PrismSymphonyInputMap.bindings`, nil for any other (internal;
    /// tests).
    static func command(of key: UIKeyCommand) -> PrismKeyCommand? {
        SceneKeyCommands.command(of: key, in: PrismSymphonyInputMap.bindings)
    }

    /// The action of every key command: sends its `PrismKeyCommand`.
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

    /// Maps a focused accessibility element to a control id (one of ours) or nil (anything else).
    private func focusMoved(to identity: ObjectIdentifier?) {
        guard let identity,
              let index = objectElements.firstIndex(where: { ObjectIdentifier($0) == identity }) else {
            accessibilityFocus(id: nil)
            return
        }
        accessibilityFocus(id: elementIDs[index])
    }

    // MARK: Accessibility

    /// An empty control set; the force-try cannot trap (no control, no duplicate).
    static let noControls: SceneControls = try! SceneControls([])

    /// Rebuilds the element model from the input map's controls, the pickables, the interaction's camera and the
    /// view's size; updates the existing UIKit elements in place when the visible ids, kinds and actions are
    /// unchanged (so VoiceOver keeps its focus), otherwise makes new ones and posts a layout change. "Reset view"
    /// follows `orbit.isMoved`.
    func refreshAccessibility() {
        guard let interaction, let level, snapshot != nil, let state else { return }
        let viewport: Vec2 = Vec2(Double(bounds.width), Double(bounds.height))
        let aspect: Double = viewport.y > 0 ? viewport.x / viewport.y : 1
        let viewProjection: Mat4 = interaction.camera.viewProjection(aspect: aspect)
        let minimum: Double = SceneTextSize.minimumTarget(for: traitCollection.preferredContentSizeCategory)
        let list: [ObjectControl] = PrismSymphonyInputMap.controls(level: level, state: state,
                                                                   pending: interaction.pending)
        let controls: SceneControls = (try? SceneControls(list)) ?? Self.noControls
        let model: [SceneElement] = controls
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
        guard model != accessibilityModel else { return }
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
            return
        }
        objectElements = SceneAccessibility.elements(for: model, in: self, showsResetView: reset) {
            [weak self] (id: Int, action: ControlAction) in
            self?.performAccessibility(id: id, action: action)
        }
        elementIDs = visible.map(\.id)
        accessibilityElements = objectElements
        UIAccessibility.post(notification: .layoutChanged, argument: nil)
    }

    /// True when both lists hold the same ids, kinds and named actions in the same order.
    private static func sameShape(_ a: [SceneElement], _ b: [SceneElement]) -> Bool {
        guard a.count == b.count else { return false }
        for (x, y) in zip(a, b) where x.id != y.id || x.kind != y.kind || x.actions != y.actions { return false }
        return true
    }
}
#endif
