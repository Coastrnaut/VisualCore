// TwistControlSession — feature R03-G06-06 T-R03G0606-035 (agent P1) (converge round 1; research D1; contract
// specs/r03-g06-06-touch-and-spatial-interaction/contracts/interaction.md §VisualCoreScenes). The per-session state
// around the shared `TwistControlGesture` that Gradient Locksmith, Harmonic Archipelago and Prism Symphony each kept
// as a copy: the gesture (it owns the orbit), the pointers down, the `suppressed` and `twisting` flags and the pending
// turn (control, steps), with the bodies of their `handle`, `time(now:)`, `cancel()`, `choose` and the `.pending`,
// `.commit` and `.discardPending` arms of their event loops.
//
// A game drives one input in this order (the order its copies had):
//   1. it ignores a non-finite location or timestamp itself (and records its last state and tick before that);
//   2. on the first `began` of a touch (``pointers`` empty) it re-frames its orbit (``rebuild(orbit:)``) and computes
//      the picking camera;
//   3. ``handle(_:viewport:usable:ended:target:)``: a snapshot or state of another level (`usable` false) forgets the
//      pending turn and the twist and, with a pointer already down, suppresses the rest of the touch (the gesture is
//      made inert); the pointer set follows the event; the gesture runs once with the game's `target`;
//   4. the game applies the events in order, using ``pend(_:steps:)``, ``takeCommit()``, ``discardPending()`` and
//      ``choose(keeping:)`` for the shared arms and reading ``suppressed`` for its own;
//   5. ``settle()``: when no pointer is down any more, `suppressed` and `twisting` reset.
// `time(now:)` only runs the gesture's timeouts (the game applies the events; the flags are already settled between
// touches); `cancel()` forgets every pointer (and a twist's pending turn) before the game applies its events, then the
// game calls ``settle()``. A key, button or accessibility command calls ``endForCommand()`` before anything else
// (R03-G17-06 T-R03G1706-007): clearing `pending` alone is not enough, because the gesture restates its count on
// release. The game keeps its selection, its texts, its picking and the action a commit becomes. Pure value state: no
// clock, no randomness, no UIKit, so transcripts replay bit-identically.
import VisualCoreMath

/// A pending turn of a twist-control session: `steps` places on `control`, previewed but not yet applied.
///
/// Range: any control id; `steps` ≠ 0 (a count of 0 is stored as no pending turn). Cost: O(1). Deterministic.
public struct TwistPendingTurn<ID: Hashable & Sendable>: Sendable, Equatable {
    /// The control the turn applies to.
    public let control: ID
    /// The signed step count, never 0 when stored by ``TwistControlSession/pend(_:steps:)``.
    public let steps: Int

    /// A pending turn of `steps` on `control`; not checked. Cost: O(1). Deterministic.
    public init(control: ID, steps: Int) {
        self.control = control
        self.steps = steps
    }
}

/// The session state of a twist-control scene around the shared ``TwistControlGesture`` (see the file header).
///
/// Range: any `ID`; 1 … 2 pointers reach the gesture (more are ignored by it). Cost: O(1) per call besides the
/// gesture. Deterministic: equal input sequences give equal states and outputs on every platform.
public struct TwistControlSession<ID: Hashable & Sendable>: Sendable {
    /// The shared twist flow; it owns the orbit. Games read its orbit and call `resetView()` on it directly.
    ///
    /// Range: any flow. Cost: O(1) to read. Deterministic.
    public var gesture: TwistControlGesture<ID>
    /// The pointers down, so the end of a touch is known (the gesture keeps its own list of at most two).
    ///
    /// Range: the ids of the `began` events not yet ended or cancelled. Cost: O(1) to read. Deterministic.
    public private(set) var pointers: Set<Int> = []
    /// True while a twist of the current touch owns the pending turn (a cancel then discards it).
    ///
    /// Range: false between touches. Cost: O(1) to read. Deterministic.
    public private(set) var twisting: Bool = false
    /// True when a snapshot or state of another level arrived during the current touch: it sends nothing more.
    ///
    /// Range: false between touches. Cost: O(1) to read. Deterministic.
    public private(set) var suppressed: Bool = false
    /// The pending turn, or nil. A game's keyboard or accessibility path may set it directly (`twisting` is then
    /// unchanged, as in the copies before the lift).
    ///
    /// Range: nil or a turn of ≠ 0 steps. Cost: O(1). Deterministic.
    public var pending: TwistPendingTurn<ID>? = nil

    /// A session over `orbit` with no touch, nothing pending and a gesture of `stepTravel` points of arc per step.
    ///
    /// Range: any orbit; `stepTravel` as ``TwistControlGesture/init(orbit:stepTravel:)`` takes it. Cost: O(1).
    /// Deterministic.
    public init(orbit: BoundedOrbit, stepTravel: Double) {
        self.gesture = TwistControlGesture<ID>(orbit: orbit, stepTravel: stepTravel)
    }

    /// The bounded camera orbit of the gesture.
    ///
    /// Range: always within its limits. Cost: O(1). Deterministic.
    public var orbit: BoundedOrbit { gesture.orbit }

