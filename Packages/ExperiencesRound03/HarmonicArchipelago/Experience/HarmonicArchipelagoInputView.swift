// HarmonicArchipelagoInputView — feature R03-G04-06 T-R03G0406-020 (agent E) (FR-R03G0406-005, 007, 008, 010; spec
// clarifications 2 and 4; research D6; data-model.md §ArchipelagoKeyCommand, §Accessibility elements; contracts/
// interaction.md, section "HarmonicArchipelagoExperience (iOS)"). The UIKit bridge of the pure
// `HarmonicArchipelagoInteraction`: it holds no rules and draws nothing. Every helper a second game would copy comes
// from the shared bridge in `VisualCoreUI` (`ScenePointerIDs`, `SceneKeyCommands`, `SceneAccessibility`,
// `SceneTextSize`), as Prism Symphony's input view of R03-G03-06, so nothing here is copied from another game.
//
// - Touches become `PointerEvent`s in view points with `UITouch.timestamp` (never a clock read). Each touch gets the
//   smallest id ≥ 1 not held by another live touch (`ScenePointerIDs`), stable for the touch's life; a cancelled
//   touch is sent as `cancelled`. Leaving the window or the app resigning active cancels the whole gesture.
// - `keyCommands` are the 23 rows (16 kinds) of `HarmonicArchipelagoInputMap.bindings` (data-model.md
//   §ArchipelagoKeyCommand): Tab / ⇧Tab, B / ⇧B, → / ←, ↑ / ↓, 1 … 8, Return, Escape, ⌘Z / ⇧⌘Z, ⌘R, Space and 0,
//   built by `SceneKeyCommands.make`. Arrows are never mirrored for right-to-left layouts.
// - Accessibility: one element per entry of `HarmonicArchipelagoInputMap.controls(level:state:pending:)` (per island
//   an adjustable mode and an adjustable phase element, or one static element when the island is fixed in both; one
//   static element per bridge), framed by the shared projection (`SceneControls.elements`) of the part bounds: each
//   control is framed by `HarmonicArchipelagoPicking.elementPickables` (an island's mode element by its island
//   pickable i, its phase element by the alias 400 + i of the same mesh, a bridge by its membrane), through the
//   interaction's camera at the view's size; a frame smaller than the HUD touch target (44 pt × the text size
//   factor) is grown about its centre (`SceneElement.grown(minimum:viewport:)`). "Reset view" is a container action
//   while `orbit.isMoved`. Increment, decrement, activate and the named actions Undo, Redo, Restart and Check go
//   through the pure controller's `accessibility(_:control:state:tick:)`, so the view and a host transcript give the
//   same output (FR-R03G0406-010). Moving VoiceOver focus onto an adjustable island control or a bridge selects it.
// - The tick of every event is the one handed to `update`, by default the state's `lastTick` (the play accepts a tick
//   ≥ `lastTick`, so no event is refused as stale).
// - Every output of the interaction goes to `onOutput`, in order. The caller applies the actions, reports refusals
//   with `HarmonicArchipelagoInteraction.rejected(_:action:state:)`, sets the drawing's selection
//   (`HarmonicArchipelagoLitDrawing.setSelection(_:gain:)` with `settings.highlightGain`) and preview
//   (`previewSettings`) and calls `update` again.
//
// The internal entry points `send(_:)`, `perform(_:)`, `performAccessibility(id:action:)`,
// `accessibilityFocus(id:)` and `time(now:)` let simulator tests drive the view without real `UITouch` objects.
#if os(iOS)
import Foundation
import HarmonicArchipelagoCore
import HarmonicArchipelagoScene
import UIKit
import VisualCoreMath
import VisualCoreScenes
import VisualCoreUI

