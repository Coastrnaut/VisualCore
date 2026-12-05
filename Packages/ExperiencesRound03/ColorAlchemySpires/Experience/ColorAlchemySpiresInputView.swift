// ColorAlchemySpiresInputView — feature R03-G05-06 T-R03G0506-026 (agent F) (FR-R03G0506-004, 007 … 010; spec
// clarification 2; research D6, D7, D9; data-model.md §SpireKeyCommand, §Accessibility elements; contracts/
// interaction.md, section "ColorAlchemySpiresExperience (iOS)"). The UIKit bridge of the pure
// `ColorAlchemySpiresInteraction`: it holds no rules and draws nothing. Every helper a second game would copy comes
// from the shared bridge in `VisualCoreUI` (`SceneInputHost`, `SceneKeyCommands`, `SceneAccessibility`,
// `SceneTextSize`), as Harmonic Archipelago's input view after R03-G05-06 T-R03G0506-010, so nothing here is copied
// from another game: dispatch, key titles and the element model stay here, the plumbing is the host's.
//
// - Touches become `PointerEvent`s in view points with `UITouch.timestamp` (never a clock read). Each touch gets the
//   smallest id ≥ 1 not held by another live touch (`SceneInputHost`), stable for the touch's life; a cancelled
//   touch is sent as `cancelled`. Leaving the window or the app resigning active while a touch is down cancels the
//   whole gesture (a carry ends with no action and its preview ends).
// - `keyCommands` are the 22 rows (14 kinds) of `ColorAlchemySpiresInputMap.bindings` (data-model.md
//   §SpireKeyCommand): arrows, Tab / ⇧Tab, B / ⇧B, 1 … 6, Return, Delete, Escape, ⌘Z / ⇧⌘Z, ⌘R, Space and 0, built
//   by `SceneKeyCommands.make`. Arrows are never mirrored for right-to-left layouts.
// - Accessibility (research D7): one element per entry of `ColorAlchemySpiresInputMap.controls(level:state:armed:)`
//   (per cell an adjustable plinth or a static rock or fixed spire, id c; per tray kind a button, id 300 + k; per beam
//   a static element, id 100 + b), framed by the shared projection (`SceneControls.elements`) of
//   `ColorAlchemySpiresPicking.elementPickables(_:level:)` (cells and beams by their part meshes, tray kinds by their
//   slot boxes) through the interaction's camera at the view's size; a frame smaller than the HUD touch target (44 pt
//   × the text size factor) is grown about its centre (`SceneElement.grown(minimum:viewport:)`). "Reset view" is a
//   container action while `orbit.isMoved`. Increment, decrement, activate and the named actions ("Lift top disc",
//   Undo, Redo, Restart, Check) go through the pure controller's `accessibility(_:control:state:tick:)`, so the view
//   and a host transcript give the same output (FR-R03G0506-010). Moving VoiceOver focus selects nothing (research D7
//   names no focus rule; the controller's activate selects).
// - The tick of every event is the one handed to `update`, by default the state's `lastTick` (the play accepts a tick
//   ≥ `lastTick`, so no event is refused as stale).
// - Every output of the interaction goes to `onOutput`, in order. The caller applies the actions, reports refusals
//   with `ColorAlchemySpiresInteraction.rejected(_:action:state:)`, draws `previewStacks(_:) ?? state.stacks`, sets
//   the drawing's highlight (`ColorAlchemySpiresLitDrawing.setHighlight(_:armed:gain:)` with
//   `settings.highlightGain`) and calls `update` again.
//
// The internal entry points `send(_:)`, `perform(_:)`, `performAccessibility(id:action:)` and `time(now:)` let
// simulator tests drive the view without real `UITouch` objects.
#if os(iOS)
import ColorAlchemySpiresCore
import ColorAlchemySpiresScene
import Foundation
import UIKit
import VisualCoreMath
import VisualCoreScenes
import VisualCoreUI

