// ColorAlchemySpiresInputView — feature R03-G05-06 T-R03G0506-026 (agent F) (FR-R03G0506-004, 007 … 010; spec
// clarification 2; research D6, D7, D9; data-model.md §SpireKeyCommand, §Accessibility elements; contracts/
// interaction.md, section "ColorAlchemySpiresExperience (iOS)"). The UIKit bridge of the pure
// `ColorAlchemySpiresInteraction`: it holds no rules and draws nothing. Every helper a second game would copy comes
// from the shared bridge in `VisualCoreUI`, so nothing here is copied from another game. Since R03-G06-06
// T-R03G0606-012 (lift L9) the body (dispatch, gesture timeouts and cancel, key commands, lifecycle, re-framing on
// layout, the accessibility refresh) is `SceneInteractionView`'s, driven through the conformance of
// `ColorAlchemySpiresInteraction` to `SceneInteractionDriving` at the end of this file; the plumbing below it is
// `SceneInputHost`'s. Key titles and the element model stay here.
//
// - Touches become `PointerEvent`s in view points with `UITouch.timestamp` (never a clock read). Each touch gets the
//   smallest id ≥ 1 not held by another live touch (`SceneInputHost`), stable for the touch's life; a cancelled
//   touch is sent as `cancelled`. Leaving the window or the app resigning active while a touch is down cancels the
//   whole gesture (a carry ends with no action and its preview ends).
// - `keyCommands` are the 22 rows (14 kinds) of `ColorAlchemySpiresInputMap.bindings` (data-model.md
//   §SpireKeyCommand): arrows, Tab / ⇧Tab, B / ⇧B, 1 … 6, Return, Delete, Escape, ⌘Z / ⇧⌘Z, ⌘R, Space and 0, built
//   by `SceneKeyCommands.make` and titled by `title(_:)`. Arrows are never mirrored for right-to-left layouts.
// - Accessibility (research D7): one element per entry of `ColorAlchemySpiresInputMap.controls(level:state:armed:)`
//   (per cell an adjustable plinth or a static rock or fixed spire, id c; per tray kind a button, id 300 + k; per beam
//   a static element, id 100 + b), framed by the shared projection (`projectedElements(controls:framing:)`) of
//   `ColorAlchemySpiresPicking.elementPickables(_:level:)` (cells and beams by their part meshes, tray kinds by their
//   slot boxes) through the interaction's camera at the view's size; a frame smaller than the HUD touch target (44 pt
//   × the text size factor) is grown about its centre. "Reset view" is a container action while `orbit.isMoved`.
//   Increment, decrement, activate and the named actions ("Lift top disc", Undo, Redo, Restart, Check) go through
//   the pure controller's `accessibility(_:control:state:tick:)`, so the view and a host transcript give the same
//   output (FR-R03G0506-010). Moving VoiceOver focus selects nothing (research D7 names no focus rule; the
//   controller's activate selects): the base's `accessibilityFocus(id:)` default is kept.
// - A layout while no touch is down re-frames the first view for the new aspect (`ColorAlchemySpiresInteraction
//   .reframe`, analysis A1, called by the base).
// - The tick of every event is the one handed to `update`, by default the state's `lastTick` (the play accepts a tick
//   ≥ `lastTick`, so no event is refused as stale).
// - Every output of the interaction goes to `onOutput`, in order. The caller applies the actions, reports refusals
//   with `ColorAlchemySpiresInteraction.rejected(_:action:state:)`, draws `previewStacks(_:) ?? state.stacks`, sets
//   the drawing's highlight (`ColorAlchemySpiresLitDrawing.setHighlight(_:armed:gain:)` with
//   `settings.highlightGain`) and calls `update` again.
//
// The entry points `send(_:)`, `perform(_:)`, `performAccessibility(id:action:)` and `time(now:)` let simulator
// tests drive the view without real `UITouch` objects.
// R03-G08-06 T-R03G0806-007 (research D8, lift M4): the five history key titles ("Undo", "Redo", "Restart level",
// "Check", "Reset view") are the shared `SceneHistoryCommand.title` and `SceneHistoryCommand.resetViewTitle`.
#if os(iOS)
import ColorAlchemySpiresCore
import ColorAlchemySpiresScene
import Foundation
import UIKit
import VisualCoreMath
import VisualCoreScenes
import VisualCoreUI

/// The UIKit input bridge of Color Alchemy Spires: touches, hardware keys and VoiceOver or Switch Control actions in,
/// the pure interaction's outputs out (see the file header). The body is `SceneInteractionView`'s; this class builds
/// the interaction and supplies the element model.
///
/// Cost: O(1) per touch or key plus the interaction's own cost; an accessibility refresh is O(pickables + controls)
/// (at most 54 of each). Deterministic: the same updates, events and commands give the same outputs, in the same
/// order.
@MainActor
public final class ColorAlchemySpiresInputView: SceneInteractionView<ColorAlchemySpiresInteraction> {
    /// The input settings every interaction of this view is made with (touch radius, highlight gain).
    ///
    /// Range: validated settings. Cost: O(1) to read. Deterministic.
    public let settings: SpireInputSettings

