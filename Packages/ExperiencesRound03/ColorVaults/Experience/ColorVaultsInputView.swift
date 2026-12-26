// ColorVaultsInputView — feature R03-G16-06 T-R03G1606-030 (agent E) (spec US4; FR-R03G1606-007, 008; research D2,
// D7, D8; data-model.md §Accessibility elements; contracts/interaction.md, section "ColorVaultsExperience (iOS)").
// The UIKit bridge of the pure `ColorVaultsInteraction`: it holds no rules and draws nothing. Its body — touches as
// `PointerEvent`s with `UITouch.timestamp`, the hardware keys, the accessibility actions, the quiet `time(now:)`
// filter, the gesture cancel on leaving the window or the app resigning active, the re-framing on layout, the element
// refresh and "Reset view" — is `SceneInteractionView`'s (VisualCoreUI), shared with the earlier round-three games;
// this file supplies only what is Color Vaults':
//
// - `update(level:snapshot:play:tick:)`: a level other than the last one gets a new driver (`replaceDriver(_:)`:
//   nothing selected, nothing pending, the authored view framed for the view's aspect; nothing persisted), the frame
//   pickables are recomputed when the snapshot changed (or the level is new), then `setScene` stores the snapshot, the
//   play and the tick of the following events (`tick`, or the play's `tick`, or 0 before the first action, so no event
//   is refused as stale) and refreshes the elements.
// - The element model (data-model.md §Accessibility elements): one element per entry of
//   `ColorVaultsInputMap.controls(level:play:)` (per gate an adjustable element 200 + k — pinned gates too, so an
//   adjustment can answer with its cue and text —, per room a static element 100 + c; each with the custom actions
//   Undo, Redo, Restart and Check), framed by the shared projection (`projectedElements(controls:framing:)`) of
//   `ColorVaultsPicking.elementPickables(_:level:)` through the driver's camera at the view's size, each grown to the
//   HUD touch target for the text size. A control whose pickable is hidden gives a hidden element. Element ids are the
//   pickable ids; the shared "Reset view" is the container's.
// - The focus rule, as the earlier twist games': moving VoiceOver focus selects nothing (activate, increment and
//   decrement go through the controller's `accessibility(_:control:play:tick:)`, which selects), so the default
//   `accessibilityFocus(id:)` is kept.
// - The `SceneInteractionDriving` conformance of `ColorVaultsInteraction` (at the end of this file; the Scene module
//   cannot import VisualCoreUI). Every reading comes from the play, so the driver's `State` is `ColorVaultsPlay` alone
//   (research D8) and the three witnesses forward to the controller's own `handle`, `command` and `accessibility`.
//   The key table `ColorVaultsInputMap.bindings` is titled by `title(_:)` — the five history commands through the
//   shared `SceneHistoryCommandMap.title(of:)` of `ColorVaultsInputMap.history`, the game's own commands here —,
//   "Reset view" is `.resetView`, and the quiet rule (no action, no camera change, no feedback, and the same selection
//   and pending turn as the driver before the call) is the shared default of `SceneInteractionDriving` through
//   `TwistSelectionOutput` and `TwistSelectionState`; `orbit`, `camera`, `time(now:)`, `cancel()` and
//   `reframe(viewport:)` are the controller's.
//
// The caller applies the delivered actions, reports refusals with `rejected(_:action:play:)`, shows the cues and posts
// the announcements of the feedback, draws `previewSetting(_:) ?? play.setting`
// (`ColorVaultsLitDrawing.update(setting:)`, only when it changed), sets the drawing's `camera` to the controller's
// and its highlight (`setHighlight(_:gain:)` with `settings.highlightGain`), and calls `update` again.
#if os(iOS)
import ColorVaultsCore
import ColorVaultsScene
import Foundation
import UIKit
import VisualCoreMath
import VisualCoreScenes
import VisualCoreUI

/// The UIKit input bridge of Color Vaults: touches, hardware keys and VoiceOver or Switch Control actions in, the
/// pure interaction's outputs out (see the file header; the body is `SceneInteractionView`'s). Main actor only.
///
/// Cost: O(1) per touch or key plus the interaction's own cost; an accessibility refresh is O(pickables + controls).
/// Deterministic: the same updates, events and commands give the same outputs, in the same order.
@MainActor
public final class ColorVaultsInputView: SceneInteractionView<ColorVaultsInteraction> {
    /// The input settings every interaction of this view is made with (step travel, touch radius, highlight gain).
    ///
    /// Range: validated settings. Cost: O(1) to read. Deterministic. Main actor.
    public let settings: VaultInputSettings

