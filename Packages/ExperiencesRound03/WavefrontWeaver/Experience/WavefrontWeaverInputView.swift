// WavefrontWeaverInputView — feature R03-G18-06 T-R03G1806-040 (agent I) (spec US4; FR-R03G1806-001, 008, 009;
// data-model.md §Accessibility elements; contracts/interaction.md §Input view). The UIKit bridge of the pure
// `WavefrontWeaverInteraction`: it holds no rules, reads no clock, draws nothing and owns no GL object. Its body —
// touches as `PointerEvent`s with `UITouch.timestamp`, the hardware keys, the accessibility actions, the quiet
// `time(now:)` filter, the gesture cancel on leaving the window or the app resigning active, the re-framing on layout,
// the element refresh and "Reset view" — is `SceneInteractionView`'s (VisualCoreUI), shared with the earlier
// round-three games; this file supplies only what is Wavefront Weaver's:
//
// - `update(level:snapshot:play:tick:)`: a level other than the last one gets a new driver (`replaceDriver(_:)`:
//   nothing selected, nothing pending, the authored view framed for the view's aspect; nothing persisted), the frame
//   pickables are recomputed when the snapshot changed (or the level is new), then `setScene` stores the snapshot, the
//   play and the tick of the following events (`tick`, or the play's `tick`, or 0 before the first action) and
//   refreshes the elements. The snapshot is the drawn one; the play may be newer, because only the drawing waits.
// - `setSettings(_:)`: the settings of new interactions and of the running one, from the next event on.
// - The element model: one element per entry of `WavefrontWeaverInputMap.controls(level:play:)` (sources 100 + k,
//   targets 400 + i, forbidden cells 500 + i), framed by the shared projection (`projectedElements(controls:framing:)`)
//   of `WavefrontWeaverPicking.elementPickables(_:level:)` through the driver's camera at the view's size and grown to
//   the touch target. An object outside the view gives a hidden entry and so no element; the keys still reach it.
//   "Reset view" is the container's action, not an element.
// - Moving VoiceOver focus selects nothing; activate, increment, decrement and the named moves go through the
//   controller's `accessibility(_:control:play:tick:)`, which selects.
// - The `SceneInteractionDriving` conformance of `WavefrontWeaverInteraction` (at the end of this file; the Scene
//   module cannot import VisualCoreUI). The driver's `State` is `WavefrontWeaverPlay`; the three witnesses forward to
//   the controller's own `handle`, `command` and `accessibility`. The quiet rule is the shared default through
//   `TwistSelectionOutput` and `TwistSelectionState`; `orbit`, `camera`, `time(now:)`, `cancel()` and
//   `reframe(viewport:)` are the controller's.
//
// What the caller does with the outputs, the frame driver and a new level is listed in contracts/interaction.md
// §What the caller does.
#if os(iOS)
import Foundation
import UIKit
import VisualCoreMath
import VisualCoreScenes
import VisualCoreUI
import WavefrontWeaverCore
import WavefrontWeaverScene

/// The touch, key and accessibility surface of Wavefront Weaver on the shared `SceneInteractionView`, one level at a
/// time: touches, hardware keys and VoiceOver or Switch Control actions in, the pure interaction's outputs out (see
/// the file header). Its accessibility identifier is "wavefront-weaver-input".
///
/// Range: main actor only. Cost: O(1) per touch or key plus the interaction's own cost; an accessibility refresh is
/// O(pickables + controls). Deterministic: the same updates, events and commands give the same outputs in the same
/// order.
@MainActor
public final class WavefrontWeaverInputView: SceneInteractionView<WavefrontWeaverInteraction> {
    /// The settings of new interactions (move fraction, step travel, touch radius, highlight gain, contrast flag); the
    /// running interaction uses the same ones.
    ///
    /// Range: checked settings. Cost: O(1) to read. Deterministic. Main actor.
    public private(set) var settings: WeaveInputSettings

    /// The controller after the last event (the base's `driver`); nil before the first `update`.
    ///
    /// Range: nil or an interaction of the last level. Cost: O(1) to read. Deterministic. Main actor.
    public var interaction: WavefrontWeaverInteraction? { driver }

