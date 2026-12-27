// PendulumTimeglassInputView — feature R03-G19-06 T-R03G1906-038 (agent H) (US1 … US4; FR-R03G1906-001, 008, 009;
// data-model.md §Accessibility elements; contracts/interaction.md §PendulumTimeglassExperience). The UIKit bridge of
// the pure `PendulumTimeglassInteraction`: it holds no rules, reads no clock, draws nothing and owns no GL object. Its
// body — touches as `PointerEvent`s with `UITouch.timestamp`, the hardware keys, the accessibility actions, the quiet
// `time(now:)` filter, the gesture cancel on leaving the window or the app resigning active, the re-framing on layout,
// the element refresh and "Reset view" — is `SceneInteractionView`'s (VisualCoreUI), shared with the earlier
// round-three games; this file supplies only what is Pendulum Timeglass's:
//
// - `update(level:snapshot:present:play:tick:)`: a level other than the last one gets a new driver
//   (`replaceDriver(_:)`: nothing selected, no scrub, the wanted tick at the play's focus tick, the authored view
//   framed for the view's aspect; nothing persisted), the frame pickables are recomputed when the snapshot or the
//   present changed (or the level is new), then `setScene` stores the snapshot, the play with the present and the tick
//   of the following events (`tick`, or the play's `tick`, or 0 before the first action) and refreshes the elements.
//   Snapshot and present are the drawn ones; the play may be newer, because only the drawing waits.
// - The element model: one element per entry of `PendulumTimeglassInputMap.controls` (pendulum k at `pendulumBase` + k,
//   then the time at `timeID`), read with the controller's own selection and wanted tick and framed by the shared
//   projection (`projectedElements(controls:framing:)`) of `PendulumTimeglassPicking.elementPickables` through the
//   driver's camera at the view's size, grown to the touch target. An object outside the view gives a hidden entry and
//   so no element; the keys still reach it. "Reset view" is the container's action, not an element.
// - Moving VoiceOver focus selects nothing; activate, increment, decrement and the named actions go through the
//   controller's `accessibility(_:control:state:tick:)`, which selects.
// - The `SceneInteractionDriving` conformance of `PendulumTimeglassInteraction` (at the end of this file; the Scene
//   module cannot import VisualCoreUI). The driver's `State` is `TimeglassInputState`, the play and the drawn present,
//   which the controller's own `handle`, `command` and `accessibility` already take: they are the witnesses, nothing is
//   forwarded. The quiet rule is the shared default through `TwistSelectionOutput` and `TwistSelectionState`.
//
// What the caller does with the outputs, the pacer and a new level is listed in contracts/interaction.md
// §PendulumTimeglassExperience.
#if os(iOS)
import Foundation
import PendulumTimeglassCore
import PendulumTimeglassScene
import UIKit
import VisualCoreMath
import VisualCoreScenes
import VisualCoreUI

/// The touch, key and accessibility surface of Pendulum Timeglass on the shared `SceneInteractionView`, one level at a
/// time: touches, hardware keys and VoiceOver or Switch Control actions in, the pure interaction's outputs out (see
/// the file header). Its accessibility identifier is "pendulum-timeglass-input".
///
/// Range: main actor only. Cost: O(1) per touch or key plus the interaction's own cost; an accessibility refresh is
/// O(pickables + controls). Deterministic: the same updates, events and commands give the same outputs in the same
/// order.
@MainActor
public final class PendulumTimeglassInputView: SceneInteractionView<PendulumTimeglassInteraction> {
    /// The settings of every interaction this view makes.
    ///
    /// Range: checked settings. Cost: O(1) to read. Deterministic. Main actor.
    public let settings: TimeglassInputSettings

    /// The controller after the last event (the base's `driver`); nil before the first `update`.
    ///
    /// Range: nil or an interaction of the last level. Cost: O(1) to read. Deterministic. Main actor.
    public var interaction: PendulumTimeglassInteraction? { driver }

    /// The level of the last `update`, nil before the first.
    ///
    /// Range: nil or a validated level. Cost: O(1) to read. Deterministic. Main actor.
    public private(set) var level: PendulumTimeglassLevel?

    /// The accessibility frame pickables of the last snapshot and present
    /// (`PendulumTimeglassPicking.elementPickables`), recomputed only when one of them or the level changes (internal;
    /// tests).
    private(set) var framing: [Pickable] = []

    /// An input view whose interactions use `settings`, with the accessibility identifier "pendulum-timeglass-input".
    /// Nothing is delivered before the first `update(level:snapshot:present:play:tick:)`.
    ///
    /// Range: any checked settings. Cost: O(1). Deterministic. Main actor.
    public init(settings: TimeglassInputSettings = .standard) {
        self.settings = settings
        super.init(accessibilityIdentifier: "pendulum-timeglass-input")
    }