/// The UIKit input bridge of Harmonic Archipelago: touches, hardware keys and VoiceOver or Switch Control actions in,
/// the pure interaction's outputs out (see the file header).
///
/// Cost: O(1) per touch or key plus the interaction's own cost; an accessibility refresh is O(pickables + controls).
/// Deterministic: the same updates, events and commands give the same outputs, in the same order.
@MainActor
public final class HarmonicArchipelagoInputView: UIView {
    /// Receives every output of the interaction, in order; nil drops them (the interaction still advances).
    public var onOutput: ((ArchipelagoInteractionOutput) -> Void)?

    /// The input settings every interaction of this view is made with (step travel, touch radius, highlight gain).
    public let settings: ArchipelagoInputSettings

    /// The pure interaction (selection, pending step, camera orbit) after the last event; nil before the first
    /// `update`. A different level makes a new one (nothing selected, the authored view).
    public private(set) var interaction: HarmonicArchipelagoInteraction?

    /// The level of the last `update`, nil before the first.
    private var level: HarmonicArchipelagoLevel?
    /// The snapshot of the last `update`, nil before the first.
    private var snapshot: ArchipelagoSceneSnapshot?
    /// The play state of the last `update`, nil before the first.
    private var state: HarmonicArchipelagoState?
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

    /// The pickable id of membrane b is `bridgeIDBase` + b (data-model.md §ArchipelagoPickTarget); the bridge
    /// control of b carries the same id.
    static let bridgeIDBase: Int = HarmonicArchipelagoPicking.bridgeBase
    /// The first id past the membranes (stone parts start at 200).
    static let bridgeIDEnd: Int = 200
    /// The control id of island i's phase element is `phaseIDBase` + i (its mode element, or its static element when
    /// fixed in both, carries the island's pickable id i). Proposal of this view; see `pickableID(ofControl:)`.
    static let phaseIDBase: Int = HarmonicArchipelagoPicking.phaseElementBase
    /// The first id past the phase controls.
    static let phaseIDEnd: Int = 500

    /// An input view whose interactions use `settings`. Nothing is delivered before the first
    /// `update(level:snapshot:state:tick:)`. Cost: O(1).
    public init(settings: ArchipelagoInputSettings = .standard) {
        self.settings = settings
        super.init(frame: .zero)
        isMultipleTouchEnabled = true
        isOpaque = false
        backgroundColor = .clear
        isAccessibilityElement = false
        accessibilityIdentifier = "harmonic-archipelago-input"
        let traits: [UITrait] = [UITraitPreferredContentSizeCategory.self]
        registerForTraitChanges(traits) { (view: HarmonicArchipelagoInputView, _: UITraitCollection) in
            view.refreshAccessibility()
        }
    }

