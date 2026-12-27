// TimeLockLabyrinthInputView — feature R03-G20-06 T-R03G2006-031 (agent H) (US1 … US4; FR-R03G2006-001, 009, 010;
// data-model.md §Pick ids, §Life of one frame; contract
// specs/r03-g20-06-touch-and-spatial-interaction/contracts/interaction.md §TimeLockLabyrinthExperience). The UIKit
// bridge of the pure `TimeLockLabyrinthInteraction`: it holds no rules, reads no clock, draws nothing and owns no GL
// object. Its body — touches as `PointerEvent`s with `UITouch.timestamp`, the hardware keys, the accessibility actions,
// the quiet `time(now:)` filter, the gesture cancel on leaving the window or the app resigning active, the re-framing
// on layout, the element refresh and "Reset view" — is `SceneInteractionView`'s (VisualCoreUI), shared with the
// earlier round-three games; this file supplies only what is Time-Lock Labyrinth's:
//
// - `update(level:scene:present:play:tick:)`: a level other than the last one gets a new driver (`replaceDriver(_:)`:
//   nothing selected, no scrub, the wanted tick at the focus tick of the play's patterns, the authored view framed for
//   the view's aspect; nothing persisted), the frame pickables are computed anew when a snapshot or the present changed
//   (or the level is new), then `setScene` stores the scene, the play with the present and the tick of the following
//   events (`tick`, or the play's `tick`, or 0 before the first action) and refreshes the elements. Scene and present
//   are the drawn ones; the play may be newer, because only the drawing waits.
// - The element model: one element per entry of `TimeLockLabyrinthInputMap.controls` (gate k with id k, then the time
//   with id 16), read with the controller's own selection and wanted tick and framed by the shared projection
//   (`projectedElements(controls:framing:)`) of `TimeLockLabyrinthPicking.elementPickables` through the driver's camera
//   at the view's size, grown to the touch target. An object outside the view gives a hidden entry and so no element;
//   the keys still reach it. "Reset view" is the container's action, no element.
// - Moving VoiceOver focus selects nothing; activate, increment, decrement and the named actions go through the
//   controller's `accessibility(_:control:state:tick:)`.
// - The `SceneInteractionDriving` conformance of `TimeLockLabyrinthInteraction` (at the end of this file; the Scene
//   module cannot import VisualCoreUI). The driver's `Snapshot` is `LabyrinthDrawnScene`, its `State`
//   `LabyrinthInputState`: the controller's own `handle`, `command` and `accessibility` are the witnesses, nothing is
//   forwarded. The quiet rule is the shared default through `TwistSelectionOutput` and `TwistSelectionState`.
//
// What the caller does with the outputs, the pacer and a new level is listed in the contract,
// §TimeLockLabyrinthExperience.
#if os(iOS)
import Foundation
import TimeLockLabyrinthCore
import TimeLockLabyrinthScene
import UIKit
import VisualCoreMath
import VisualCoreScenes
import VisualCoreUI

/// The touch, key and accessibility surface of Time-Lock Labyrinth on the shared `SceneInteractionView`, one level at a
/// time: touches, hardware keys and VoiceOver or Switch Control actions in, the pure interaction's outputs out (see the
/// file header). Its accessibility identifier is "time-lock-labyrinth-input".
///
/// Range: main actor only. Cost: O(1) per touch or key plus the interaction's own cost; an accessibility refresh is
/// O(pickables + controls). Deterministic: the same updates, events and commands give the same outputs in the same
/// order.
@MainActor
public final class TimeLockLabyrinthInputView: SceneInteractionView<TimeLockLabyrinthInteraction> {
    /// The settings of every interaction this view makes.
    ///
    /// Range: checked settings. Cost: O(1) to read. Deterministic. Main actor.
    public let settings: LabyrinthInputSettings

    /// The controller after the last event (the base's `driver`); nil before the first `update`.
    ///
    /// Range: nil or an interaction of the last level. Cost: O(1) to read. Deterministic. Main actor.
    public var interaction: TimeLockLabyrinthInteraction? { driver }