    /// The level of the last `update`, nil before the first.
    ///
    /// Range: nil or a validated level. Cost: O(1) to read. Deterministic. Main actor.
    public private(set) var level: WavefrontWeaverLevel?

    /// The accessibility frame pickables of the last snapshot (`WavefrontWeaverPicking.elementPickables`), recomputed
    /// only when the snapshot or the level changes (internal; tests).
    private(set) var framing: [Pickable] = []

    /// An input view whose interactions use `settings`, with the accessibility identifier "wavefront-weaver-input".
    /// Nothing is delivered before the first `update(level:snapshot:play:tick:)`.
    ///
    /// Range: any checked settings. Cost: O(1). Deterministic. Main actor.
    public init(settings: WeaveInputSettings = .standard) {
        self.settings = settings
        super.init(accessibilityIdentifier: "wavefront-weaver-input")
    }

    /// Uses `settings` from the next event on, in the running interaction too; the selection, the camera and a gesture
    /// in progress stay. Delivers no output.
    ///
    /// Range: any checked settings. Cost: O(1). Deterministic. Main actor.
    public func setSettings(_ settings: WeaveInputSettings) {
        self.settings = settings
        apply { (driver: inout WavefrontWeaverInteraction, _: WavefrontWeaverPlay) -> WeaveInteractionOutput? in
            driver.setSettings(settings)
            return nil
        }
    }

    /// Hands over the level, the snapshot being drawn and the play, and refreshes the accessibility elements. A level
    /// other than the last one starts a new interaction (nothing selected or pending, the authored view framed for the
    /// view's aspect; nothing persisted) and forgets every live touch; the same level keeps the selection, the camera
    /// and a gesture in progress. `tick` is the tick of the following events; nil uses the play's `tick` (0 before its
    /// first action). Events before the first update are ignored. Delivers no output.
    ///
    /// Range: a snapshot compiled from `level`, at `play`'s state, a previewed one or the one still drawn. Cost: the
    /// snapshot comparison, O(vertices) when it changed (new frame pickables), then O(pickables + controls) for the
    /// elements. Deterministic. Main actor.
    public func update(level: WavefrontWeaverLevel, snapshot: WavefrontSceneSnapshot, play: WavefrontWeaverPlay,
                       tick: Int? = nil) {
        var newLevel: Bool = false
        if self.level != level || driver == nil {
            replaceDriver(WavefrontWeaverInteraction(level: level, snapshot: snapshot, settings: settings,
                                                     aspect: framingAspect))
            self.level = level
            newLevel = true
        }
        if newLevel || self.snapshot != snapshot {
            framing = WavefrontWeaverPicking.elementPickables(snapshot, level: level)
        }
        let eventTick: Int = tick ?? play.tick ?? 0
        setScene(snapshot: snapshot, state: play, tick: eventTick)
    }

    /// The elements of `WavefrontWeaverInputMap.controls(level:play:)`, framed by the objects' own vertices through the
    /// shared projection (see the file header); empty before the first `update`.
    ///
    /// Range: at most 4 sources and 16 marks. Cost: O(controls + pickables). Deterministic. Main actor.
    public override func elementModel() -> [SceneElement] {
        guard let level, let play = state else { return [] }
        let controls: [ObjectControl] = WavefrontWeaverInputMap.controls(level: level, play: play)
        return projectedElements(controls: controls, framing: framing)
    }

    /// Not supported: the view is made in code only.
    ///
    /// Range: none; always stops the program. Cost: O(1). Deterministic.
    @available(*, unavailable)
    public required init?(coder: NSCoder) {
        fatalError("WavefrontWeaverInputView is made in code only")
    }

    // MARK: Key titles

