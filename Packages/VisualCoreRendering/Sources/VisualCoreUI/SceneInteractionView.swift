// SceneInteractionView.swift — feature R03-G06-06 T-R03G0606-010 (agent D) (lift L9; research D8; contracts/
// interaction.md, section "VisualCoreUI"). The common body of the scene games' UIKit input views, lifted so no game
// copies it (owner ruling 2026-12-03): Prism Symphony, Harmonic Archipelago and Color Alchemy Spires repeated it line
// for line, and Gradient Locksmith is the fourth user. The plumbing below it (touches, observers, UIKit elements) is
// `SceneInputHost`'s; the rules are the pure interaction's (`SceneInteractionDriving`).
//
// - `send(_:)`, `perform(_:)` and `performAccessibility(id:action:)` hand one pointer event, key command or
//   accessibility action to the driver with the scene of the last `setScene` and deliver its output; each is ignored
//   before a driver and a scene are set. "Reset view" (id −1, activate or `.resetView`) sends the driver's
//   `resetViewCommand`.
// - `time(now:)` advances the driver's gesture timeouts and delivers only an output that is not quiet
//   (`isQuiet(_:before:)` compares it with the driver as it was before the call).
// - `cancelGesture()` forgets every live touch, then cancels the driver's gesture and delivers the output.
// - Every delivery refreshes the accessibility elements first, then hands the output to `onOutput`.
// - Touches become pointer events through the host (view points, `UITouch.timestamp`); hardware keys are the
//   driver's `keyBindings`, titled by `keyTitle(_:)`; entering a window starts the focus and resign-active observers
//   and takes the keys; leaving it stops them and cancels a gesture in progress; a layout without a touch down
//   re-frames the driver for the view's aspect (`reframe(viewport:)`), then refreshes the elements.
//
// What stays with each game: building the driver (`replaceDriver(_:)` from its own `update`), its element model
// (`elementModel()`, usually through `projectedElements(controls:framing:)`), its focus rule
// (`accessibilityFocus(id:)`), its selection helpers (`apply(_:)`) and its texts.
//
// R03-G06-06 T-R03G0606-038 (agent Q): Harmonic Helix and Ripple Clockwork are the fifth and sixth users. For them
// the view gained two optional rules, both off by default so the first four users are unchanged:
// - `trailingElements()`: read-only entries after the control elements (Helix's rings, Ripple's nodes and capsules).
//   The view keeps one static-text UIKit element per visible entry (`trailingObjectElements`) and makes new ones only
//   when the visible entries change, so VoiceOver keeps its focus; the host lists them after the control elements.
// - "Selected by focus" (`init(accessibilityIdentifier:selectsOnFocus:)`): moving accessibility focus onto control
//   `id` selects it through the driver's `selectForFocus(_:state:)` when `focusSelection` differs; moving focus off
//   the controls clears a selection that focus made. Any delivered output the driver calls
//   `clearsFocusSelection(_:)` forgets that focus made the selection.
// `performAccessibility(id:action:)` is overridable for a game whose accessibility dispatch delivers more than one
// output per action (select first, then the command).
#if os(iOS)
import CoreGraphics
import Foundation
import UIKit
import VisualCoreMath
import VisualCoreScenes

/// The pure interaction a `SceneInteractionView` drives: a value type that turns pointer events, key commands and
/// accessibility actions into outputs, owns a bounded camera orbit and names its key table.
///
/// Conform the game's interaction struct to it in the game's iOS module (the conformance only names what the
/// interaction already has, plus the quiet rule, the key table and the reset command). The protocol is not bound to
/// an actor, so a pure, `Sendable` interaction conforms without becoming main-actor isolated; the view calls it on the
/// main actor.
///
/// Range: any value type (the view copies the driver before `time(now:)` to compare). Cost: the driver's own.
/// Deterministic when the driver is.
public protocol SceneInteractionDriving {
    /// The compiled scene a pointer event is hit-tested against.
    associatedtype Snapshot
    /// The play state the commands are checked against.
    associatedtype State
    /// A hardware-key command (one row of `keyBindings`).
    associatedtype Command: Sendable & Equatable
    /// What one event, command or action produced (actions, camera change, feedback, selection).
    associatedtype Output: Equatable

    /// The camera orbit; its `isMoved` decides whether the container offers "Reset view".
    var orbit: BoundedOrbit { get }
    /// The camera the accessibility frames are projected through.
    var camera: OrbitCamera { get }