    /// The level of the last `update`, nil before the first.
    ///
    /// Range: nil or a validated level. Cost: O(1) to read. Deterministic. Main actor.
    public private(set) var level: TimeLockLabyrinthLevel?

    /// The accessibility frame pickables of the last scene and present (`TimeLockLabyrinthPicking.elementPickables`),
    /// computed anew only when one of them or the level changes (internal; tests).
    private(set) var framing: [Pickable] = []

    /// The parts of the last lower snapshot that never move; kept so that a frame of a step cuts no dial again.
    private var resting: [Pickable] = []

    /// An input view whose interactions use `settings`, with the accessibility identifier "time-lock-labyrinth-input".
    /// Nothing is delivered before the first `update(level:scene:present:play:tick:)`.
    ///
    /// Range: any checked settings. Cost: O(1). Deterministic. Main actor.
    public init(settings: LabyrinthInputSettings = .standard) {
        self.settings = settings
        super.init(accessibilityIdentifier: "time-lock-labyrinth-input")
    }

    /// Hands over the level, the drawn scene, the present and the play, and refreshes the accessibility elements. A
    /// level other than the last one starts a new interaction (nothing selected, no scrub, the wanted tick at the focus
    /// tick of the play's patterns, the authored view framed for the view's aspect; nothing persisted) and forgets
    /// every live touch; the same level keeps the selection, the wanted tick, the camera and a gesture in progress.
    /// `tick` is the tick of the following events; nil uses the play's `tick` (0 before its first action). Events
    /// before the first update are ignored. Delivers no output.
    ///
    /// Range: snapshots compiled from `level` and a present of them, with the play's patterns or the ones still drawn.
    /// Cost: the snapshot comparison, O(vertices) when a snapshot changed, O(triangles) for the frames when it or the
    /// present changed, then O(pickables + controls) for the elements. Deterministic. Main actor.
    public func update(level: TimeLockLabyrinthLevel, scene: LabyrinthDrawnScene, present: LabyrinthPresent,
                       play: TimeLockLabyrinthPlay, tick: Int? = nil) {
        var isNewLevel: Bool = false
        if self.level != level || driver == nil {
            replaceDriver(TimeLockLabyrinthInteraction(level: level, snapshot: scene.lower, play: play,
                                                       settings: settings, aspect: framingAspect))
            self.level = level
            isNewLevel = true
        }
        let isNewLower: Bool = isNewLevel || snapshot?.lower != scene.lower
        if isNewLower { resting = TimeLockLabyrinthPicking.restingPickables(scene.lower, level: level) }
        if isNewLower || snapshot?.upper != scene.upper || state?.present != present {
            framing = Self.framing(resting: resting, scene: scene, present: present, level: level)
        }
        setScene(snapshot: scene, state: LabyrinthInputState(play: play, present: present),
                 tick: tick ?? play.tick ?? 0)
    }

    /// The frame pickables of `scene` at `present`: the parts where the drawing shows them. Only the hold of the doors
    /// depends on the look, so the standard look of the snapshot's tier is taken, as the controller's picks take it.
    ///
    /// Range: at most 6 gates and the time. Cost: O(triangles). Deterministic. Main actor.
    private static func framing(resting: [Pickable], scene: LabyrinthDrawnScene, present: LabyrinthPresent,
                                level: TimeLockLabyrinthLevel) -> [Pickable] {
        let looks: [LabyrinthLook] = LabyrinthLookTable.standard.looks
        let look: LabyrinthLook = looks[min(max(scene.lower.tier, 0), looks.count - 1)]
        let states: LabyrinthStateUniforms = LabyrinthStateUniforms(lower: scene.lower, upper: scene.upper,
                                                                    level: level, present: present, look: look)
        let pickables: [Pickable] = TimeLockLabyrinthPicking.pickables(resting: resting, snapshot: scene.lower,
                                                                       upper: scene.upper, level: level,
                                                                       states: states)
        return TimeLockLabyrinthPicking.elementPickables(pickables, level: level)
    }