    /// Rebuilds the gesture over `orbit` with the same step travel (a re-framed view). Any touch state the gesture
    /// held is dropped; the session's pointers, flags and pending turn are kept. Callers re-frame only between touches.
    ///
    /// Range: any orbit. Cost: O(1). Deterministic.
    public mutating func rebuild(orbit: BoundedOrbit) {
        gesture = TwistControlGesture<ID>(orbit: orbit, stepTravel: gesture.stepTravel)
    }

    /// Runs one pointer event through the gesture (step 3 of the file header). `usable` false (a snapshot or state of
    /// another level) first clears the pending turn and `twisting`, and with a pointer already down sets
    /// `suppressed` and makes the gesture inert. A `began` adds the pointer before the gesture runs; an `ended` or
    /// `cancelled` removes it after. `target` and `ended` go unchanged to
    /// ``TwistControlGesture/handle(_:viewport:target:ended:)``. A non-finite location or timestamp changes nothing and
    /// returns an empty output (games filter it earlier).
    ///
    /// Range: any event. Cost: O(1) plus the gesture and at most one `target` call. Deterministic.
    public mutating func handle(_ event: PointerEvent, viewport: Vec2, usable: Bool, ended: Bool,
                                target: () -> TwistTarget<ID>) -> TwistGestureOutput<ID> {
        guard event.location.isFinite, event.timestamp.isFinite else { return TwistGestureOutput() }
        if !usable {
            pending = nil
            twisting = false
            if !pointers.isEmpty {
                suppressed = true
                gesture.makeInert()
            }
        }
        if event.phase == .began { pointers.insert(event.id) }
        let result: TwistGestureOutput<ID> = gesture.handle(event, viewport: viewport, target: target, ended: ended)
        if event.phase == .ended || event.phase == .cancelled { pointers.remove(event.id) }
        return result
    }

    /// Advances the gesture's time-based transitions (the tap and double-tap timeouts) to `now`; a non-finite time
    /// returns an empty output and changes nothing. The game applies the events (no ``settle()`` is needed: the
    /// pointer set is unchanged).
    ///
    /// Range: any time. Cost: O(1) plus the gesture. Deterministic.
    public mutating func time(now: Double) -> TwistGestureOutput<ID> {
        gesture.time(now: now)
    }

    /// A system cancel: the gesture cancels (a twist yields `.discardPending`, a camera gesture stops where it is), a
    /// twist's pending turn is cleared and every pointer is forgotten. The game applies the events, drops any action,
    /// then calls ``settle()`` (which resets `twisting` and `suppressed`).
    ///
    /// Range: any time. Cost: O(1). Deterministic.
    public mutating func cancel() -> TwistGestureOutput<ID> {
        let result: TwistGestureOutput<ID> = gesture.cancel()
        if twisting { pending = nil }
        pointers = []
        return result
    }

    /// Ends the bookkeeping of one input (step 5 of the file header): with no pointer down, `suppressed` and
    /// `twisting` become false; otherwise nothing changes.
    ///
    /// Range: any time. Cost: O(1). Deterministic.
    public mutating func settle() {
        if pointers.isEmpty {
            suppressed = false
            twisting = false
        }
    }

    /// The `.pending(control, steps)` arm, after the game's own checks: the pending turn becomes (control, steps), or
    /// nil for 0 steps, and the twist owns it (`twisting` true).
    ///
    /// Range: any control and count. Cost: O(1). Deterministic.
    public mutating func pend(_ control: ID, steps: Int) {
        pending = steps == 0 ? nil : TwistPendingTurn<ID>(control: control, steps: steps)
        twisting = true
    }

    /// The start of the `.commit` arm: the pending turn and `twisting` clear; returns true when the commit may still
    /// send an action (the touch is not suppressed). The game adds its own checks (one action per input, a valid
    /// control) after.
    ///
    /// Range: any time. Cost: O(1). Deterministic.
    public mutating func takeCommit() -> Bool {
        twisting = false
        pending = nil
        return !suppressed
    }

    /// The `.discardPending` arm (and any input that forgets a pending turn without a move): the pending turn and
    /// `twisting` clear.
    ///
    /// Range: any time. Cost: O(1). Deterministic.
    public mutating func discardPending() {
        pending = nil
        twisting = false
    }

    /// Ends the sweep or press in progress because a key, button or accessibility command is about to run: a pending
    /// turn that the twist owns is discarded, and the gesture is inert until every pointer lifts, so the release sends
    /// nothing. A pending turn set by a keyboard path (`twisting` false) is kept; a camera drag or pinch goes on. A
    /// press on empty space or on a blocker is not ended: the lift of a tap on empty space still clears the selection
    /// and any pending turn, and that of a tap on a blocker changes nothing.
    ///
    /// Range: any time; with no touch it changes nothing. Cost: O(1). Deterministic.
    public mutating func endForCommand() {
        if twisting { discardPending() }
        gesture.makeInert()
    }

    /// The shared part of a game's `choose`: a pending turn that `keeping` does not keep (it belongs to another part
    /// than the one chosen) is discarded with `twisting`; the game then stores its selection. With nothing pending,
    /// `keeping` is not called.
    ///
    /// Range: any closure. Cost: O(1) plus one `keeping` call. Deterministic.
    public mutating func choose(keeping: (TwistPendingTurn<ID>) -> Bool) {
        if let current = pending, !keeping(current) {
            pending = nil
            twisting = false
        }
    }
}
