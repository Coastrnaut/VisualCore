// PhotonOrchardInputView — feature R03-G17-06 T-R03G1706-043 (agent G) (spec US4; FR-R03G1706-007, 008;
// data-model.md §Accessibility elements; contracts/interaction.md §Input view). The UIKit bridge of the pure
// `PhotonOrchardInteraction`: it holds no rules, draws nothing and owns no GL object. Its body — touches as
// `PointerEvent`s with `UITouch.timestamp`, the hardware keys, the accessibility actions, the quiet `time(now:)`
// filter, the gesture cancel on leaving the window or the app resigning active, the re-framing on layout, the element
// refresh and "Reset view" — is `SceneInteractionView`'s (VisualCoreUI), shared with the earlier round-three games;
// this file supplies only what is Photon Orchard's:
//
// - `update(level:snapshot:play:tick:)`: a level other than the last one gets a new driver (`replaceDriver(_:)`:
//   nothing selected, nothing pending, the authored view framed for the view's aspect; nothing persisted), the frame
//   pickables are recomputed when the snapshot changed (or the level is new), then `setScene` stores the snapshot, the
//   play and the tick of the following events (`tick`, or the play's `tick`, or 0 before the first action, so no event
//   is refused as stale) and refreshes the elements. The snapshot is the drawn one; the play may be newer.
// - The element model: one element per entry of `PhotonOrchardInputMap.controls(level:play:)` (prisms 100 + k, fruits
//   200 + i, lanterns 300 + e, each with the custom actions Undo, Redo, Restart and Check), framed by the shared
//   projection (`projectedElements(controls:framing:)`) of `PhotonOrchardPicking.elementPickables(_:level:)` through
//   the driver's camera at the view's size and grown to the touch target. A control whose pickable is outside the view
//   gives a hidden element. The shared "Reset view" is the container's.
// - The focus rule of the earlier twist games: moving VoiceOver focus selects nothing; activate, increment and
//   decrement go through the controller's `accessibility(_:control:play:tick:)`, which selects.
// - The `SceneInteractionDriving` conformance of `PhotonOrchardInteraction` (at the end of this file; the Scene module
//   cannot import VisualCoreUI). The driver's `State` is `PhotonOrchardPlay`; the three witnesses forward to the
//   controller's own `handle`, `command` and `accessibility`. The quiet rule is the shared default through
//   `TwistSelectionOutput` and `TwistSelectionState`; `orbit`, `camera`, `time(now:)`, `cancel()` and
//   `reframe(viewport:)` are the controller's.
//
// What the caller does with the outputs, the pacer and the drawing is listed in contracts/interaction.md §What the
// caller does.
#if os(iOS)
import Foundation
import PhotonOrchardCore
import PhotonOrchardScene
import UIKit
import VisualCoreMath
import VisualCoreScenes
import VisualCoreUI

/// The touch, key and accessibility surface of Photon Orchard on the shared `SceneInteractionView`: touches, hardware
/// keys and VoiceOver or Switch Control actions in, the pure interaction's outputs out (see the file header).
///
/// Range: main actor only. Cost: O(1) per touch or key plus the interaction's own cost; an accessibility refresh is
/// O(pickables + controls). Deterministic: the same updates, events and commands give the same outputs in the same
/// order.
@MainActor
public final class PhotonOrchardInputView: SceneInteractionView<PhotonOrchardInteraction> {
    /// The input settings every interaction of this view is made with (step travel, touch radius, highlight gain).
    ///
    /// Range: validated settings. Cost: O(1) to read. Deterministic. Main actor.
    public let settings: OrchardInputSettings

    /// The pure interaction after the last event (the base's `driver`); nil before the first `update`.
    ///
    /// Range: nil or an interaction of the last level. Cost: O(1) to read. Deterministic. Main actor.
    public var interaction: PhotonOrchardInteraction? { driver }

    /// The level of the last `update`, nil before the first.
    ///
    /// Range: nil or a validated level. Cost: O(1) to read. Deterministic. Main actor.
    public private(set) var level: PhotonOrchardLevel?