    /// The pure interaction (selection, armed kind, carry, camera orbit) after the last event; nil before the first
    /// `update`. A different level makes a new one (nothing selected or armed, the authored view). The base's
    /// `driver`.
    ///
    /// Range: nil or an interaction of the last level. Cost: O(1) to read. Deterministic.
    public var interaction: ColorAlchemySpiresInteraction? { driver }

    /// The level of the last `update`, nil before the first.
    private var level: ColorAlchemySpiresLevel?
    /// The accessibility frame pickables of the last snapshot (recomputed when the snapshot or the level changes;
    /// internal, tests).
    private(set) var framing: [Pickable] = []

    /// An input view whose interactions use `settings`. Nothing is delivered before the first
    /// `update(level:snapshot:state:tick:)`.
    ///
    /// Range: any validated settings. Cost: O(1). Deterministic.
    public init(settings: SpireInputSettings = .standard) {
        self.settings = settings
        super.init(accessibilityIdentifier: "color-alchemy-spires-input")
    }

    /// Not supported: the view is made in code only.
    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("ColorAlchemySpiresInputView is made in code only")
    }

    /// Hands the view the level, the snapshot being drawn (the preview snapshot during a carry) and the current play
    /// state, and refreshes the accessibility elements. A level other than the last one starts a new interaction
    /// (nothing selected or armed, the authored view framed for the view's aspect; clarification 4: nothing
    /// persisted) and always recomputes the frame pickables (they depend on the level). `tick` is the tick of the
    /// following events; nil uses `state.lastTick`. Events before the first update are ignored.
    ///
    /// Range: a snapshot compiled from `level`. Cost: O(parts + cells · heights + kinds) when the snapshot or the
    /// level changed (new frame pickables), then O(pickables + controls). Deterministic.
    public func update(level: ColorAlchemySpiresLevel, snapshot: SpireSceneSnapshot, state: ColorAlchemySpiresState,
                       tick: Int? = nil) {
        var newLevel: Bool = false
        if self.level != level || driver == nil {
            replaceDriver(ColorAlchemySpiresInteraction(level: level, snapshot: snapshot, settings: settings,
                                                        aspect: framingAspect))
            self.level = level
            newLevel = true
        }
        if newLevel || self.snapshot != snapshot {
            framing = ColorAlchemySpiresPicking.elementPickables(snapshot, level: level)
        }
        setScene(snapshot: snapshot, state: state, tick: tick ?? state.lastTick)
    }

    // MARK: Game hooks

    /// The input map's controls (with the interaction's armed kind), framed by `framing` through the interaction's
    /// camera at the view's size (`projectedElements(controls:framing:)`).
    ///
    /// Range: one entry per control. Cost: O(pickables + controls). Deterministic.
    public override func elementModel() -> [SceneElement] {
        guard let interaction = driver, let level, let state else { return [] }
        let list: [ObjectControl] = ColorAlchemySpiresInputMap.controls(level: level, state: state,
                                                                        armed: interaction.armed)
        return projectedElements(controls: list, framing: framing)
    }

    // MARK: Keys

    /// The discoverability title of `command` (shown in the hardware-keyboard overlay); the five history commands use
    /// the shared `SceneHistoryCommand` titles "Undo", "Redo", "Restart level", "Check", "Reset view" (R03-G08-06
    /// lift M4). Cost: O(1). Deterministic.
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
        case .undo: return SceneHistoryCommand.undo.title
        case .redo: return SceneHistoryCommand.redo.title
        case .restart: return SceneHistoryCommand.restart.title
        case .check: return SceneHistoryCommand.check.title
        case .resetView: return SceneHistoryCommand.resetViewTitle
        }
    }
}

/// `ColorAlchemySpiresInteraction` as the driver of `SceneInteractionView` (R03-G06-06 lift L9): `orbit`, `camera`,
/// `handle`, `command`, `accessibility`, `time`, `cancel` and `reframe(viewport:)` are the interaction's own.
extension ColorAlchemySpiresInteraction: SceneInteractionDriving {
    /// True when `output` carries no action, no camera change and no feedback and leaves the selection, the armed
    /// kind and the carry of `before` unchanged.
    ///
    /// Range: any output. Cost: O(1). Deterministic.
    public static func isQuiet(_ output: SpireInteractionOutput, before: ColorAlchemySpiresInteraction) -> Bool {
        output.actions.isEmpty && !output.cameraChanged && output.feedback.isEmpty
            && output.selection == before.selection && output.armed == before.armed && output.carry == before.carry
    }

    /// The command "Reset view" on the container sends: `.resetView`.
    ///
    /// Range: `.resetView`. Cost: O(1). Deterministic.
    public static var resetViewCommand: SpireKeyCommand { .resetView }

    /// The hardware-key table: `ColorAlchemySpiresInputMap.bindings` (22 rows).
    ///
    /// Range: the input map's rows. Cost: O(1). Deterministic.
    public static var keyBindings: [SceneKeyBinding<SpireKeyCommand>] { ColorAlchemySpiresInputMap.bindings }

    /// The discoverability title of `command`: `ColorAlchemySpiresInputView.title(_:)`.
    ///
    /// Range: any command. Cost: O(1). Deterministic.
    public static func keyTitle(_ command: SpireKeyCommand) -> String { ColorAlchemySpiresInputView.title(command) }
}
#endif