    /// One pointer event (view points, event timestamp) on a viewport of `viewport` points.
    mutating func handle(_ event: PointerEvent, viewport: Vec2, snapshot: Snapshot, state: State, tick: Int) -> Output
    /// One key command.
    mutating func command(_ command: Command, state: State, tick: Int) -> Output
    /// One accessibility action of control `id` (never the container's "Reset view", which the view maps to
    /// `resetViewCommand`).
    mutating func accessibility(_ action: ControlAction, control id: Int, state: State, tick: Int) -> Output
    /// Advances the gesture timeouts to `now` (event-clock seconds).
    mutating func time(now: Double) -> Output
    /// Cancels the gesture in progress.
    mutating func cancel() -> Output
    /// Re-frames the first view for a viewport of `viewport` points; the view calls it on layout while no touch is
    /// down. The default does nothing (a driver whose view does not depend on the aspect).
    mutating func reframe(viewport: Vec2)

    /// True when `output` of `time(now:)` changed nothing worth delivering, judged against `before`, the driver as it
    /// was before the call (for example: no action, no camera change, no feedback and the same selection).
    static func isQuiet(_ output: Output, before: Self) -> Bool
    /// The command "Reset view" on the container sends.
    static var resetViewCommand: Command { get }
    /// The hardware-key table, one `UIKeyCommand` per row in table order.
    static var keyBindings: [SceneKeyBinding<Command>] { get }
    /// The discoverability title of `command` (shown in the hardware-keyboard overlay).
    static func keyTitle(_ command: Command) -> String

    /// The control id the "selected by focus" rule compares with (nil: nothing selected). The default is nil (a
    /// driver whose view does not select on focus).
    var focusSelection: Int? { get }
    /// Selects control `id` (nil: clears the selection) for the "selected by focus" rule and returns the output to
    /// deliver; nil delivers nothing. The default selects nothing and returns nil.
    mutating func selectForFocus(_ id: Int?, state: State) -> Output?
    /// True when `output` leaves nothing selected, so a selection made by focus is forgotten. The default is false.
    static func clearsFocusSelection(_ output: Output) -> Bool
}

extension SceneInteractionDriving {
    /// Does nothing: the driver's view does not depend on the viewport's aspect.
    ///
    /// Range: any viewport. Cost: O(1). Deterministic.
    public mutating func reframe(viewport: Vec2) {}

    /// Nil: the driver takes no part in the "selected by focus" rule.
    ///
    /// Range: nil. Cost: O(1). Deterministic.
    public var focusSelection: Int? { nil }

    /// Selects nothing and returns nil: the driver takes no part in the "selected by focus" rule.
    ///
    /// Range: any id and state. Cost: O(1). Deterministic.
    public mutating func selectForFocus(_ id: Int?, state: State) -> Output? { nil }

    /// False: no output forgets a selection made by focus.
    ///
    /// Range: any output. Cost: O(1). Deterministic.
    public static func clearsFocusSelection(_ output: Output) -> Bool { false }
}

/// The empty control set a refused control list falls back to; the force-try cannot trap (no control, no duplicate).
private let noSceneControls: SceneControls = try! SceneControls([])

/// The UIKit input bridge every scene game's input view shares: touches, hardware keys and VoiceOver or Switch
/// Control actions in, the driver's outputs out (see the file header). A game subclasses it, builds the driver in its
/// own `update` and supplies its element model and focus rule.
///
/// Cost: O(1) per touch or key plus the driver's own cost; a refresh is the cost of `elementModel()` plus the host's
/// O(n + a). Deterministic: the same scenes, events and commands give the same outputs, in the same order.
@MainActor
open class SceneInteractionView<Driver: SceneInteractionDriving>: UIView {
    /// Receives every delivered output, in order; nil drops them (the driver still advances).
    ///
    /// Range: any closure or nil. Cost: O(1) to set. Deterministic: called once per delivered output.
    public var onOutput: ((Driver.Output) -> Void)?

    /// The driver after the last event; nil before the first `replaceDriver(_:)`.
    ///
    /// Range: nil or the last driver set, advanced by every event since. Cost: O(1) to read. Deterministic.
    public private(set) var driver: Driver?

    /// The snapshot of the last `setScene`, nil before the first.
    ///
    /// Range: nil or any snapshot. Cost: O(1) to read. Deterministic.
    public private(set) var snapshot: Driver.Snapshot?

    /// The play state of the last `setScene`, nil before the first.
    ///
    /// Range: nil or any state. Cost: O(1) to read. Deterministic.
    public private(set) var state: Driver.State?