    /// Hands over the level, the drawn snapshot and present and the play, and refreshes the accessibility elements. A
    /// level other than the last one starts a new interaction (nothing selected, no scrub, the wanted tick at the
    /// play's focus tick, the authored view framed for the view's aspect; nothing persisted) and forgets every live
    /// touch; the same level keeps the selection, the wanted tick, the camera and a gesture in progress. `tick` is the
    /// tick of the following events; nil uses the play's `tick` (0 before its first action). Events before the first
    /// update are ignored. Delivers no output.
    ///
    /// Range: a snapshot compiled from `level` and a present of it, at the play's schedule or the one still drawn.
    /// Cost: the snapshot comparison, O(vertices) when it or the present changed (new frame pickables), then
    /// O(pickables + controls) for the elements. Deterministic. Main actor.
    public func update(level: PendulumTimeglassLevel, snapshot: TimeglassSceneSnapshot, present: TimeglassPresent,
                       play: PendulumTimeglassPlay, tick: Int? = nil) {
        var newLevel: Bool = false
        if self.level != level || driver == nil {
            replaceDriver(PendulumTimeglassInteraction(level: level, snapshot: snapshot, play: play,
                                                       settings: settings, aspect: framingAspect))
            self.level = level
            newLevel = true
        }
        if newLevel || state?.present != present || self.snapshot != snapshot {
            framing = PendulumTimeglassPicking.elementPickables(snapshot, level: level, present: present)
        }
        let eventTick: Int = tick ?? play.tick ?? 0
        setScene(snapshot: snapshot, state: TimeglassInputState(play: play, present: present), tick: eventTick)
    }

    /// The elements of `PendulumTimeglassInputMap.controls` for the controller's selection and wanted tick, framed by
    /// the objects' own vertices through the shared projection (see the file header); empty before the first `update`.
    ///
    /// Range: at most 4 pendulums and the time. Cost: O(controls + pickables). Deterministic. Main actor.
    public override func elementModel() -> [SceneElement] {
        guard let level, let state, let driver else { return [] }
        let controls: [ObjectControl] = PendulumTimeglassInputMap.controls(
            level: level, play: state.play, selection: driver.selection, wantedTick: driver.wantedTick)
        return projectedElements(controls: controls, framing: framing)
    }

    /// Not supported: the view is made in code only.
    ///
    /// Range: none; always stops the program. Cost: O(1). Deterministic.
    @available(*, unavailable)
    public required init?(coder: NSCoder) {
        fatalError("PendulumTimeglassInputView is made in code only")
    }

    // MARK: Key titles

    /// The discoverability title of `command` (shown in the hardware-keyboard overlay): "Next pendulum", "Previous
    /// pendulum", "Next slot" (+), "Previous slot" (−), "Hold or free chosen slot", "Later" (+), "Earlier" (−), "First
    /// tick", "Last tick", "Clear selection", the action's name of `PendulumTimeglassInputMap.toggleAction(_:)` for a
    /// named slot, and for the five history commands the shared titles ("Undo", "Redo", "Restart level", "Check",
    /// "Reset view"). A move of 0, which no key sends, is "Same slot" or "Same tick".
    ///
    /// Range: any command; one distinct title per command kind, direction and named slot. Cost: O(1). Deterministic.
    /// Any actor.
    public nonisolated static func title(_ command: TimeglassKeyCommand) -> String {
        if let shared: String = PendulumTimeglassInputMap.history.title(of: command) { return shared }
        switch command {
        case .nextPendulum: return "Next pendulum"
        case .previousPendulum: return "Previous pendulum"
        case .moveSlot(let steps):
            if steps == 0 { return "Same slot" }
            return steps > 0 ? "Next slot" : "Previous slot"
        case .toggleChosen: return "Hold or free chosen slot"
        case .toggleSlot(let slot): return PendulumTimeglassInputMap.toggleAction(slot)
        case .moveTick(let steps):
            if steps == 0 { return "Same tick" }
            return steps > 0 ? "Later" : "Earlier"
        case .firstTick: return "First tick"
        case .lastTick: return "Last tick"
        case .clearSelection: return "Clear selection"
        case .undo: return SceneHistoryCommand.undo.title
        case .redo: return SceneHistoryCommand.redo.title
        case .restart: return SceneHistoryCommand.restart.title
        case .check: return SceneHistoryCommand.check.title
        case .resetView: return SceneHistoryCommand.resetViewTitle
        }
    }
}

/// Pendulum Timeglass's interaction as the driver of `SceneInteractionView`: `orbit`, `camera`, `time(now:)`,
/// `cancel()`, `reframe(viewport:)`, `handle`, `command` and `accessibility` are the controller's own; this adds the
/// key table, its titles and the reset command. Not bound to an actor; the view calls it on the main actor.
extension PendulumTimeglassInteraction: SceneInteractionDriving {
    /// The command "Reset view" on the container sends: `.resetView`.
    ///
    /// Range: fixed. Cost: O(1). Deterministic. Any actor.
    public static var resetViewCommand: TimeglassKeyCommand { .resetView }

    /// The hardware-key table: `PendulumTimeglassInputMap.bindings`.
    ///
    /// Range: 15 fixed rows. Cost: O(1). Deterministic. Any actor.
    public static var keyBindings: [SceneKeyBinding<TimeglassKeyCommand>] { PendulumTimeglassInputMap.bindings }

    /// The discoverability title of `command`: `PendulumTimeglassInputView.title(_:)`.
    ///
    /// Range: any command. Cost: O(1). Deterministic. Any actor.
    public static func keyTitle(_ command: TimeglassKeyCommand) -> String {
        PendulumTimeglassInputView.title(command)
    }
}

/// `TimeglassInteractionOutput` under the shared quiet rule: its stored `actions`, `cameraChanged`, `feedback`,
/// `selection` and `pending` are the witnesses.
///
/// Range: any output. Cost: none added. Deterministic.
extension TimeglassInteractionOutput: TwistSelectionOutput {}

/// `PendulumTimeglassInteraction`'s `selection` and `pending` for the shared quiet rule, so `isQuiet(_:before:)` is
/// `SceneInteractionDriving`'s default.
///
/// Range: any interaction. Cost: none added. Deterministic.
extension PendulumTimeglassInteraction: TwistSelectionState {}
#endif
