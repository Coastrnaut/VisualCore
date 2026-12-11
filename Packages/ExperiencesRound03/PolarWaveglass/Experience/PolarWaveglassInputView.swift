// PolarWaveglassInputView — feature R03-G09-06 T-R03G0906-022 (agent E) (spec US4; research D7, D8; data-model.md
// §Accessibility elements; contracts/interaction.md, section "PolarWaveglassExperience (iOS)"). The UIKit bridge of the
// pure `PolarWaveglassInteraction`: it holds no rules and draws nothing. Its body — touches as `PointerEvent`s with
// `UITouch.timestamp`, the hardware keys, the accessibility actions, the quiet `time(now:)` filter, the gesture cancel
// on leaving the window or the app resigning active, the element refresh and "Reset view" — is
// `SceneInteractionView`'s (VisualCoreUI), shared with the earlier round-three games; this file supplies only what is
// Polar Waveglass's:
//
// - `update(level:snapshot:play:tick:)`: a level other than the last one gets a new driver (`replaceDriver(_:)`:
//   nothing selected, nothing pending, the authored view framed for the view's aspect; nothing persisted), the frame
//   pickables are recomputed when the snapshot changed (or the level is new), then `setScene` stores the snapshot, the
//   play with its snapshot (`PolarWaveglassViewState`) and the tick of the following events (`tick`, or the play's
//   `tick`, or 0 before the first action, so no event is refused as stale) and refreshes the elements.
// - The element model (research D7, data-model.md §Accessibility elements): one element per entry of
//   `PolarWaveglassInputMap.controls(level:play:snapshot:)` (per lens three adjustable dials 100 + 10 i + d — fixed
//   dials too, so an adjustment can answer with its cue and text —, per crest a static element 20 + c, per gate
//   200 + g, per shard 300 + s; each with the custom actions Undo, Redo, Restart and Check), framed by the shared
//   projection (`projectedElements(controls:framing:)`) of `PolarWaveglassPicking.elementPickables(_:level:)` (the
//   lifted `PickShape.codedBox` of each piece's codes, L1a) through the driver's camera at the view's size, each grown
//   to the HUD touch target for the text size. A control whose pickable is hidden gives a hidden element. Element ids
//   are the pickable ids; the shared "Reset view" is the container's.
// - The focus rule, as Phase Prism's, Bessel Fountain's and Gradient Locksmith's: moving VoiceOver focus selects
//   nothing (activate, increment and decrement go through the controller's
//   `accessibility(_:control:play:snapshot:tick:)`, which selects), so the default `accessibilityFocus(id:)` is kept.
// - The `SceneInteractionDriving` conformance of `PolarWaveglassInteraction` (at the end of this file; the Scene
//   module cannot import VisualCoreUI). The controller's command and accessibility paths read the snapshot as well as
//   the play, so the driver's `State` is `PolarWaveglassViewState` (play and snapshot) and the three witnesses forward
//   to the controller's own `handle`, `command` and `accessibility`. The key table `PolarWaveglassInputMap.bindings`
//   is titled by `title(_:)` — the five history commands through the shared `SceneHistoryCommandMap.title(of:)` of
//   `PolarWaveglassInputMap.history` (lift M4), the game's own commands here —, "Reset view" is `.resetView` and the
//   quiet rule (no action, no camera change, no feedback, and the same selection and pending step as the driver
//   before the call) is the shared default of `SceneInteractionDriving` through `TwistSelectionOutput` and
//   `TwistSelectionState`; `orbit`, `camera`, `time(now:)`, `cancel()` and `reframe(viewport:)` are the controller's.
//
// The caller applies the delivered actions, reports refusals with `rejected(_:action:play:)`, draws
// `previewSetting(_:) ?? play.setting` (`PolarWaveglassLitDrawing.update(setting:)`), sets the drawing's highlight
// (`PolarWaveglassLitDrawing.setHighlight(_:gain:)` with `settings.highlightGain`) and calls `update` again.
#if os(iOS)
import Foundation
import PolarWaveglassCore
import PolarWaveglassScene
import UIKit
import VisualCoreMath
import VisualCoreScenes
import VisualCoreUI

/// The play state the Polar Waveglass input view hands its driver: the current play and the snapshot drawn from it,
/// because the controller's key and accessibility paths read both (the shared driver protocol passes one state).
///
/// Range: a play and a snapshot compiled from its level. Cost: O(1) to make (two stored values). Deterministic.
public struct PolarWaveglassViewState: Sendable, Equatable {
    /// The play the commands are checked against (setting, outcome, moves, tick, undo and redo).
    ///
    /// Range: any play. Cost: O(1) to read. Deterministic.
    public let play: PolarWaveglassPlay

    /// The snapshot being drawn (crest, gate and shard readings, the pickables).
    ///
    /// Range: a snapshot of the play's level. Cost: O(1) to read. Deterministic.
    public let snapshot: PolarSceneSnapshot