    /// The tick every following event carries (the last `setScene`'s); 0 before the first.
    ///
    /// Range: any tick. Cost: O(1) to read. Deterministic.
    public private(set) var tick: Int = 0

    /// Whether moving accessibility focus onto a control selects it (the "selected by focus" rule, set at init).
    ///
    /// Range: true or false. Cost: O(1) to read. Deterministic.
    public let selectsOnFocus: Bool

    /// True while the selection was made by moving accessibility focus onto a control; always false while
    /// `selectsOnFocus` is false.
    ///
    /// Range: true or false. Cost: O(1) to read. Deterministic.
    public private(set) var selectedByFocus: Bool = false

    /// One read-only UIKit element (trait `.staticText`) per visible entry of the last `trailingElements()`, in
    /// order; the host lists them after the control elements. The same objects while the visible entries are
    /// unchanged.
    ///
    /// Range: one per visible trailing entry. Cost: O(1) to read. Deterministic.
    public private(set) var trailingObjectElements: [UIAccessibilityElement] = []

    /// The visible trailing entries behind `trailingObjectElements`.
    private var trailingModel: [SceneElement] = []

    /// Live touches, the focus and resign-active observers and the accessibility elements.
    private let host: SceneInputHost = SceneInputHost()

    /// The key commands, built once per view from the driver's table on first use.
    private lazy var keyCommandTable: [UIKeyCommand] = SceneKeyCommands.make(
        table: Driver.keyBindings, action: #selector(handleKeyCommand(_:)),
        title: { (command: Driver.Command) -> String in Driver.keyTitle(command) })

    /// An empty, transparent, multi-touch input view named `identifier` for UI tests; it refreshes its elements when
    /// the preferred text size changes. Nothing is delivered before a driver and a scene are set. `selectsOnFocus`
    /// turns on the "selected by focus" rule (default off; see `selectOnFocus(id:)`).
    ///
    /// Range: any identifier. Cost: O(1). Deterministic.
    public init(accessibilityIdentifier identifier: String, selectsOnFocus: Bool = false) {
        self.selectsOnFocus = selectsOnFocus
        super.init(frame: .zero)
        isMultipleTouchEnabled = true
        isOpaque = false
        backgroundColor = .clear
        isAccessibilityElement = false
        accessibilityIdentifier = identifier
        let traits: [UITrait] = [UITraitPreferredContentSizeCategory.self]
        registerForTraitChanges(traits) { (view: SceneInteractionView<Driver>, _: UITraitCollection) in
            view.refreshAccessibility()
        }
    }

    /// Not supported: the view is made in code only.
    @available(*, unavailable)
    public required init?(coder: NSCoder) {
        fatalError("SceneInteractionView is made in code only")
    }

    // MARK: Inspection

    /// The element model of the last refresh: one entry per control, hidden entries included.
    ///
    /// Range: any model. Cost: O(1). Deterministic.
    public var accessibilityModel: [SceneElement] { host.elementModel }
    /// The UIKit elements of the visible entries of `accessibilityModel`, in model order.
    ///
    /// Range: one per visible entry. Cost: O(1). Deterministic.
    public var objectElements: [UIAccessibilityElement] { host.objectElements }
    /// The control ids of `objectElements`, in the same order.
    ///
    /// Range: the visible ids. Cost: O(1). Deterministic.
    public var elementIDs: [Int] { host.elementIDs }
    /// Whether the container offers "Reset view" now.
    ///
    /// Range: true or false. Cost: O(1). Deterministic.
    public var showsResetView: Bool { host.showsResetView }
    /// The number of touches holding a pointer id.
    ///
    /// Range: ≥ 0. Cost: O(1). Deterministic.
    public var touchCount: Int { host.touchCount }
    /// True while at least one touch holds a pointer id.
    ///
    /// Range: true or false. Cost: O(1). Deterministic.
    public var hasTouches: Bool { host.hasTouches }

    /// The aspect a new driver frames its first view for: width / height of the bounds, 1 while either side is 0.
    ///
    /// Range: > 0. Cost: O(1). Deterministic.
    public var framingAspect: Double {
        bounds.height > 0 && bounds.width > 0 ? Double(bounds.width / bounds.height) : 1
    }

    // MARK: Driver and scene (the game's update)

