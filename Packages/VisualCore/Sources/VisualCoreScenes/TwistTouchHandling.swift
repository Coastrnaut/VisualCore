// TwistTouchHandling — feature R03-G06-06 T-R03G0606-043 (agent T) (implement round 3; research D1; contract
// specs/r03-g06-06-touch-and-spatial-interaction/contracts/interaction.md §VisualCoreScenes). The touch wrappers
// around `TwistControlSession` that Gradient Locksmith, Harmonic Archipelago and Prism Symphony each kept as a copy:
// the bodies of their `handle`, `time(now:)` and `cancel()`.
//
// A conforming controller keeps a `TwistControlSession`, the last play state and tick seen, a camera, a pending turn
// and its own event loop (`apply`). The extension drives one input in the order the copies had:
//   - `handleTwistTouch`: record the state and tick; ignore a non-finite location or timestamp (the idle output);
//     input of another level (`usable` false) clears the selection; the first `began` of a touch (no pointer down)
//     re-frames (`reframe(viewport:)`, a no-op by default); the camera is read; the session runs the event with the
//     game's target built over that camera; the game applies the events; the session settles;
//   - `timeTwistTouch(now:)`: a non-finite time gives the idle output; otherwise the session's timeouts run and the
//     game applies the events with the last state and tick seen (no settle: the pointer set is unchanged);
//   - `cancelTwistTouch()`: the session cancels, the game applies the events with the last state and tick, the
//     actions are dropped, the session settles and the output's pending turn is the controller's after the cancel.
// The game keeps its picking, its selection, its texts and the action a commit becomes. Pure value code: no clock, no
// randomness, no UIKit, so transcripts replay bit-identically.
import VisualCoreMath

/// The output of a twist-touch controller as ``TwistTouchHandling`` needs it: the actions to send and the pending turn.
///
/// Range: any output; the games' outputs hold 0 or 1 action. Cost: O(1). Deterministic.
public protocol TwistTouchOutput {
    /// The action type the controller sends.
    associatedtype Action
    /// The pending-turn type the controller reports.
    associatedtype Pending

    /// The actions for the caller to apply, in order. ``TwistTouchHandling/cancelTwistTouch()`` empties them.
    ///
    /// Range: any list. Cost: O(1) to read. Deterministic.
    var actions: [Action] { get set }
    /// The pending turn after the input, or nil. ``TwistTouchHandling/cancelTwistTouch()`` sets it to the
    /// controller's pending turn after the cancel.
    ///
    /// Range: nil or a pending turn. Cost: O(1) to read. Deterministic.
    var pending: Pending? { get set }
}

/// A twist-control touch controller whose `handle`, `time(now:)` and `cancel()` are the shared bodies of this
/// protocol's extension (see the file header). The conformer supplies its session, the last state and tick seen, its
/// camera, its pending turn, the clearing of its selection, its event loop and its idle output.
///
/// Range: any controller over a ``TwistControlSession``. Cost: O(1) per requirement besides `apply`. Deterministic:
/// the extension adds no state, clock or randomness of its own.
public protocol TwistTouchHandling {
    /// The control id of the session.
    associatedtype ControlID: Hashable & Sendable
    /// The play state an input is applied with.
    associatedtype PlayState
    /// The controller's output of one input.
    associatedtype Output: TwistTouchOutput

    /// The shared session: the twist flow (it owns the orbit), the pointers down, the flags and the pending turn.
    ///
    /// Range: any session. Cost: O(1) to read. Deterministic.
    var session: TwistControlSession<ControlID> { get set }
    /// The last play state seen, for the outputs of ``timeTwistTouch(now:)`` and ``cancelTwistTouch()``; nil before
    /// any input.
    ///
    /// Range: nil or any state. Cost: O(1) to read. Deterministic.
    var lastState: PlayState? { get set }
    /// The last tick seen, for an action that comes from ``timeTwistTouch(now:)``; 0 before any input.
    ///
    /// Range: any tick. Cost: O(1) to read. Deterministic.
    var lastTick: Int { get set }
    /// The picking camera of a touch-down, read after ``reframe(viewport:)``.
    ///
    /// Range: a valid camera. Cost: O(1). Deterministic.
    var camera: OrbitCamera { get }
    /// The controller's pending turn, written into the output of ``cancelTwistTouch()``.
    ///
    /// Range: nil or a pending turn. Cost: O(1). Deterministic.
    var pending: Output.Pending? { get }

