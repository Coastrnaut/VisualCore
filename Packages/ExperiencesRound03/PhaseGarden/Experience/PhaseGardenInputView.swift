// PhaseGardenInputView — feature R03-G21-06 T-R03G2106-030 (agent H) (US1 … US5; FR-R03G2106-001, 009, 010;
// contracts/interaction.md §PhaseGardenExperience). The UIKit bridge of the pure `PhaseGardenInteraction`: it holds no
// rules, reads no clock, draws nothing and owns no GL object. Its body — touches as `PointerEvent`s with
// `UITouch.timestamp`, the hardware keys, the accessibility actions, the quiet `time(now:)` filter, the gesture cancel
// on leaving the window or the app resigning active, the re-framing on layout, the element refresh and "Reset view" —
// is `SceneInteractionView`'s (VisualCoreUI), shared with the earlier round-three games; this file supplies only what
// is Phase Garden's:
//
// - `update(level:snapshot:upper:present:play:tick:)`: a level other than the last one gets a new driver
//   (`replaceDriver(_:)`: nothing selected, no scrub, the wanted tick at the focus tick of the play's loop, the
//   authored view framed for the view's aspect; nothing persisted), the frame pickables are recomputed when a snapshot
//   or the present changed (or the level is new), then `setScene` stores the snapshot, the play with the drawn present
//   and upper snapshot, and the tick of the following events (`tick`, or the play's `tick`, or 0 before the first
//   action) and refreshes the elements. Snapshots and present are the drawn ones; the play may be newer, because only
//   the drawing waits.
// - The element model: one element per entry of `PhaseGardenInputMap.controls` (flower k at k, then "Wind loop" and
//   "Time"), read with the controller's own selection and wanted tick and framed by the shared projection
//   (`projectedElements(controls:framing:)`) of `PhaseGardenPicking.elementPickables` through the driver's camera at
//   the view's size, grown to the touch target. An object outside the view gives a hidden entry and so no element; keys
//   and rows still reach it. "Reset view" is the container's action, not an element.
// - Moving VoiceOver focus selects nothing; activate, increment, decrement and the named actions go through the
//   controller's `accessibility(_:control:state:tick:)`.
// - The `SceneInteractionDriving` conformance of `PhaseGardenInteraction` (at the end of this file; the Scene module
//   cannot import VisualCoreUI). The driver's `State` is `BloomInputState`, which the controller's own `handle`,
//   `command` and `accessibility` already take: they are the witnesses, nothing is forwarded. The quiet rule is the
//   shared default through `TwistSelectionOutput` and `TwistSelectionState`.
//
// What the caller does with the outputs, the pacer and a new level is listed in contracts/interaction.md
// §PhaseGardenExperience.
#if os(iOS)
import Foundation
import PhaseGardenCore
import PhaseGardenScene
import UIKit
import VisualCoreMath
import VisualCoreScenes
import VisualCoreUI

/// The touch, key and accessibility surface of Phase Garden on the shared `SceneInteractionView`, one level at a time:
/// touches, hardware keys and VoiceOver or Switch Control actions in, the pure interaction's outputs out (see the file
/// header). Its accessibility identifier is "phase-garden-input".
///
/// Range: main actor only. Cost: O(1) per touch or key plus the interaction's own cost; an accessibility refresh is
/// O(pickables + controls). Deterministic: the same updates, events and commands give the same outputs in the same
/// order.
@MainActor
public final class PhaseGardenInputView: SceneInteractionView<PhaseGardenInteraction> {
    /// The settings of every interaction this view makes.
    ///
    /// Range: checked settings. Cost: O(1) to read. Deterministic. Main actor.
    public let settings: BloomInputSettings

    /// The controller after the last event (the base's `driver`); nil before the first `update`.
    ///
    /// Range: nil or an interaction of the last level. Cost: O(1) to read. Deterministic. Main actor.
    public var interaction: PhaseGardenInteraction? { driver }

    /// The level of the last `update`, nil before the first.
    ///
    /// Range: nil or a validated level. Cost: O(1) to read. Deterministic. Main actor.
    public private(set) var level: PhaseGardenLevel?

    /// The accessibility frame pickables of the last snapshots and present (`PhaseGardenPicking.elementPickables`),
    /// recomputed only when one of them or the level changes (internal; tests).
    private(set) var framing: [Pickable] = []

    /// An input view whose interactions use `settings`, with the accessibility identifier "phase-garden-input".
    /// Nothing is delivered before the first `update(level:snapshot:upper:present:play:tick:)`.
    ///
    /// Range: any checked settings. Cost: O(1). Deterministic. Main actor.
    public init(settings: BloomInputSettings = .standard) {
        self.settings = settings
        super.init(accessibilityIdentifier: "phase-garden-input")
    }