    /// The state of `play` drawn as `snapshot`.
    ///
    /// Range: any play and snapshot. Cost: O(1). Deterministic.
    public init(play: PolarWaveglassPlay, snapshot: PolarSceneSnapshot) {
        self.play = play
        self.snapshot = snapshot
    }
}

/// The UIKit input bridge of Polar Waveglass: touches, hardware keys and VoiceOver or Switch Control actions in, the
/// pure interaction's outputs out (see the file header; the body is `SceneInteractionView`'s).
///
/// Cost: O(1) per touch or key plus the interaction's own cost; an accessibility refresh is O(pickables + controls).
/// Deterministic: the same updates, events and commands give the same outputs, in the same order.
@MainActor
public final class PolarWaveglassInputView: SceneInteractionView<PolarWaveglassInteraction> {
    /// The input settings every interaction of this view is made with (step travel, touch radius, highlight gain).
    ///
    /// Range: validated settings. Cost: O(1) to read. Deterministic.
    public let settings: PolarInputSettings

    /// The pure interaction after the last event (the base's `driver`); nil before the first `update`.
    ///
    /// Range: nil or an interaction of the last level. Cost: O(1) to read. Deterministic.
    public var interaction: PolarWaveglassInteraction? { driver }

    /// The level of the last `update`, nil before the first.
    ///
    /// Range: nil or a validated level. Cost: O(1) to read. Deterministic.
    public private(set) var level: PolarWaveglassLevel?

    /// The play of the last `update`, nil before the first.
    ///
    /// Range: nil or a play of the last level. Cost: O(1) to read. Deterministic.
    public var play: PolarWaveglassPlay? { state?.play }

    /// The accessibility frame pickables of the last snapshot (`PolarWaveglassPicking.elementPickables`), recomputed
    /// only when the snapshot or the level changes (internal; tests).
    private(set) var framing: [Pickable] = []

    /// An input view whose interactions use `settings`, named "polar-waveglass-input" for UI tests. Nothing is
    /// delivered before the first `update(level:snapshot:play:tick:)`.
    ///
    /// Range: any validated settings. Cost: O(1). Deterministic.
    public init(settings: PolarInputSettings = .standard) {
        self.settings = settings
        super.init(accessibilityIdentifier: "polar-waveglass-input")
    }

    /// Hands the view the level, the snapshot being drawn and the current play, and refreshes the accessibility
    /// elements. A level other than the last one starts a new interaction (nothing selected or pending, the authored
    /// view framed for the view's aspect; nothing persisted). `tick` is the tick of the following events; nil uses the
    /// play's `tick` (0 before its first action). Events before the first update are ignored. Then the interaction
    /// takes in the snapshot (`PolarWaveglassInteraction.refresh(snapshot:play:)`): when that moves or clears a
    /// selected crest, one output with the new selection (no action, no feedback) is delivered.
    ///
    /// Range: a snapshot compiled from `level` at `play`'s setting. Cost: O(Σ coded part vertices) when the snapshot
    /// changed (new frame pickables), then O(pickables + controls) for the elements. Deterministic.
    public func update(level: PolarWaveglassLevel, snapshot: PolarSceneSnapshot, play: PolarWaveglassPlay,
                       tick: Int? = nil) {
        var newLevel: Bool = false
        if self.level != level || driver == nil {
            replaceDriver(PolarWaveglassInteraction(level: level, snapshot: snapshot, settings: settings,
                                                    aspect: framingAspect))
            self.level = level
            newLevel = true
        }
        if newLevel || self.snapshot != snapshot {
            framing = PolarWaveglassPicking.elementPickables(snapshot, level: level)
        }
        setScene(snapshot: snapshot, state: PolarWaveglassViewState(play: play, snapshot: snapshot),
                 tick: tick ?? play.tick ?? 0)
        // T-R03G0906-030/032: a selected crest follows its spoke at once after an accepted step; an output (no
        // action, no feedback) is delivered only when the selection changed, so the owner moves the highlight.
        apply { (driver: inout PolarWaveglassInteraction,
                 state: PolarWaveglassViewState) -> PolarInteractionOutput? in
            let before: PolarSelection? = driver.selection
            driver.refresh(snapshot: state.snapshot, play: state.play)
            guard driver.selection != before else { return nil }
            return PolarInteractionOutput(selection: driver.selection, pending: driver.pending)
        }
    }

    /// The element model: `PolarWaveglassInputMap.controls(level:play:snapshot:)` framed by `framing` through the
    /// shared projection (see the file header); empty before the first `update`.
    ///
    /// Range: 3 per lens + crests + gates + shards elements. Cost: O(controls + pickables). Deterministic.
    public override func elementModel() -> [SceneElement] {
        guard let level, let state else { return [] }
        let controls: [ObjectControl] = PolarWaveglassInputMap.controls(level: level, play: state.play,
                                                                         snapshot: state.snapshot)
        return projectedElements(controls: controls, framing: framing)
    }