    /// The discoverability title of `command` (shown in the hardware-keyboard overlay): "Next source", "Previous
    /// source", "Next mark", "Previous mark", the move's name of `WavefrontWeaverInputMap.moveName(_:)` ("Move right"),
    /// "Turn dial clockwise" (+1, seen from above), "Turn dial counterclockwise" (−1; a direction of 0, which no key
    /// sends, "Turn dial"), "Clear selection", and for the five history commands the shared titles ("Undo", "Redo",
    /// "Restart level", "Check", "Reset view").
    ///
    /// Range: any command; one distinct title per command kind, axis and turn direction. Cost: O(1). Deterministic.
    /// Any actor.
    public nonisolated static func title(_ command: WeaveKeyCommand) -> String {
        if let shared: String = WavefrontWeaverInputMap.history.title(of: command) { return shared }
        switch command {
        case .nextSource: return "Next source"
        case .previousSource: return "Previous source"
        case .nextMark: return "Next mark"
        case .previousMark: return "Previous mark"
        case .move(let axis): return WavefrontWeaverInputMap.moveName(axis)
        case .turn(let direction):
            if direction > 0 { return "Turn dial clockwise" }
            if direction < 0 { return "Turn dial counterclockwise" }
            return "Turn dial"
        case .clearSelection: return "Clear selection"
        case .undo: return SceneHistoryCommand.undo.title
        case .redo: return SceneHistoryCommand.redo.title
        case .restart: return SceneHistoryCommand.restart.title
        case .check: return SceneHistoryCommand.check.title
        case .resetView: return SceneHistoryCommand.resetViewTitle
        }
    }
}

/// Wavefront Weaver's interaction as the driver of `SceneInteractionView`: `orbit`, `camera`, `time(now:)`, `cancel()`
/// and `reframe(viewport:)` are the controller's own; this forwards the pointer, key and accessibility paths with the
/// play as the state, and adds the key table, its titles and the reset command. Not bound to an actor; the view calls
/// it on the main actor.
extension WavefrontWeaverInteraction: SceneInteractionDriving {
    /// The command "Reset view" on the container sends: `.resetView`.
    ///
    /// Range: fixed. Cost: O(1). Deterministic. Any actor.
    public static var resetViewCommand: WeaveKeyCommand { .resetView }

    /// The hardware-key table: `WavefrontWeaverInputMap.bindings`.
    ///
    /// Range: 18 fixed rows. Cost: O(1). Deterministic. Any actor.
    public static var keyBindings: [SceneKeyBinding<WeaveKeyCommand>] { WavefrontWeaverInputMap.bindings }

    /// The discoverability title of `command`: `WavefrontWeaverInputView.title(_:)`.
    ///
    /// Range: any command. Cost: O(1). Deterministic. Any actor.
    public static func keyTitle(_ command: WeaveKeyCommand) -> String {
        WavefrontWeaverInputView.title(command)
    }

    /// One pointer event: the controller's `handle(_:viewport:snapshot:play:tick:)` with `state` as the play.
    ///
    /// Range: any event. Cost: the controller's. Deterministic. Any actor.
    public mutating func handle(_ event: PointerEvent, viewport: Vec2, snapshot: WavefrontSceneSnapshot,
                                state: WavefrontWeaverPlay, tick: Int) -> WeaveInteractionOutput {
        handle(event, viewport: viewport, snapshot: snapshot, play: state, tick: tick)
    }

    /// One key command: the controller's `command(_:play:tick:)` with `state` as the play.
    ///
    /// Range: any command. Cost: the controller's. Deterministic. Any actor.
    public mutating func command(_ command: WeaveKeyCommand, state: WavefrontWeaverPlay,
                                 tick: Int) -> WeaveInteractionOutput {
        self.command(command, play: state, tick: tick)
    }

    /// One accessibility action of control `id`: the controller's `accessibility(_:control:play:tick:)` with `state`
    /// as the play.
    ///
    /// Range: any action and id. Cost: the controller's. Deterministic. Any actor.
    public mutating func accessibility(_ action: ControlAction, control id: Int, state: WavefrontWeaverPlay,
                                       tick: Int) -> WeaveInteractionOutput {
        accessibility(action, control: id, play: state, tick: tick)
    }
}

/// `WeaveInteractionOutput` under the shared quiet rule: its stored `actions`, `cameraChanged`, `feedback`,
/// `selection` and `pending` are the witnesses.
///
/// Range: any output. Cost: none added. Deterministic.
extension WeaveInteractionOutput: TwistSelectionOutput {}

/// `WavefrontWeaverInteraction`'s `selection` and `pending` for the shared quiet rule, so `isQuiet(_:before:)` is
/// `SceneInteractionDriving`'s default.
///
/// Range: any interaction. Cost: none added. Deterministic.
extension WavefrontWeaverInteraction: TwistSelectionState {}
#endif