    /// Re-frames the orbit for `viewport`; called by ``handleTwistTouch(_:viewport:state:tick:usable:ended:target:)``
    /// on the first `began` of a touch (no pointer down), before the camera is read. The default does nothing (a
    /// controller framed once).
    ///
    /// Range: any viewport. Cost: O(1). Deterministic.
    mutating func reframe(viewport: Vec2)
    /// Sets the selection to none for input of another level, and nothing else (the session forgets the pending turn
    /// itself).
    ///
    /// Range: any time. Cost: O(1). Deterministic.
    mutating func clearTouchSelection()
    /// Applies the session's events in order (the game's event loop) with `state` (nil: the level's start) and the
    /// caller's `tick`, returning the output with the selection and pending turn after them.
    ///
    /// Range: any session output. Cost: O(events) plus the game's texts. Deterministic.
    mutating func apply(_ result: TwistGestureOutput<ControlID>, state: PlayState?, tick: Int) -> Output
    /// The output of an input that changes nothing: no action, no camera change, no feedback, the current selection
    /// and pending turn.
    ///
    /// Range: any time. Cost: O(1). Deterministic.
    func twistIdleOutput() -> Output
}

extension TwistTouchHandling {
    /// Does nothing: a controller that does not implement ``TwistTouchHandling/reframe(viewport:)`` keeps the orbit it
    /// was framed with.
    ///
    /// Range: any viewport. Cost: O(1). Deterministic.
    public mutating func reframe(viewport: Vec2) {}

    /// The shared body of a controller's `handle` (the file header): records `state` and `tick`; a non-finite location
    /// or timestamp returns ``TwistTouchHandling/twistIdleOutput()`` and changes nothing else; `usable` false (a
    /// snapshot or state of another level) clears the selection; the first `began` of a touch re-frames for
    /// `viewport`; the session runs the event with `usable`, `ended` (the level is solved or failed) and the target
    /// `target` builds over the camera read after the re-frame (called at most once, on a touch-down); the events are
    /// applied with `state` and `tick`; the session settles.
    ///
    /// Range: any event; `tick` ≥ 0 is expected. Cost: O(1) plus the session, at most one `target` call and `apply`.
    /// Deterministic.
    public mutating func handleTwistTouch(_ event: PointerEvent, viewport: Vec2, state: PlayState, tick: Int,
                                          usable: Bool, ended: Bool,
                                          target: (OrbitCamera) -> TwistTarget<ControlID>) -> Output {
        lastState = state
        lastTick = tick
        guard event.location.isFinite, event.timestamp.isFinite else { return twistIdleOutput() }
        if !usable { clearTouchSelection() }
        if event.phase == .began, session.pointers.isEmpty { reframe(viewport: viewport) }
        let view: OrbitCamera = camera
        let result: TwistGestureOutput<ControlID> = session.handle(event, viewport: viewport, usable: usable,
                                                                   ended: ended, target: {
            () -> TwistTarget<ControlID> in
            target(view)
        })
        let out: Output = apply(result, state: state, tick: tick)
        session.settle()
        return out
    }

    /// The shared body of a controller's `time(now:)`: a non-finite `now` returns
    /// ``TwistTouchHandling/twistIdleOutput()`` and changes nothing; otherwise the session's tap and double-tap
    /// timeouts run to `now` and the events are applied with the last state and tick seen.
    ///
    /// Range: any time. Cost: O(1) plus the session and `apply`. Deterministic.
    public mutating func timeTwistTouch(now: Double) -> Output {
        guard now.isFinite else { return twistIdleOutput() }
        let result: TwistGestureOutput<ControlID> = session.time(now: now)
        return apply(result, state: lastState, tick: lastTick)
    }

    /// The shared body of a controller's `cancel()` (a system cancel): the session cancels (every pointer is
    /// forgotten, a twist's pending turn cleared), the events are applied with the last state and tick seen, the
    /// output's actions are dropped, the session settles and the output's pending turn becomes the controller's.
    ///
    /// Range: any time. Cost: O(1) plus `apply`. Deterministic.
    public mutating func cancelTwistTouch() -> Output {
        let result: TwistGestureOutput<ControlID> = session.cancel()
        var out: Output = apply(result, state: lastState, tick: lastTick)
        out.actions = []
        session.settle()
        out.pending = pending
        return out
    }
}