    /// The play of the last `update` (the base's `state`), nil before the first.
    ///
    /// Range: nil or a play of the last level. Cost: O(1) to read. Deterministic. Main actor.
    public var play: PhotonOrchardPlay? { state }

    /// The accessibility frame pickables of the last snapshot (`PhotonOrchardPicking.elementPickables`), recomputed
    /// only when the snapshot or the level changes (internal; tests).
    private(set) var framing: [Pickable] = []

    /// An input view whose interactions use `settings`, with the accessibility identifier "photon-orchard-input".
    /// Nothing is delivered before the first `update(level:snapshot:play:tick:)`.
    ///
    /// Range: any validated settings. Cost: O(1). Deterministic. Main actor.
    public init(settings: OrchardInputSettings = .standard) {
        self.settings = settings
        super.init(accessibilityIdentifier: "photon-orchard-input")
    }

    /// Shows a level, the snapshot that is drawn and the current play, and refreshes the accessibility elements. A
    /// level other than the last one starts a new interaction (nothing selected or pending, the authored view framed
    /// for the view's aspect; nothing persisted) and forgets every live touch; the same level keeps the selection, the
    /// camera and a gesture in progress. `tick` is the tick of the following events; nil uses the play's `tick` (0
    /// before its first action). Events before the first update are ignored. Delivers no output.
    ///
    /// Range: a snapshot compiled from `level`, at `play`'s setting, a previewed one or the one still drawn. Cost: the
    /// snapshot comparison, O(vertices) when it changed (new frame pickables), then O(pickables + controls) for the
    /// elements. Deterministic. Main actor.
    public func update(level: PhotonOrchardLevel, snapshot: PhotonSceneSnapshot, play: PhotonOrchardPlay,
                       tick: Int? = nil) {
        var newLevel: Bool = false
        if self.level != level || driver == nil {
            replaceDriver(PhotonOrchardInteraction(level: level, snapshot: snapshot, settings: settings,
                                                   aspect: framingAspect))
            self.level = level
            newLevel = true
        }
        if newLevel || self.snapshot != snapshot {
            framing = PhotonOrchardPicking.elementPickables(snapshot, level: level)
        }
        let eventTick: Int = tick ?? play.tick ?? 0
        setScene(snapshot: snapshot, state: play, tick: eventTick)
    }

    /// The elements of `PhotonOrchardInputMap.controls(level:play:)`, framed by the objects' own vertices through the
    /// shared projection (see the file header); empty before the first `update`.
    ///
    /// Range: at most 8 prisms, 6 fruits and 4 lanterns. Cost: O(controls + pickables). Deterministic. Main actor.
    public override func elementModel() -> [SceneElement] {
        guard let level, let play else { return [] }
        let controls: [ObjectControl] = PhotonOrchardInputMap.controls(level: level, play: play)
        return projectedElements(controls: controls, framing: framing)
    }

    /// Not supported: the view is made in code only.
    ///
    /// Range: none; always stops the program. Cost: O(1). Deterministic.
    @available(*, unavailable)
    public required init?(coder: NSCoder) {
        fatalError("PhotonOrchardInputView is made in code only")
    }

    // MARK: Key titles