    /// The pure interaction after the last event (the base's `driver`); nil before the first `update`.
    ///
    /// Range: nil or an interaction of the last level. Cost: O(1) to read. Deterministic. Main actor.
    public var interaction: ColorVaultsInteraction? { driver }

    /// The level of the last `update`, nil before the first.
    ///
    /// Range: nil or a validated level. Cost: O(1) to read. Deterministic. Main actor.
    public private(set) var level: ColorVaultsLevel?

    /// The play of the last `update` (the base's `state`), nil before the first.
    ///
    /// Range: nil or a play of the last level. Cost: O(1) to read. Deterministic. Main actor.
    public var play: ColorVaultsPlay? { state }

    /// The accessibility frame pickables of the last snapshot (`ColorVaultsPicking.elementPickables`), recomputed only
    /// when the snapshot or the level changes (internal; tests).
    private(set) var framing: [Pickable] = []

    /// An input view whose interactions use `settings`, named "color-vaults-input" for UI tests. Nothing is delivered
    /// before the first `update(level:snapshot:play:tick:)`.
    ///
    /// Range: any validated settings. Cost: O(1). Deterministic. Main actor.
    public init(settings: VaultInputSettings = .standard) {
        self.settings = settings
        super.init(accessibilityIdentifier: "color-vaults-input")
    }

    /// Hands the view the level, the snapshot being drawn and the current play, and refreshes the accessibility
    /// elements. A level other than the last one starts a new interaction (nothing selected or pending, the authored
    /// view framed for the view's aspect; nothing persisted) and forgets every live touch; the same level keeps the
    /// selection, the camera and a gesture in progress. `tick` is the tick of the following events; nil uses the
    /// play's `tick` (0 before its first action). Events before the first update are ignored. Delivers no output.
    ///
    /// Range: a snapshot compiled from `level` at `play`'s setting or at the previewed one. Cost: the snapshot
    /// comparison, O(Σ coded part vertices) when it changed (new frame pickables), then O(pickables + controls) for
    /// the elements. Deterministic. Main actor.
    public func update(level: ColorVaultsLevel, snapshot: VaultSceneSnapshot, play: ColorVaultsPlay,
                       tick: Int? = nil) {
        var newLevel: Bool = false
        if self.level != level || driver == nil {
            replaceDriver(ColorVaultsInteraction(level: level, snapshot: snapshot, settings: settings,
                                                 aspect: framingAspect))
            self.level = level
            newLevel = true
        }
        if newLevel || self.snapshot != snapshot {
            framing = ColorVaultsPicking.elementPickables(snapshot, level: level)
        }
        setScene(snapshot: snapshot, state: play, tick: tick ?? play.tick ?? 0)
    }

    /// The element model: `ColorVaultsInputMap.controls(level:play:)` framed by `framing` through the shared
    /// projection (see the file header); empty before the first `update`.
    ///
    /// Range: chambers − 1 gate and chambers room elements (at most 11 and 12). Cost: O(controls + pickables).
    /// Deterministic. Main actor.
    public override func elementModel() -> [SceneElement] {
        guard let level, let play else { return [] }
        let controls: [ObjectControl] = ColorVaultsInputMap.controls(level: level, play: play)
        return projectedElements(controls: controls, framing: framing)
    }

    /// Not supported: the view is made in code only.
    @available(*, unavailable)
    public required init?(coder: NSCoder) {
        fatalError("ColorVaultsInputView is made in code only")
    }

    // MARK: Key titles