/// The UIKit input bridge of Color Alchemy Spires: touches, hardware keys and VoiceOver or Switch Control actions in,
/// the pure interaction's outputs out (see the file header).
///
/// Cost: O(1) per touch or key plus the interaction's own cost; an accessibility refresh is O(pickables + controls)
/// (at most 54 of each). Deterministic: the same updates, events and commands give the same outputs, in the same
/// order.
@MainActor
public final class ColorAlchemySpiresInputView: UIView {
    /// Receives every output of the interaction, in order; nil drops them (the interaction still advances).
    ///
    /// Range: any closure or nil. Cost: O(1) to set. Deterministic: called once per delivered output.
    public var onOutput: ((SpireInteractionOutput) -> Void)?

    /// The input settings every interaction of this view is made with (touch radius, highlight gain).
    ///
    /// Range: validated settings. Cost: O(1) to read. Deterministic.
    public let settings: SpireInputSettings

    /// The pure interaction (selection, armed kind, carry, camera orbit) after the last event; nil before the first
    /// `update`. A different level makes a new one (nothing selected or armed, the authored view).
    ///
    /// Range: nil or an interaction of the last level. Cost: O(1) to read. Deterministic.
    public private(set) var interaction: ColorAlchemySpiresInteraction?

    /// The level of the last `update`, nil before the first.
    private var level: ColorAlchemySpiresLevel?
    /// The snapshot of the last `update`, nil before the first.
    private var snapshot: SpireSceneSnapshot?
    /// The play state of the last `update`, nil before the first.
    private var state: ColorAlchemySpiresState?
    /// The tick of the last `update` (its `tick`, or the state's `lastTick`).
    private(set) var tick: Int = 0
    /// The accessibility frame pickables of `snapshot` (recomputed only when the snapshot changes; internal, tests).
    private(set) var framing: [Pickable] = []

    /// The shared touch, observer and accessibility plumbing: live touches and their pointer ids, the focus and
    /// resign-active observers, the UIKit elements and the "Reset view" action (research D9).
    private let host: SceneInputHost = SceneInputHost()

    /// The element model of the last accessibility refresh (internal; tests): one entry per control, hidden entries
    /// included, frames already grown to the minimum touch target.
    var accessibilityModel: [SceneElement] { host.elementModel }
    /// The UIKit elements of the visible entries of `accessibilityModel`, in model order (internal; tests).
    var objectElements: [UIAccessibilityElement] { host.objectElements }
    /// The control ids of `objectElements`, in the same order (internal; tests).
    var elementIDs: [Int] { host.elementIDs }
    /// Whether the container offers "Reset view" now (internal; tests).
    var showsResetView: Bool { host.showsResetView }
    /// The number of touches holding a pointer id (internal; tests).
    var touchCount: Int { host.touchCount }

    /// An input view whose interactions use `settings`. Nothing is delivered before the first
    /// `update(level:snapshot:state:tick:)`.
    ///
    /// Range: any validated settings. Cost: O(1). Deterministic.
    public init(settings: SpireInputSettings = .standard) {
        self.settings = settings
        super.init(frame: .zero)
        isMultipleTouchEnabled = true
        isOpaque = false
        backgroundColor = .clear
        isAccessibilityElement = false
        accessibilityIdentifier = "color-alchemy-spires-input"
        let traits: [UITrait] = [UITraitPreferredContentSizeCategory.self]
        registerForTraitChanges(traits) { (view: ColorAlchemySpiresInputView, _: UITraitCollection) in
            view.refreshAccessibility()
        }
    }