    /// Forgets every live touch and makes `driver` the view's driver (a new level: nothing selected, the authored
    /// view). Delivers nothing and does not refresh; the game's `update` calls `setScene` next.
    ///
    /// Range: any driver. Cost: O(n) for n live touches. Deterministic.
    public func replaceDriver(_ driver: Driver) {
        host.removeAllTouches()
        self.driver = driver
    }

    /// Hands the view the snapshot being drawn, the current play state and the tick of the following events, then
    /// refreshes the accessibility elements.
    ///
    /// Range: a snapshot of the driver's level. Cost: the refresh. Deterministic.
    public func setScene(snapshot: Driver.Snapshot, state: Driver.State, tick: Int) {
        self.snapshot = snapshot
        self.state = state
        self.tick = tick
        refreshAccessibility()
    }

    /// Runs `body` on the driver with the current state and delivers its output; nil delivers nothing. The driver
    /// is written back either way. Ignored before a driver and a state are set. The game's selection helpers (focus
    /// rules) use it.
    ///
    /// Range: any body. Cost: the body's. Deterministic when the body is.
    public func apply(_ body: (inout Driver, Driver.State) -> Driver.Output?) {
        guard var current = driver, let state else { return }
        let output: Driver.Output? = body(&current, state)
        driver = current
        if let output { deliver(output) }
    }

    // MARK: Entry points

    /// Sends one pointer event (view points, event timestamp) to the driver and delivers its output; ignored before
    /// a driver and a scene are set. The touch handlers call this; tests call it with synthetic events.
    ///
    /// Range: any event. Cost: the driver's. Deterministic.
    public func send(_ event: PointerEvent) {
        guard var current = driver, let snapshot, let state else { return }
        let viewport: Vec2 = Vec2(Double(bounds.width), Double(bounds.height))
        let output: Driver.Output = current.handle(event, viewport: viewport, snapshot: snapshot, state: state,
                                                   tick: tick)
        driver = current
        deliver(output)
    }

    /// Sends one key command to the driver and delivers its output; ignored before a driver and a state are set.
    /// The key command action calls this; tests call it directly.
    ///
    /// Range: any command. Cost: the driver's. Deterministic.
    public func perform(_ command: Driver.Command) {
        guard var current = driver, let state else { return }
        let output: Driver.Output = current.command(command, state: state, tick: tick)
        driver = current
        deliver(output)
    }

    /// Routes one accessibility action of control `id` exactly as VoiceOver and Switch Control do: through the
    /// driver's `accessibility(_:control:state:tick:)`, so the view and a host transcript give the same output.
    /// "Reset view" on the container (id `SceneAccessibility.resetViewID`, activate or `.resetView`) performs the
    /// driver's `resetViewCommand`; any other action on that id does nothing. Ignored before a driver and a state.
    /// The UIKit elements and the container's custom actions call this method, so a game whose dispatch delivers
    /// more than one output per action (select first, then the command) overrides it with `perform(_:)` and
    /// `apply(_:)`.
    ///
    /// Range: any id and action. Cost: the driver's. Deterministic.
    open func performAccessibility(id: Int, action: ControlAction) {
        guard var current = driver, let state else { return }
        if id == SceneAccessibility.resetViewID {
            if action == .resetView || action == .activate { perform(Driver.resetViewCommand) }
            return
        }
        let output: Driver.Output = current.accessibility(action, control: id, state: state, tick: tick)
        driver = current
        deliver(output)
    }

    /// Advances the driver's gesture timeouts to `now`, the event-clock time in seconds the presenter's frame passes
    /// in; delivers the output unless `Driver.isQuiet(_:before:)` calls it quiet. The presenter calls it once per
    /// frame.
    ///
    /// Range: any time on the `UITouch.timestamp` clock. Cost: O(1) plus the driver's. Deterministic.
    public func time(now: Double) {
        guard var current = driver else { return }
        let before: Driver = current
        let output: Driver.Output = current.time(now: now)
        driver = current
        if Driver.isQuiet(output, before: before) { return }
        deliver(output)
    }

    /// Cancels the gesture in progress (system cancel, teardown) and forgets every live touch; delivers the driver's
    /// cancel output when there is a driver.
    ///
    /// Range: any time. Cost: O(n) for n live touches plus the driver's. Deterministic.
    public func cancelGesture() {
        host.removeAllTouches()
        guard var current = driver else { return }
        let output: Driver.Output = current.cancel()
        driver = current
        deliver(output)
    }

    // MARK: Game hooks