    /// The discoverability title of `command` (shown in the hardware-keyboard overlay): "Next gate", "Previous gate",
    /// "Next room", "Previous room", "Turn gate clockwise" (+1, seen from above), "Turn gate counterclockwise" (−1;
    /// a direction of 0, which no key sends, "Turn gate"), "Clear selection", and for the five history commands the
    /// shared titles of `ColorVaultsInputMap.history` ("Undo", "Redo", "Restart level", "Check", "Reset view").
    ///
    /// Range: any command; one distinct title per command kind and turn direction. Cost: O(1). Deterministic. Any
    /// actor.
    public nonisolated static func title(_ command: VaultKeyCommand) -> String {
        if let shared: String = ColorVaultsInputMap.history.title(of: command) { return shared }
        switch command {
        case .nextGate: return "Next gate"
        case .previousGate: return "Previous gate"
        case .nextRoom: return "Next room"
        case .previousRoom: return "Previous room"
        case .turn(let direction):
            if direction > 0 { return "Turn gate clockwise" }
            if direction < 0 { return "Turn gate counterclockwise" }
            return "Turn gate"
        case .clearSelection: return "Clear selection"
        case .undo: return SceneHistoryCommand.undo.title
        case .redo: return SceneHistoryCommand.redo.title
        case .restart: return SceneHistoryCommand.restart.title
        case .check: return SceneHistoryCommand.check.title
        case .resetView: return SceneHistoryCommand.resetViewTitle
        }
    }
}

/// Color Vaults' interaction as the driver of `SceneInteractionView`: `orbit`, `camera`, `time(now:)`, `cancel()` and
/// `reframe(viewport:)` are the controller's own; this forwards the pointer, key and accessibility paths with the play
/// as the state, and adds the key table, its titles and the reset command (the quiet rule is
/// `SceneInteractionDriving`'s default). Not bound to an actor; the view calls it on the main actor.
extension ColorVaultsInteraction: SceneInteractionDriving {
    /// The command "Reset view" on the container sends: `.resetView`.
    ///
    /// Range: fixed. Cost: O(1). Deterministic. Any actor.
    public static var resetViewCommand: VaultKeyCommand { .resetView }

    /// The hardware-key table: `ColorVaultsInputMap.bindings`.
    ///
    /// Range: fixed. Cost: O(1). Deterministic. Any actor.
    public static var keyBindings: [SceneKeyBinding<VaultKeyCommand>] { ColorVaultsInputMap.bindings }

    /// The discoverability title of `command`: `ColorVaultsInputView.title(_:)`.
    ///
    /// Range: any command. Cost: O(1). Deterministic. Any actor.
    public static func keyTitle(_ command: VaultKeyCommand) -> String {
        ColorVaultsInputView.title(command)
    }

    /// One pointer event: the controller's `handle(_:viewport:snapshot:play:tick:)` with `state` as the play.
    ///
    /// Range: any event. Cost: the controller's. Deterministic. Any actor.
    public mutating func handle(_ event: PointerEvent, viewport: Vec2, snapshot: VaultSceneSnapshot,
                                state: ColorVaultsPlay, tick: Int) -> VaultInteractionOutput {
        handle(event, viewport: viewport, snapshot: snapshot, play: state, tick: tick)
    }

    /// One key command: the controller's `command(_:play:tick:)` with `state` as the play.
    ///
    /// Range: any command. Cost: the controller's. Deterministic. Any actor.
    public mutating func command(_ command: VaultKeyCommand, state: ColorVaultsPlay,
                                 tick: Int) -> VaultInteractionOutput {
        self.command(command, play: state, tick: tick)
    }

    /// One accessibility action of control `id`: the controller's `accessibility(_:control:play:tick:)` with `state`
    /// as the play.
    ///
    /// Range: any action and id. Cost: the controller's. Deterministic. Any actor.
    public mutating func accessibility(_ action: ControlAction, control id: Int, state: ColorVaultsPlay,
                                       tick: Int) -> VaultInteractionOutput {
        accessibility(action, control: id, play: state, tick: tick)
    }
}

/// `VaultInteractionOutput` under the shared quiet rule: its stored `actions`, `cameraChanged`, `feedback`,
/// `selection` and `pending` are the witnesses.
///
/// Cost: none added. Deterministic.
extension VaultInteractionOutput: TwistSelectionOutput {}

/// `ColorVaultsInteraction`'s `selection` and `pending` for the shared quiet rule, so `isQuiet(_:before:)` is
/// `SceneInteractionDriving`'s default.
///
/// Cost: none added. Deterministic.
extension ColorVaultsInteraction: TwistSelectionState {}
#endif