    /// Not supported: the view is made in code only.
    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("ColorAlchemySpiresInputView is made in code only")
    }

    /// Hands the view the level, the snapshot being drawn (the preview snapshot during a carry) and the current play
    /// state, and refreshes the accessibility elements. A level other than the last one starts a new interaction
    /// (nothing selected or armed, the authored view framed for the view's aspect; clarification 4: nothing
    /// persisted). `tick` is the tick of the following events; nil uses `state.lastTick`. Events before the first
    /// update are ignored.
    ///
    /// Range: a snapshot compiled from `level`. Cost: O(parts + cells · heights + kinds) when the snapshot changed
    /// (new frame pickables), then O(pickables + controls). Deterministic.
    public func update(level: ColorAlchemySpiresLevel, snapshot: SpireSceneSnapshot, state: ColorAlchemySpiresState,
                       tick: Int? = nil) {
        if self.level != level || interaction == nil {
            host.removeAllTouches()
            let aspect: Double = bounds.height > 0 && bounds.width > 0 ? Double(bounds.width / bounds.height) : 1
            interaction = ColorAlchemySpiresInteraction(level: level, snapshot: snapshot, settings: settings,
                                                        aspect: aspect)
            self.level = level
            self.snapshot = nil
        }
        if self.snapshot != snapshot {
            framing = ColorAlchemySpiresPicking.elementPickables(snapshot, level: level)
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
        let output: SpireInteractionOutput = current.handle(event, viewport: viewport, snapshot: snapshot,
                                                            state: state, tick: tick)
        interaction = current
        deliver(output)
    }

    /// Sends one key command to the interaction and delivers its output; ignored before the first update. The key
    /// command action calls this; tests call it directly.
    func perform(_ command: SpireKeyCommand) {
        guard var current = interaction, let state else { return }
        let output: SpireInteractionOutput = current.command(command, state: state, tick: tick)
        interaction = current
        deliver(output)
    }

    /// Routes one accessibility action of control `id` (or "Reset view", `SceneAccessibility.resetViewID`) exactly
    /// as VoiceOver and Switch Control do (research D7) through the pure controller's
    /// `accessibility(_:control:state:tick:)`, so the view and a host transcript give the same output; reset view on
    /// the container (activate or `.resetView`) sends `.resetView`.
    func performAccessibility(id: Int, action: ControlAction) {
        guard var current = interaction, let state else { return }
        if id == SceneAccessibility.resetViewID {
            if action == .resetView || action == .activate { perform(.resetView) }
            return
        }
        let output: SpireInteractionOutput = current.accessibility(action, control: id, state: state, tick: tick)
        interaction = current
        deliver(output)
    }

    /// Advances the interaction's gesture timeouts (tap and double tap) to `now`, the event-clock time in seconds the
    /// presenter's frame passes in; delivers the output when anything happened (an action, a camera change, feedback,
    /// or a changed selection, armed kind or carry). The presenter calls it once per frame.
    ///
    /// Range: any time on the `UITouch.timestamp` clock; a non-finite time changes nothing. Cost: O(1) plus the
    /// shared flow. Deterministic for the same events and times.
    public func time(now: Double) {
        guard var current = interaction else { return }
        let selection: SpireSelection? = current.selection
        let armed: Int? = current.armed
        let carry: SpireCarry? = current.carry
        let output: SpireInteractionOutput = current.time(now: now)
        interaction = current
        if Self.isQuiet(output), output.selection == selection, output.armed == armed, output.carry == carry {
            return
        }
        deliver(output)
    }

    /// Cancels the gesture in progress (system cancel, teardown) and forgets every live touch: a carry ends with no
    /// action and no preview; the selection and the armed kind stay.
    ///
    /// Range: any time. Cost: O(1). Deterministic.
    public func cancelGesture() {
        host.removeAllTouches()
        guard var current = interaction else { return }
        let output: SpireInteractionOutput = current.cancel()
        interaction = current
        deliver(output)
    }

    // MARK: Output

    /// Refreshes the accessibility elements and hands `output` to `onOutput`.
    private func deliver(_ output: SpireInteractionOutput) {
        refreshAccessibility()
        onOutput?(output)
    }

    /// True when `output` carries no action, no camera change and no feedback (the caller compares the selection,
    /// the armed kind and the carry).
    private static func isQuiet(_ output: SpireInteractionOutput) -> Bool {
        output.actions.isEmpty && !output.cameraChanged && output.feedback.isEmpty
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

    /// One key command per row of `ColorAlchemySpiresInputMap.bindings`, in table order (22).
    public override var keyCommands: [UIKeyCommand]? { Self.keyCommandTable }

    /// The key commands, built once from the shared table (`SceneKeyCommands.make`).
    private static let keyCommandTable: [UIKeyCommand] = SceneKeyCommands.make(
        table: ColorAlchemySpiresInputMap.bindings,
        action: #selector(ColorAlchemySpiresInputView.handleKeyCommand(_:)),
        title: ColorAlchemySpiresInputView.title(_:))

    /// The discoverability title of `command` (shown in the hardware-keyboard overlay). Cost: O(1). Deterministic.
    nonisolated static func title(_ command: SpireKeyCommand) -> String {
        switch command {
        case .move(let dx, let dy):
            if dx > 0 { return "Move right" }
            if dx < 0 { return "Move left" }
            return dy < 0 ? "Move up" : "Move down"
        case .nextPlinth: return "Next plinth"
        case .previousPlinth: return "Previous plinth"
        case .nextBeam: return "Next beam"
        case .previousBeam: return "Previous beam"
        case .arm(let digit): return "Arm kind \(digit)"
        case .place: return "Place disc"
        case .lift: return "Lift top disc"
        case .clear: return "Clear selection"
        case .undo: return "Undo"
        case .redo: return "Redo"
        case .restart: return "Restart level"
        case .check: return "Check"
        case .resetView: return "Reset view"
        }
    }

    /// The command of a UIKit key command made from `ColorAlchemySpiresInputMap.bindings`, nil for any other
    /// (internal; tests).
    static func command(of key: UIKeyCommand) -> SpireKeyCommand? {
        SceneKeyCommands.command(of: key, in: ColorAlchemySpiresInputMap.bindings)
    }

    /// The action of every key command: sends its `SpireKeyCommand`.
    @objc private func handleKeyCommand(_ sender: UIKeyCommand) {
        guard let command = Self.command(of: sender) else { return }
        perform(command)
    }

    // MARK: View lifecycle

    /// Entering a window observes app deactivation and takes the keys; leaving it cancels the gesture in progress
    /// and stops observing.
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

    /// Re-frames the first view for a new aspect (`ColorAlchemySpiresInteraction.reframe`, analysis A1; only while no
    /// touch is down) and refreshes the accessibility frames when the size changes.
    public override func layoutSubviews() {
        super.layoutSubviews()
        if !host.hasTouches, bounds.width > 0, bounds.height > 0 {
            interaction?.reframe(viewport: Vec2(Double(bounds.width), Double(bounds.height)))
        }
        refreshAccessibility()
    }

    /// Starts the host's observers: focus moves select nothing (see the file header); the app resigning active while
    /// a touch is down cancels the gesture.
    private func observe() {
        host.start(onFocus: { (_: ObjectIdentifier?) in }, onResign: { [weak self] in
            self?.cancelGesture()
        })
    }

    // MARK: Accessibility

    /// An empty control set; the force-try cannot trap (no control, no duplicate).
    static let noControls: SceneControls = try! SceneControls([])

    /// Rebuilds the element model from the input map's controls (with the interaction's armed kind), the frame
    /// pickables, the interaction's camera and the view's size and applies it through the host
    /// (`SceneInputHost.refresh`): the existing UIKit elements are updated in place when the visible ids, kinds and
    /// actions are unchanged (so VoiceOver keeps its focus), otherwise new ones are made and a layout change is
    /// posted. "Reset view" follows `orbit.isMoved`.
    func refreshAccessibility() {
        guard let interaction, let level, let state else { return }
        let viewport: Vec2 = Vec2(Double(bounds.width), Double(bounds.height))
        let aspect: Double = viewport.y > 0 ? viewport.x / viewport.y : 1
        let viewProjection: Mat4 = interaction.camera.viewProjection(aspect: aspect)
        let minimum: Double = SceneTextSize.minimumTarget(for: traitCollection.preferredContentSizeCategory)
        let list: [ObjectControl] = ColorAlchemySpiresInputMap.controls(level: level, state: state,
                                                                        armed: interaction.armed)
        let controls: SceneControls = (try? SceneControls(list)) ?? Self.noControls
        let model: [SceneElement] = controls
            .elements(pickables: framing, viewProjection: viewProjection, viewport: viewport)
            .map { (element: SceneElement) -> SceneElement in element.grown(minimum: minimum, viewport: viewport) }
        let reset: Bool = interaction.orbit.isMoved
        host.refresh(model: model, showsResetView: reset, in: self) { [weak self] (id: Int, action: ControlAction) in
            self?.performAccessibility(id: id, action: action)
        }
    }
}
#endif