    /// The game's element model for the current driver, scene and size (one entry per control, frames grown to the
    /// minimum touch target). The default is empty. Called only while a driver, a snapshot and a state are set.
    ///
    /// Range: any model. Cost: the game's. Deterministic.
    open func elementModel() -> [SceneElement] { [] }

    /// Accessibility focus moved onto control `id` (nil: off the controls or an element that is not ours). The
    /// default applies the "selected by focus" rule (`selectOnFocus(id:)`) when `selectsOnFocus` is true and does
    /// nothing otherwise; a game with another focus rule overrides it (using `apply(_:)`).
    ///
    /// Range: nil or any id. Cost: O(1) here plus the driver's. Deterministic.
    open func accessibilityFocus(id: Int?) {
        if selectsOnFocus { selectOnFocus(id: id) }
    }

    /// The "selected by focus" rule: focus on control `id` that is not the driver's `focusSelection` selects it
    /// (`selectForFocus(id, state:)`), delivers the output and marks the selection as made by focus; nil clears the
    /// selection through `selectForFocus(nil, state:)` only when focus made it and something is still selected.
    /// Ignored before a driver and a state are set; a nil output of the driver delivers nothing and marks nothing.
    ///
    /// Range: nil or any id. Cost: O(1) plus the driver's. Deterministic.
    public func selectOnFocus(id: Int?) {
        guard var current = driver, let state else { return }
        if let id {
            guard current.focusSelection != id else { return }
            let output: Driver.Output? = current.selectForFocus(id, state: state)
            driver = current
            guard let output else { return }
            deliver(output)
            selectedByFocus = true
        } else if selectedByFocus {
            selectedByFocus = false
            guard current.focusSelection != nil else { return }
            let output: Driver.Output? = current.selectForFocus(nil, state: state)
            driver = current
            if let output { deliver(output) }
        }
    }

    /// The game's read-only entries listed after the control elements (parts a player may want read out, no
    /// actions), framed like the controls, usually through `projectedElements(controls:framing:)`; hidden entries
    /// get no element. The default is empty. Called only while a driver, a snapshot and a state are set.
    ///
    /// Range: any entries. Cost: the game's. Deterministic.
    open func trailingElements() -> [SceneElement] { [] }

    /// The elements of `controls` framed by the projection of `framing` through the driver's camera at the view's
    /// size, each grown about its centre to the HUD touch target for the current text size
    /// (`SceneTextSize.minimumTarget`); a control list `SceneControls` refuses gives no element. Empty without a
    /// driver.
    ///
    /// Range: any controls and pickables. Cost: O(controls + pickables). Deterministic.
    public func projectedElements(controls: [ObjectControl], framing: [Pickable]) -> [SceneElement] {
        let set: SceneControls = (try? SceneControls(controls)) ?? noSceneControls
        return projectedElements(controls: set, framing: framing)
    }

    /// The elements of the control set `controls` framed by the projection of `framing` through the driver's camera
    /// at the view's size, each grown about its centre to the HUD touch target for the current text size
    /// (`SceneTextSize.minimumTarget`). Empty without a driver.
    ///
    /// Range: any control set and pickables. Cost: O(controls + pickables). Deterministic.
    public func projectedElements(controls: SceneControls, framing: [Pickable]) -> [SceneElement] {
        guard let driver else { return [] }
        let viewport: Vec2 = Vec2(Double(bounds.width), Double(bounds.height))
        let aspect: Double = viewport.y > 0 ? viewport.x / viewport.y : 1
        let viewProjection: Mat4 = driver.camera.viewProjection(aspect: aspect)
        let minimum: Double = SceneTextSize.minimumTarget(for: traitCollection.preferredContentSizeCategory)
        return controls
            .elements(pickables: framing, viewProjection: viewProjection, viewport: viewport)
            .map { (element: SceneElement) -> SceneElement in element.grown(minimum: minimum, viewport: viewport) }
    }

    // MARK: Output

    /// Forgets that focus made the selection when the driver says `output` clears it, refreshes the accessibility
    /// elements and hands `output` to `onOutput`.
    private func deliver(_ output: Driver.Output) {
        if Driver.clearsFocusSelection(output) { selectedByFocus = false }
        refreshAccessibility()
        onOutput?(output)
    }

    // MARK: Touches

    /// Sends the host's pointer events of `touches` in `phase` (oldest first, ties by pointer id, then position).
    private func forward(_ phase: PointerPhase, _ touches: Set<UITouch>) {
        for event in host.events(for: touches, phase: phase, in: self) { send(event) }
    }