    /// Not supported: the view is made in code only.
    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("HarmonicArchipelagoInputView is made in code only")
    }

    /// Hands the view the level, the snapshot being drawn (normally the preview snapshot at the pending setting) and
    /// the current play state, and refreshes the accessibility elements. A level other than the last one starts a new
    /// interaction (nothing selected, the authored view; clarification 4: nothing persisted). `tick` is the tick of
    /// the following events; nil uses `state.lastTick`. Events before the first update are ignored.
    ///
    /// Range: a snapshot compiled from `level`. Cost: O(parts) when the snapshot changed (new pickables, at most
    /// 8 islands + 2 · bridges + 1), then O(pickables + controls). Deterministic.
    public func update(level: HarmonicArchipelagoLevel, snapshot: ArchipelagoSceneSnapshot,
                       state: HarmonicArchipelagoState, tick: Int? = nil) {
        if self.level != level || interaction == nil {
            if !touchIDs.isEmpty { touchIDs.removeAll() }
            // R03-G04-07 (plan I7): the first view is framed for the view's own aspect before any touch.
            let aspect: Double = bounds.height > 0 && bounds.width > 0 ? Double(bounds.width / bounds.height) : 1
            interaction = HarmonicArchipelagoInteraction(level: level, snapshot: snapshot, settings: settings,
                                                         aspect: aspect)
            self.level = level
        }
        if self.snapshot != snapshot {
            pickables = HarmonicArchipelagoPicking.pickables(snapshot)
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
        let output: ArchipelagoInteractionOutput = current.handle(event, viewport: viewport, snapshot: snapshot,
                                                                  state: state, tick: tick)
        interaction = current
        deliver(output)
    }

    /// Sends one key command to the interaction and delivers its output; ignored before the first update. The key
    /// command action calls this; tests call it directly.
    func perform(_ command: ArchipelagoKeyCommand) {
        guard var current = interaction, let state else { return }
        let output: ArchipelagoInteractionOutput = current.command(command, state: state, tick: tick)
        interaction = current
        deliver(output)
    }

    /// Routes one accessibility action of control `id` (or "Reset view", id −1) exactly as VoiceOver and Switch
    /// Control do (research D6) through the pure controller's `accessibility(_:control:state:tick:)`, so the view
    /// and a host transcript give the same output; reset view on the container sends `resetView`.
    func performAccessibility(id: Int, action: ControlAction) {
        guard var current = interaction, let state else { return }
        if id == SceneAccessibility.resetViewID {
            if action == .resetView || action == .activate { perform(.resetView) }
            return
        }
        let output: ArchipelagoInteractionOutput = current.accessibility(action, control: id, state: state,
                                                                         tick: tick)
        interaction = current
        deliver(output)
    }

    /// Accessibility focus moved onto control `id` (nil: off the controls): an adjustable island control (mode or
    /// phase) or a bridge that is not selected becomes selected; a fixed island, nil or an unknown id changes nothing.
    /// The focus notification calls this; tests call it directly.
    func accessibilityFocus(id: Int?) {
        guard let id else { return }
        if let bridge = Self.bridge(ofID: id) {
            selectBridge(bridge)
        } else if isAdjustableControl(id) {
            selectIsland(Self.pickableID(ofControl: id))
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
        let selection: ArchipelagoSelection? = current.selection
        let pending: ArchipelagoPendingStep? = current.pending
        let output: ArchipelagoInteractionOutput = current.time(now: now)
        interaction = current
        if Self.isQuiet(output), output.selection == selection, output.pending == pending { return }
        deliver(output)
    }

    /// Cancels the gesture in progress (system cancel, teardown) and forgets every live touch: a twist or rock drag
    /// ends with no action and no pending step from the drag.
    ///
    /// Range: any time. Cost: O(1). Deterministic.
    public func cancelGesture() {
        touchIDs.removeAll()
        guard var current = interaction else { return }
        let output: ArchipelagoInteractionOutput = current.cancel()
        interaction = current
        deliver(output)
    }

    // MARK: Output

    /// Refreshes the accessibility elements and hands `output` to `onOutput`.
    private func deliver(_ output: ArchipelagoInteractionOutput) {
        refreshAccessibility()
        onOutput?(output)
    }

    /// True when `output` carries no action, no camera change and no feedback (the caller compares the selection
    /// and the pending step).
    private static func isQuiet(_ output: ArchipelagoInteractionOutput) -> Bool {
        output.actions.isEmpty && !output.cameraChanged && output.feedback.isEmpty
    }

    /// Selects island `island` through `select(island:state:)` when it is not the selection.
    private func selectIsland(_ island: Int) {
        guard var current = interaction, let state, current.selection != .island(island) else { return }
        let output: ArchipelagoInteractionOutput = current.select(island: island, state: state)
        interaction = current
        deliver(output)
    }

    /// Selects bridge `bridge` through `select(bridge:state:)` when it is not the selection.
    private func selectBridge(_ bridge: Int) {
        guard var current = interaction, let state, current.selection != .bridge(bridge) else { return }
        let output: ArchipelagoInteractionOutput = current.select(bridge: bridge, state: state)
        interaction = current
        deliver(output)
    }

    /// The bridge index of control id `id` (100 + b), nil for any other id. Cost: O(1). Deterministic.
    static func bridge(ofID id: Int) -> Int? {
        (bridgeIDBase..<bridgeIDEnd).contains(id) ? id - bridgeIDBase : nil
    }

    /// The pickable whose bounds frame control `id`: island i for its phase control 400 + i, otherwise the id itself
    /// (island i's mode or fixed control i, bridge b's control 100 + b). Cost: O(1). Deterministic.
    static func pickableID(ofControl id: Int) -> Int {
        (phaseIDBase..<phaseIDEnd).contains(id) ? id - phaseIDBase : id
    }

    /// True when control `id` is an adjustable island control (mode or phase) of the last model.
    private func isAdjustableControl(_ id: Int) -> Bool {
        guard Self.bridge(ofID: id) == nil, Self.pickableID(ofControl: id) >= 0,
              Self.pickableID(ofControl: id) < Self.bridgeIDBase else { return false }
        return accessibilityModel.contains { $0.id == id && $0.kind == .adjustable }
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

    /// One key command per row of `HarmonicArchipelagoInputMap.bindings`, in table order.
    public override var keyCommands: [UIKeyCommand]? { Self.keyCommandTable }

    /// The key commands, built once from the shared table (`SceneKeyCommands.make`).
    private static let keyCommandTable: [UIKeyCommand] = SceneKeyCommands.make(
        table: HarmonicArchipelagoInputMap.bindings,
        action: #selector(HarmonicArchipelagoInputView.handleKeyCommand(_:)),
        title: HarmonicArchipelagoInputView.title(_:))

    /// The discoverability title of `command` (shown in the hardware-keyboard overlay). Cost: O(1). Deterministic.
    nonisolated static func title(_ command: ArchipelagoKeyCommand) -> String {
        switch command {
        case .nextIsland: return "Next island"
        case .previousIsland: return "Previous island"
        case .nextBridge: return "Next bridge"
        case .previousBridge: return "Previous bridge"
        case .phaseUp: return "Phase forward"
        case .phaseDown: return "Phase back"
        case .modeUp: return "Mode up"
        case .modeDown: return "Mode down"
        case .modePlace(let d): return "Mode place \(d)"
        case .apply: return "Apply change"
        case .clearPending: return "Cancel change"
        case .undo: return "Undo"
        case .redo: return "Redo"
        case .restart: return "Restart level"
        case .check: return "Check"
        case .resetView: return "Reset view"
        }
    }

    /// The command of a UIKit key command made from `HarmonicArchipelagoInputMap.bindings`, nil for any other
    /// (internal; tests).
    static func command(of key: UIKeyCommand) -> ArchipelagoKeyCommand? {
        SceneKeyCommands.command(of: key, in: HarmonicArchipelagoInputMap.bindings)
    }

    /// The action of every key command: sends its `ArchipelagoKeyCommand`.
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

    /// Re-frames the first view for a new aspect (R03-G04-07 plan I7: `HarmonicArchipelagoInteraction.reframe`, only
    /// while no touch is down) and refreshes the accessibility frames when the size changes.
    public override func layoutSubviews() {
        super.layoutSubviews()
        if touchIDs.isEmpty, bounds.width > 0, bounds.height > 0 {
            interaction?.reframe(viewport: Vec2(Double(bounds.width), Double(bounds.height)))
        }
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
        guard let interaction, let level, let snapshot, let state else { return }
        let viewport: Vec2 = Vec2(Double(bounds.width), Double(bounds.height))
        let aspect: Double = viewport.y > 0 ? viewport.x / viewport.y : 1
        let viewProjection: Mat4 = interaction.camera.viewProjection(aspect: aspect)
        let minimum: Double = SceneTextSize.minimumTarget(for: traitCollection.preferredContentSizeCategory)
        let list: [ObjectControl] = HarmonicArchipelagoInputMap.controls(level: level, state: state,
                                                                         pending: interaction.pending)
        let controls: SceneControls = (try? SceneControls(list)) ?? Self.noControls
        // Both elements of an island are framed by its part: the shared aliases 400 + i (agent C's picking file).
        let framing: [Pickable] = HarmonicArchipelagoPicking.elementPickables(snapshot)
        let model: [SceneElement] = controls
            .elements(pickables: framing, viewProjection: viewProjection, viewport: viewport)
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