    /// The elements of `TimeLockLabyrinthInputMap.controls` for the controller's selection and wanted tick, framed by
    /// the objects' own vertices through the shared projection (see the file header); empty before the first `update`.
    ///
    /// Range: at most 6 gates and the time. Cost: O(controls + pickables). Deterministic. Main actor.
    public override func elementModel() -> [SceneElement] {
        guard let level, let state, let driver else { return [] }
        let controls: [ObjectControl] = TimeLockLabyrinthInputMap.controls(
            level: level, play: state.play, selection: driver.selection, wantedTick: driver.wantedTick)
        return projectedElements(controls: controls, framing: framing)
    }

    /// Not supported: the view is made in code only.
    ///
    /// Range: none; always stops the program. Cost: O(1). Deterministic.
    @available(*, unavailable)
    public required init?(coder: NSCoder) {
        fatalError("TimeLockLabyrinthInputView is made in code only")
    }

    // MARK: Key titles

    /// The discoverability title of `command` (shown in the hardware-keyboard overlay): "Next gate", "Previous gate",
    /// "Next slot" (+), "Previous slot" (−), "Open or close chosen slot", "Later" (+), "Earlier" (−), "First tick",
    /// "Last tick", "Clear selection", the action's name of `TimeLockLabyrinthInputMap.toggleAction(_:)` for a named
    /// slot, and for the five history commands the shared titles ("Undo", "Redo", "Restart level", "Check", "Reset
    /// view"). A move of 0, which no key sends, is "Same slot" or "Same tick".
    ///
    /// Range: any command; one distinct title per command kind, direction and named slot. Cost: O(1). Deterministic.
    /// Any actor.
    public nonisolated static func title(_ command: LabyrinthKeyCommand) -> String {
        if let shared: String = TimeLockLabyrinthInputMap.history.title(of: command) { return shared }
        switch command {
        case .nextGate: return "Next gate"
        case .previousGate: return "Previous gate"
        case .moveSlot(let steps):
            if steps == 0 { return "Same slot" }
            return steps > 0 ? "Next slot" : "Previous slot"
        case .toggleChosen: return "Open or close chosen slot"
        case .toggleSlot(let slot): return TimeLockLabyrinthInputMap.toggleAction(slot)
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

/// Time-Lock Labyrinth's interaction as the driver of `SceneInteractionView`: `orbit`, `camera`, `time(now:)`,
/// `cancel()`, `reframe(viewport:)`, `handle`, `command` and `accessibility` are the controller's own; this adds the
/// key table, its titles and the reset command. Not bound to an actor; the view calls it on the main actor.
extension TimeLockLabyrinthInteraction: SceneInteractionDriving {
    /// The command "Reset view" on the container sends: `.resetView`.
    ///
    /// Range: fixed. Cost: O(1). Deterministic. Any actor.
    public static var resetViewCommand: LabyrinthKeyCommand { .resetView }

    /// The hardware-key table: `TimeLockLabyrinthInputMap.bindings`.
    ///
    /// Range: 15 fixed rows. Cost: O(1). Deterministic. Any actor.
    public static var keyBindings: [SceneKeyBinding<LabyrinthKeyCommand>] { TimeLockLabyrinthInputMap.bindings }

    /// The discoverability title of `command`: `TimeLockLabyrinthInputView.title(_:)`.
    ///
    /// Range: any command. Cost: O(1). Deterministic. Any actor.
    public static func keyTitle(_ command: LabyrinthKeyCommand) -> String { TimeLockLabyrinthInputView.title(command) }
}

/// `LabyrinthInteractionOutput` under the shared quiet rule: its stored `actions`, `cameraChanged`, `feedback`,
/// `selection` and `pending` are the witnesses.
///
/// Range: any output. Cost: none added. Deterministic.
extension LabyrinthInteractionOutput: TwistSelectionOutput {}

/// `TimeLockLabyrinthInteraction`'s `selection` and `pending` for the shared quiet rule, so `isQuiet(_:before:)` is
/// `SceneInteractionDriving`'s default.
///
/// Range: any interaction. Cost: none added. Deterministic.
extension TimeLockLabyrinthInteraction: TwistSelectionState {}
#endif