    /// Hands over the level, the drawn snapshots and present and the play, and refreshes the accessibility elements.
    /// `snapshot` is the scene at rest or before the running step, `upper` the one after it, nil at rest. A level other
    /// than the last one starts a new interaction (nothing selected, no scrub, the wanted tick at the focus tick of the
    /// play's loop, the authored view framed for the view's aspect; nothing persisted) and forgets every live touch;
    /// the same level keeps the selection, the wanted tick, the camera and a gesture in progress. `tick` is the tick of
    /// the following events; nil uses the play's `tick` (0 before its first action). Events before the first update are
    /// ignored. Delivers no output.
    ///
    /// Range: snapshots compiled from `level` and a present of them, with the play's loop or the one still drawn. Cost:
    /// the snapshot comparison, O(vertices) when it or the present changed (new frame pickables), then
    /// O(pickables + controls) for the elements. Deterministic. Main actor.
    public func update(level: PhaseGardenLevel, snapshot: BloomSceneSnapshot, upper: BloomSceneSnapshot?,
                       present: BloomPresent, play: PhaseGardenPlay, tick: Int? = nil) {
        let drawn: BloomInputState = BloomInputState(play: play, present: present, upper: upper)
        var isNewLevel: Bool = false
        if self.level != level || driver == nil {
            replaceDriver(PhaseGardenInteraction(level: level, snapshot: snapshot, play: play, settings: settings,
                                                 aspect: framingAspect))
            self.level = level
            isNewLevel = true
        }
        if isNewLevel || state?.present != present || self.snapshot != snapshot || state?.upper != upper {
            framing = PhaseGardenPicking.elementPickables(snapshot, level: level, state: drawn)
        }
        setScene(snapshot: snapshot, state: drawn, tick: tick ?? play.tick ?? 0)
    }

    /// The elements of `PhaseGardenInputMap.controls` for the controller's selection and wanted tick, framed by the
    /// objects' own vertices through the shared projection (see the file header); empty before the first `update`.
    ///
    /// Range: at most 4 flowers, the loop and the time. Cost: O(controls + pickables). Deterministic. Main actor.
    public override func elementModel() -> [SceneElement] {
        guard let level, let state, let driver else { return [] }
        let controls: [ObjectControl] = PhaseGardenInputMap.controls(
            level: level, play: state.play, selection: driver.selection, wantedTick: driver.wantedTick)
        return projectedElements(controls: controls, framing: framing)
    }

    /// Not supported: the view is made in code only.
    ///
    /// Range: none; always stops the program. Cost: O(1). Deterministic.
    @available(*, unavailable)
    public required init?(coder: NSCoder) {
        fatalError("PhaseGardenInputView is made in code only")
    }

    // MARK: Key titles

    /// The discoverability title of `command` (shown in the hardware-keyboard overlay): "Next slot", "Previous slot",
    /// "Select slot s", "Next flower", "Previous flower", "Next wind" (+), "Previous wind" (−), "Set chosen wind",
    /// "Later" (+), "Earlier" (−), "First tick", "Last tick", "Clear selection", the action's name of
    /// `PhaseGardenInputMap.windAction(_:)` for a named wind, and for the five history commands the shared titles
    /// ("Undo", "Redo", "Restart level", "Check", "Reset view"). A move of 0, which no key sends, is "Same wind" or
    /// "Same tick".
    ///
    /// Range: any command; one distinct title per command kind, direction, named slot and named wind. Cost: O(1).
    /// Deterministic. Any actor.
    public nonisolated static func title(_ command: BloomKeyCommand) -> String {
        if let shared: String = PhaseGardenInputMap.history.title(of: command) { return shared }
        switch command {
        case .selectSlot(let slot): return "Select slot \(slot)"
        case .nextSlot: return "Next slot"
        case .previousSlot: return "Previous slot"
        case .nextFlower: return "Next flower"
        case .previousFlower: return "Previous flower"
        case .moveWind(let steps):
            if steps == 0 { return "Same wind" }
            return steps > 0 ? "Next wind" : "Previous wind"
        case .setChosen: return "Set chosen wind"
        case .setWind(let wind): return PhaseGardenInputMap.windAction(wind)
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

/// Phase Garden's interaction as the driver of `SceneInteractionView`: `orbit`, `camera`, `time(now:)`, `cancel()`,
/// `reframe(viewport:)`, `handle`, `command` and `accessibility` are the controller's own; this adds the key table, its
/// titles and the reset command. Not bound to an actor; the view calls it on the main actor.
extension PhaseGardenInteraction: SceneInteractionDriving {
    /// The command "Reset view" on the container sends: `.resetView`.
    ///
    /// Range: fixed. Cost: O(1). Deterministic. Any actor.
    public static var resetViewCommand: BloomKeyCommand { .resetView }

    /// The hardware-key table: `PhaseGardenInputMap.bindings`.
    ///
    /// Range: 17 fixed rows. Cost: O(1). Deterministic. Any actor.
    public static var keyBindings: [SceneKeyBinding<BloomKeyCommand>] { PhaseGardenInputMap.bindings }

    /// The discoverability title of `command`: `PhaseGardenInputView.title(_:)`.
    ///
    /// Range: any command. Cost: O(1). Deterministic. Any actor.
    public static func keyTitle(_ command: BloomKeyCommand) -> String { PhaseGardenInputView.title(command) }
}

/// `BloomInteractionOutput` under the shared quiet rule: its stored `actions`, `cameraChanged`, `feedback`, `selection`
/// and `pending` are the witnesses.
///
/// Range: any output. Cost: none added. Deterministic.
extension BloomInteractionOutput: TwistSelectionOutput {}

/// `PhaseGardenInteraction`'s `selection` and `pending` for the shared quiet rule, so `isQuiet(_:before:)` is
/// `SceneInteractionDriving`'s default.
///
/// Range: any interaction. Cost: none added. Deterministic.
extension PhaseGardenInteraction: TwistSelectionState {}
#endif