    /// `forward` for synthetic touches (internal; tests): touch i is `keys[i]` at `locations[i]` with timestamp
    /// `timestamps[i]`, through the same host path as real touches.
    func forward(_ phase: PointerPhase, locations: [CGPoint], timestamps: [Double], keys: [ObjectIdentifier]) {
        for event in host.events(locations: locations, phase: phase, timestamps: timestamps, keys: keys) {
            send(event)
        }
    }

    /// Forwards new touches as `began`.
    open override func touchesBegan(_ touches: Set<UITouch>, with event: UIEvent?) { forward(.began, touches) }
    /// Forwards moved touches as `moved`.
    open override func touchesMoved(_ touches: Set<UITouch>, with event: UIEvent?) { forward(.moved, touches) }
    /// Forwards lifted touches as `ended`.
    open override func touchesEnded(_ touches: Set<UITouch>, with event: UIEvent?) { forward(.ended, touches) }
    /// Forwards cancelled touches as `cancelled`.
    open override func touchesCancelled(_ touches: Set<UITouch>, with event: UIEvent?) {
        forward(.cancelled, touches)
    }

    // MARK: Keys

    /// True: the view takes the hardware key commands.
    open override var canBecomeFirstResponder: Bool { true }

    /// One key command per row of `Driver.keyBindings`, in table order.
    open override var keyCommands: [UIKeyCommand]? { keyCommandTable }

    /// The command of a key command made from `Driver.keyBindings`, nil for any other.
    ///
    /// Range: nil or a command of the table. Cost: O(1). Deterministic.
    public static func command(of key: UIKeyCommand) -> Driver.Command? {
        SceneKeyCommands.command(of: key, in: Driver.keyBindings)
    }

    /// The action of every key command: performs its command (internal so tests can fire a key).
    @objc func handleKeyCommand(_ sender: UIKeyCommand) {
        guard let command = Self.command(of: sender) else { return }
        perform(command)
    }

    // MARK: View lifecycle

    /// Entering a window observes accessibility focus (to `accessibilityFocus(id:)`) and app deactivation (cancels
    /// the gesture while a touch is down) and takes the keys; leaving it stops observing and cancels a gesture in
    /// progress.
    open override func didMoveToWindow() {
        super.didMoveToWindow()
        if window != nil {
            host.start(onFocus: { [weak self] (identity: ObjectIdentifier?) in
                guard let self else { return }
                self.accessibilityFocus(id: self.host.elementID(for: identity))
            }, onResign: { [weak self] in
                self?.cancelGesture()
            })
            becomeFirstResponder()
        } else {
            host.stop()
            if host.hasTouches { cancelGesture() }
        }
    }

    /// Re-frames the driver for the new size while no touch is down (`reframe(viewport:)`), then refreshes the
    /// accessibility frames.
    open override func layoutSubviews() {
        super.layoutSubviews()
        if !host.hasTouches, bounds.width > 0, bounds.height > 0 {
            driver?.reframe(viewport: Vec2(Double(bounds.width), Double(bounds.height)))
        }
        refreshAccessibility()
    }

    // MARK: Accessibility

    /// Rebuilds the element model (`elementModel()`) and hands it to the host, which updates the existing UIKit
    /// elements in place when the visible ids, kinds and actions are unchanged (so VoiceOver keeps its focus),
    /// otherwise makes new ones and posts a layout change. The visible entries of `trailingElements()` follow as
    /// read-only elements, made anew (with a layout change) only when those entries change. "Reset view" follows
    /// `orbit.isMoved`. Does nothing before a driver, a snapshot and a state are set.
    ///
    /// Range: any time. Cost: `elementModel()` and `trailingElements()` plus O(n + a + t). Deterministic.
    public func refreshAccessibility() {
        guard let driver, snapshot != nil, state != nil else { return }
        let model: [SceneElement] = elementModel()
        let trailing: [SceneElement] = trailingElements().filter { (entry: SceneElement) -> Bool in !entry.isHidden }
        if trailing != trailingModel {
            // New entries make new elements; unchanged ones keep the same objects (the host compares by identity).
            trailingModel = trailing
            trailingObjectElements = SceneInputHost.staticTextElements(for: trailing, in: self)
        }
        host.refresh(model: model, showsResetView: driver.orbit.isMoved, in: self,
                     trailing: trailingObjectElements) { [weak self] (id: Int, action: ControlAction) in
            self?.performAccessibility(id: id, action: action)
        }
    }
}
#endif
