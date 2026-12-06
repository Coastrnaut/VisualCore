// TwistSelectionOutput.swift — feature R03-G07-06 T-R03G0706-008 (agent B2) (lift L5; research D8; contracts/
// interaction.md, section "VisualCoreUI"). The quiet rule of the scene games' `time(now:)` outputs, lifted so no game
// copies it (owner ruling 2026-12-03): Prism Symphony, Ripple Clockwork, Harmonic Archipelago, Harmonic Helix and
// Gradient Locksmith wrote the same body in their input views. An output is quiet when it carries no action, no camera
// change and no feedback and leaves the driver's selection and pending step as they were before the call. Color
// Alchemy Spires keeps its own rule (it compares armed and carry state, not a pending step).
//
// - `TwistSelectionOutput`: what an output carries; a game's output struct conforms with an empty extension (its
//   stored `actions`, `cameraChanged`, `feedback`, `selection` and `pending` are the witnesses).
// - `TwistSelectionState`: the driver's selection and pending step; a game's interaction conforms the same way.
// - `isEventless` and `isQuiet(before:)` on any conforming output (pure; compile on every platform).
// - A default `SceneInteractionDriving.isQuiet(_:before:)` (iOS, beside the protocol) for a driver that is a
//   `TwistSelectionState` whose output is a `TwistSelectionOutput` of the same selection and pending types. A driver
//   that declares its own `isQuiet(_:before:)` keeps it (the type's own witness wins over the default).

/// The output of one event, command, action or time step of a "select, then twist" scene interaction: the actions it
/// produced, whether the camera moved, the feedback to play and the selection and pending step after the call.
///
/// Conform the game's output struct with an empty extension; its stored properties are the witnesses. Only emptiness
/// of `actions` and `feedback` is read, so their element types are free.
///
/// Range: any value type. Cost: the conformer's own. Deterministic when the conformer is.
public protocol TwistSelectionOutput: Equatable {
    /// One action the output asks the presenter to apply (only `isEmpty` of `actions` is read).
    associatedtype Action
    /// One feedback item (cue or announcement; only `isEmpty` of `feedback` is read).
    associatedtype Feedback
    /// The selection type (a control, an index or a game enum).
    associatedtype Selection: Equatable
    /// The pending step type (a twist in progress).
    associatedtype Pending: Equatable

    /// The actions produced, in order; empty for none.
    var actions: [Action] { get }
    /// True when the call moved the camera.
    var cameraChanged: Bool { get }
    /// The feedback to play, in order; empty for none.
    var feedback: [Feedback] { get }
    /// The selection after the call (nil: nothing selected).
    var selection: Selection? { get }
    /// The pending step after the call (nil: none).
    var pending: Pending? { get }
}

/// The selection and pending step a "select, then twist" interaction holds between calls, compared with a
/// `TwistSelectionOutput` by the quiet rule.
///
/// Conform the game's interaction struct with an empty extension; its `selection` and `pending` are the witnesses.
///
/// Range: any type. Cost: the conformer's own. Deterministic when the conformer is.
public protocol TwistSelectionState {
    /// The selection type (the output's `Selection`).
    associatedtype Selection: Equatable
    /// The pending step type (the output's `Pending`).
    associatedtype Pending: Equatable

    /// The current selection (nil: nothing selected).
    var selection: Selection? { get }
    /// The current pending step (nil: none).
    var pending: Pending? { get }
}

extension TwistSelectionOutput {
    /// True when the output carries nothing to act on: no action, no camera change and no feedback (selection and
    /// pending step not compared).
    ///
    /// Range: any output. Cost: O(1). Deterministic.
    public var isEventless: Bool {
        actions.isEmpty && !cameraChanged && feedback.isEmpty
    }

    /// True when the output changed nothing worth delivering: `isEventless` and the same selection and pending step
    /// as `before`, the driver as it was before the call.
    ///
    /// Range: any output and state of the same selection and pending types. Cost: O(1) plus the two equality checks.
    /// Deterministic.
    public func isQuiet<Holder: TwistSelectionState>(before: Holder) -> Bool
    where Holder.Selection == Selection, Holder.Pending == Pending {
        isEventless && selection == before.selection && pending == before.pending
    }
}

#if os(iOS)
extension SceneInteractionDriving
where Self: TwistSelectionState, Output: TwistSelectionOutput, Output.Selection == Selection,
      Output.Pending == Pending {
    /// The default quiet rule of a "select, then twist" driver: `output` carries no action, no camera change and no
    /// feedback and leaves the selection and the pending step of `before` unchanged (`output.isQuiet(before:)`).
    ///
    /// Range: any output and driver. Cost: O(1) plus the two equality checks. Deterministic.
    public static func isQuiet(_ output: Output, before: Self) -> Bool {
        output.isQuiet(before: before)
    }
}
#endif