    /// The discoverability title of `command` (shown in the hardware-keyboard overlay): "Next prism", "Previous
    /// prism", "Next fruit", "Previous fruit", "Next lantern", "Previous lantern", "Turn prism forward" (+1), "Turn
    /// prism back" (−1; a direction of 0, which no key sends, "Turn prism"), "Clear selection", and for the five
    /// history commands the shared titles ("Undo", "Redo", "Restart level", "Check", "Reset view").
    ///
    /// Range: any command; one distinct title per command kind and turn direction. Cost: O(1). Deterministic. Any
    /// actor.
    public nonisolated static func title(_ command: OrchardKeyCommand) -> String {
        if let shared: String = PhotonOrchardInputMap.history.title(of: command) { return shared }
        switch command {
        case .nextPrism: return "Next prism"
        case .previousPrism: return "Previous prism"
        case .nextFruit: return "Next fruit"
        case .previousFruit: return "Previous fruit"
        case .nextLantern: return "Next lantern"
        case .previousLantern: return "Previous lantern"
        case .turn(let direction):
            if direction > 0 { return "Turn prism forward" }
            if direction < 0 { return "Turn prism back" }
            return "Turn prism"
        case .clearSelection: return "Clear selection"
        case .undo: return SceneHistoryCommand.undo.title
        case .redo: return SceneHistoryCommand.redo.title
        case .restart: return SceneHistoryCommand.restart.title
        case .check: return SceneHistoryCommand.check.title
        case .resetView: return SceneHistoryCommand.resetViewTitle
        }
    }
}

/// Photon Orchard's interaction as the driver of `SceneInteractionView`: `orbit`, `camera`, `time(now:)`, `cancel()`
/// and `reframe(viewport:)` are the controller's own; this forwards the pointer, key and accessibility paths with the
/// play as the state, and adds the key table, its titles and the reset command. Not bound to an actor; the view calls
/// it on the main actor.
extension PhotonOrchardInteraction: SceneInteractionDriving {
    /// The command "Reset view" on the container sends: `.resetView`.
    ///
    /// Range: fixed. Cost: O(1). Deterministic. Any actor.
    public static var resetViewCommand: OrchardKeyCommand { .resetView }

    /// The hardware-key table: `PhotonOrchardInputMap.bindings`.
    ///
    /// Range: 14 fixed rows. Cost: O(1). Deterministic. Any actor.
    public static var keyBindings: [SceneKeyBinding<OrchardKeyCommand>] { PhotonOrchardInputMap.bindings }

    /// The discoverability title of `command`: `PhotonOrchardInputView.title(_:)`.
    ///
    /// Range: any command. Cost: O(1). Deterministic. Any actor.
    public static func keyTitle(_ command: OrchardKeyCommand) -> String {
        PhotonOrchardInputView.title(command)
    }

    /// One pointer event: the controller's `handle(_:viewport:snapshot:play:tick:)` with `state` as the play.
    ///
    /// Range: any event. Cost: the controller's. Deterministic. Any actor.
    public mutating func handle(_ event: PointerEvent, viewport: Vec2, snapshot: PhotonSceneSnapshot,
                                state: PhotonOrchardPlay, tick: Int) -> OrchardInteractionOutput {
        handle(event, viewport: viewport, snapshot: snapshot, play: state, tick: tick)
    }

    /// One key command: the controller's `command(_:play:tick:)` with `state` as the play.
    ///
    /// Range: any command. Cost: the controller's. Deterministic. Any actor.
    public mutating func command(_ command: OrchardKeyCommand, state: PhotonOrchardPlay,
                                 tick: Int) -> OrchardInteractionOutput {
        self.command(command, play: state, tick: tick)
    }

    /// One accessibility action of control `id`: the controller's `accessibility(_:control:play:tick:)` with `state`
    /// as the play.
    ///
    /// Range: any action and id. Cost: the controller's. Deterministic. Any actor.
    public mutating func accessibility(_ action: ControlAction, control id: Int, state: PhotonOrchardPlay,
                                       tick: Int) -> OrchardInteractionOutput {
        accessibility(action, control: id, play: state, tick: tick)
    }
}

/// `OrchardInteractionOutput` under the shared quiet rule: its stored `actions`, `cameraChanged`, `feedback`,
/// `selection` and `pending` are the witnesses.
///
/// Range: any output. Cost: none added. Deterministic.
extension OrchardInteractionOutput: TwistSelectionOutput {}

/// `PhotonOrchardInteraction`'s `selection` and `pending` for the shared quiet rule, so `isQuiet(_:before:)` is
/// `SceneInteractionDriving`'s default.
///
/// Range: any interaction. Cost: none added. Deterministic.
extension PhotonOrchardInteraction: TwistSelectionState {}
#endif