    /// Not supported: the view is made in code only.
    @available(*, unavailable)
    public required init?(coder: NSCoder) {
        fatalError("PolarWaveglassInputView is made in code only")
    }

    // MARK: Key titles

    /// The discoverability title of `command` (shown in the hardware-keyboard overlay): "Next dial", "Previous dial",
    /// "Next crest", "Previous crest", "Next gate", "Previous gate", "Next shard", "Previous shard", "Step dial
    /// forward" (+1), "Step dial back" (−1; any other direction "Step dial"), "Clear selection", and for the five
    /// history commands the shared titles of `PolarWaveglassInputMap.history` (lift M4: "Undo", "Redo", "Restart
    /// level", "Check", "Reset view").
    ///
    /// Range: any command; one distinct title per command kind and step direction. Cost: O(1). Deterministic.
    public nonisolated static func title(_ command: PolarKeyCommand) -> String {
        if let shared = PolarWaveglassInputMap.history.title(of: command) { return shared }
        switch command {
        case .nextDial: return "Next dial"
        case .previousDial: return "Previous dial"
        case .nextCrest: return "Next crest"
        case .previousCrest: return "Previous crest"
        case .nextGate: return "Next gate"
        case .previousGate: return "Previous gate"
        case .nextShard: return "Next shard"
        case .previousShard: return "Previous shard"
        case .step(let direction):
            if direction > 0 { return "Step dial forward" }
            if direction < 0 { return "Step dial back" }
            return "Step dial"
        case .clearSelection: return "Clear selection"
        case .undo: return SceneHistoryCommand.undo.title
        case .redo: return SceneHistoryCommand.redo.title
        case .restart: return SceneHistoryCommand.restart.title
        case .check: return SceneHistoryCommand.check.title
        case .resetView: return SceneHistoryCommand.resetViewTitle
        }
    }
}

/// Polar Waveglass's interaction as the driver of `SceneInteractionView`: `orbit`, `camera`, `time(now:)`,
/// `cancel()` and `reframe(viewport:)` are the controller's own; this forwards the pointer, key and accessibility
/// paths with the play and snapshot of `PolarWaveglassViewState`, and adds the key table, its titles and the reset
/// command (the quiet rule is `SceneInteractionDriving`'s default).
extension PolarWaveglassInteraction: SceneInteractionDriving {
    /// The command "Reset view" on the container sends: `.resetView`. Range: fixed. Cost: O(1). Deterministic.
    public static var resetViewCommand: PolarKeyCommand { .resetView }

    /// The hardware-key table: `PolarWaveglassInputMap.bindings`. Range: fixed. Cost: O(1). Deterministic.
    public static var keyBindings: [SceneKeyBinding<PolarKeyCommand>] { PolarWaveglassInputMap.bindings }

    /// The discoverability title of `command`: `PolarWaveglassInputView.title(_:)`. Range: any command. Cost: O(1).
    /// Deterministic.
    public static func keyTitle(_ command: PolarKeyCommand) -> String {
        PolarWaveglassInputView.title(command)
    }

    /// One pointer event: the controller's `handle(_:viewport:snapshot:play:tick:)` with `state.play`.
    ///
    /// Range: any event. Cost: the controller's. Deterministic.
    public mutating func handle(_ event: PointerEvent, viewport: Vec2, snapshot: PolarSceneSnapshot,
                                state: PolarWaveglassViewState, tick: Int) -> PolarInteractionOutput {
        handle(event, viewport: viewport, snapshot: snapshot, play: state.play, tick: tick)
    }

    /// One key command: the controller's `command(_:play:snapshot:tick:)` with the state's play and snapshot.
    ///
    /// Range: any command. Cost: the controller's. Deterministic.
    public mutating func command(_ command: PolarKeyCommand, state: PolarWaveglassViewState,
                                 tick: Int) -> PolarInteractionOutput {
        self.command(command, play: state.play, snapshot: state.snapshot, tick: tick)
    }

    /// One accessibility action of control `id`: the controller's `accessibility(_:control:play:snapshot:tick:)` with
    /// the state's play and snapshot.
    ///
    /// Range: any action and id. Cost: the controller's. Deterministic.
    public mutating func accessibility(_ action: ControlAction, control id: Int, state: PolarWaveglassViewState,
                                       tick: Int) -> PolarInteractionOutput {
        accessibility(action, control: id, play: state.play, snapshot: state.snapshot, tick: tick)
    }
}

/// `PolarInteractionOutput` under the shared quiet rule: its stored `actions`, `cameraChanged`, `feedback`,
/// `selection` and `pending` are the witnesses.
///
/// Cost: none added. Deterministic.
extension PolarInteractionOutput: TwistSelectionOutput {}

/// `PolarWaveglassInteraction`'s `selection` and `pending` for the shared quiet rule, so `isQuiet(_:before:)` is
/// `SceneInteractionDriving`'s default.
///
/// Cost: none added. Deterministic.
extension PolarWaveglassInteraction: TwistSelectionState {}
#endif
