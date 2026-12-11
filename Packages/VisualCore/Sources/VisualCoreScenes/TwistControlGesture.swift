// TwistControlGesture — feature R03-G03-06 T-R03G0306-004 (agent A) (FR-R03G0306-012; clarifications 6, 7; research
// D1; data-model.md §Shared; contract specs/r03-g03-06-touch-and-spatial-interaction/contracts/interaction.md
// §VisualCoreScenes). The touch-phase machine of a stepped-control scene, lifted from Ripple Clockwork's interaction
// (R03-G02-06) so Prism Symphony and Ripple Clockwork share it: pointer events in, game-agnostic events out.
//
// Every pointer event goes to one shared `GestureArbiter` over `GestureDeclaration.sceneDefaults` (pinch 4, double
// tap 3, tap 2, drag 1). The first `began` of a touch, while no pointer is down, asks the game once for a
// `TwistTarget`, and that target decides the whole gesture:
//   - `.control(c, twist:, limit:)` with limit ≥ 1: a tap selects c; a drag selects c and twists it: the travel is the
//     sum over the drag's moves of `RingTwist.travel(at:delta:)` (screen +x travel of the total offset when the twist
//     is nil), the pending count is `SteppedDrag.steps(travel:stepTravel:limit:)`, and release commits it once when it
//     is not 0; a second pointer, a cancelled pointer or `cancel()` discards it (the pinch then takes the camera);
//     while the game says the level has ended, the drag explains once instead and nothing is pending;
//   - `.control` with limit ≤ 0 (a fixed control): a tap selects c; a drag reports `.blocked(c)` once and orbits;
//   - `.selectable(c)`: a tap selects c; a drag orbits; `.blocker`: a tap does nothing; a drag orbits;
//   - `.empty`: a tap clears the selection and discards the pending count; a drag orbits; a double tap resets the view.
// A drag orbits the bounded camera through `CameraGestureMap.standard` at π/600 rad per point; a pinch sets the
// distance within the limits. A finished or cancelled twist, a pinch and an explanation stay inert until every pointer
// lifts. The game keeps the selection and the pending count from the events, owns picking (including the rule that a
// finger down within the touch radius of the twist centre reads no twist: it passes `twist: nil`), the action a commit
// becomes, the texts and the preview. Non-finite locations and timestamps are ignored. Times come only from event
// timestamps and `time(now:)`: no clock, no randomness, no UIKit, so transcripts replay bit-identically.
// `resetView()` returns whether the orbit had moved: feature R03-G08-06 T-R03G0806-004 (agent A) (research D8,
// lift M2), replacing the moved-then-reset lines the input maps kept.
import VisualCoreMath

/// What the first touch-down of a gesture landed on, as the game reports it.
///
/// Range: any control id; `limit` ≥ 1 is the step clamp ±limit, `limit` ≤ 0 marks a fixed control. Cost: O(1).
/// Deterministic.
public enum TwistTarget<Control: Hashable & Sendable>: Sendable, Equatable {
    /// A control a drag twists: `twist` is its ring twist (nil: screen +x travel), `limit` the step clamp (≤ 0: fixed).
    case control(Control, twist: RingTwist?, limit: Int)
    /// A part a tap selects but a drag orbits past.
    case selectable(Control)
    /// A part a tap leaves alone and a drag orbits past.
    case blocker
    /// Empty space: a tap clears the selection, a drag orbits, a double tap resets the view.
    case empty
}

/// One thing a pointer event, a time step or a cancel produced, for the game to apply in order.
///
/// Range: `.pending` counts within ±limit (0: nothing pending); `.commit` counts ≠ 0 within ±limit, at most one per
/// touch. Cost: O(1). Deterministic.
public enum TwistGestureEvent<Control: Hashable & Sendable>: Sendable, Equatable {
    /// Select the control (a tap on it, or the start of its twist).
    case select(Control)
    /// The pending step count of the control's twist: at twist start and on every later twisting outcome (a drag move
    /// or a release at 0 steps); 0 means nothing pending.
    case pending(Control, Int)
    /// Apply the twist's final step count (≠ 0) once; nothing is pending afterwards.
    case commit(Control, Int)
    /// A drag on a fixed control (limit ≤ 0); the drag orbits instead.
    case blocked(Control)
    /// Forget the pending count without applying it.
    case discardPending
    /// Clear the selection (a tap on empty space).
    case clearSelection
    /// A twist was attempted while the level has ended: announce the game's explanation (once per gesture).
    case explain
}

/// What one input to the flow produced.
///
/// Range: `events` in arbiter order (empty for an ignored input). Cost: O(events). Deterministic.
public struct TwistGestureOutput<Control: Hashable & Sendable>: Sendable, Equatable {
    /// The events, in the order the game applies them.
    public var events: [TwistGestureEvent<Control>]
    /// True when the orbit moved or was reset by this input.
    public var cameraChanged: Bool

    /// An output with the given fields.
    ///
    /// Range: any values. Cost: O(1). Deterministic.
    public init(events: [TwistGestureEvent<Control>] = [], cameraChanged: Bool = false) {
        self.events = events
        self.cameraChanged = cameraChanged
    }
}

/// The shared twist-control gesture flow of a stepped-control scene (see the file header).
///
/// Range: 1 … 2 pointers (more are ignored); any `Control` id. Cost: O(1) per event besides the arbiter, plus the
/// one `target` call at a touch-down. Deterministic: equal input sequences give equal outputs on every platform.
public struct TwistControlGesture<Control: Hashable & Sendable>: Sendable {
    /// The phase of the current touch (data-model.md §Shared).
    enum Phase: Sendable, Equatable {
        /// No pointer down.
        case idle
        /// Down on `control`; `limit` nil for a `.selectable` part (a drag orbits), ≤ 0 for a fixed control, `down`
        /// the touch-down point and `twist` the ring twist (nil: screen +x travel).
        case controlPress(control: Control, limit: Int?, down: Vec2, twist: RingTwist?)
        /// A twist of `control` in progress: `travel` so far, `last` the drag translation already counted, `steps`
        /// the pending count last reported.
        case twisting(control: Control, limit: Int, down: Vec2, twist: RingTwist?, travel: Double, last: Vec2,
                      steps: Int)
        /// Down on a blocker or empty space; a drag orbits.
        case press
        /// A camera drag in progress.
        case cameraDrag
        /// Two pointers: the pinch owns the camera; nothing twists until every pointer lifts.
        case pinch
        /// A twist attempted while the level has ended: the explanation was sent; nothing twists.
        case explaining
        /// A finished or cancelled twist, or a press made inert: nothing more twists or orbits until every pointer
        /// lifts.
        case inert
    }

    /// The bounded camera orbit the drags, pinches and double taps move.
    ///
    /// Range: always inside its limits. Cost: O(1) to read. Deterministic.
    public internal(set) var orbit: BoundedOrbit
    /// Twist travel per pending step, points of arc.
    ///
    /// Range: as given; a value that is not finite and positive gives a pending count of 0 for every travel. Cost:
    /// O(1). Deterministic.
    public let stepTravel: Double

    /// The phase of the current touch.
    var phase: Phase = .idle
    /// The target the first `began` of the current touch reported.
    var downTarget: TwistTarget<Control> = .empty
    /// The pointers down, in touch-down order (finite locations only, at most two).
    var pointers: [Int] = []
    /// The shared arbiter that gives each touch one owner.
    var arbiter: GestureArbiter = GestureArbiter(GestureDeclaration.sceneDefaults)
    /// The shared camera map at π/600 rad per point (drag, pinch, double tap).
    var cameraMap: CameraGestureMap = CameraGestureMap.standard

    /// A flow at `orbit` with no touch in progress.
    ///
    /// Range: any orbit; `stepTravel` points of arc per step (games validate it, e.g. 8 … 64). Cost: O(1).
    /// Deterministic.
    public init(orbit: BoundedOrbit, stepTravel: Double) {
        self.orbit = orbit
        self.stepTravel = stepTravel
    }

    /// Applies one pointer event (screen points, origin top left).
    ///
    /// `target` is called exactly once per touch, at the first `began` while no pointer is down, and never kept;
    /// later events of the touch use that target whatever they carry. `ended` is true while the game's level has
    /// ended (solved or failed); it is read only when a drag on a twistable control starts. `viewport` is not read by
    /// the flow (the game picks inside `target`); it keeps the call shape of the games' own `handle`. A non-finite
    /// location or timestamp is ignored: `target` is not called and nothing changes.
    ///
    /// Range: any event. Cost: O(1) plus the arbiter and at most one `target` call. Deterministic.
    public mutating func handle(_ event: PointerEvent, viewport: Vec2, target: () -> TwistTarget<Control>,
                                ended: Bool) -> TwistGestureOutput<Control> {
        guard event.location.isFinite, event.timestamp.isFinite else { return TwistGestureOutput() }
        var events: [TwistGestureEvent<Control>] = []
        if event.phase == .began {
            if pointers.isEmpty {
                touchDown(event, target: target())
            } else if pointers.count < 2, !pointers.contains(event.id) {
                // A second pointer discards a twist (no commit) and hands the camera to the pinch.
                if case .twisting = phase { events.append(.discardPending) }
                phase = .pinch
            }
            if pointers.count < 2, !pointers.contains(event.id) { pointers.append(event.id) }
        }
        let before: BoundedOrbit = orbit
        for outcome in arbiter.handle(event) {
            process(outcome, event: event, ended: ended, events: &events)
        }
        if event.phase == .ended || event.phase == .cancelled {
            if event.phase == .cancelled, case .twisting = phase { events.append(.discardPending) }
            pointers.removeAll { (id: Int) -> Bool in id == event.id }
            if pointers.isEmpty { endTouch() }
        }
        return TwistGestureOutput(events: events, cameraChanged: orbit != before)
    }

    /// Advances the arbiter's time-based transitions (the tap and double-tap timeouts) to `now`, a time on the same
    /// clock as the event timestamps. A non-finite time changes nothing.
    ///
    /// Range: any time. Cost: O(1) plus the arbiter. Deterministic.
    public mutating func time(now: Double) -> TwistGestureOutput<Control> {
        guard now.isFinite else { return TwistGestureOutput() }
        let before: BoundedOrbit = orbit
        var events: [TwistGestureEvent<Control>] = []
        for outcome in arbiter.tick(now: now) {
            process(outcome, event: nil, ended: false, events: &events)
        }
        return TwistGestureOutput(events: events, cameraChanged: orbit != before)
    }

    /// A system cancel (incoming call, Control Centre, teardown): every pointer is forgotten, a twist ends with
    /// `.discardPending` and no commit, a camera gesture stops where it is.
    ///
    /// Range: any time. Cost: O(1). Deterministic.
    public mutating func cancel() -> TwistGestureOutput<Control> {
        let before: BoundedOrbit = orbit
        for outcome in arbiter.cancelAll() {
            if let kind = CameraGestureMap.kind(ofDeclaration: outcome.gesture) {
                cameraMap.apply(outcome, kind: kind, to: &orbit)
            }
        }
        var events: [TwistGestureEvent<Control>] = []
        if case .twisting = phase { events.append(.discardPending) }
        pointers = []
        endTouch()
        return TwistGestureOutput(events: events, cameraChanged: orbit != before)
    }

    /// Returns the orbit to the authored view (a "Reset view" command or key); the touch in progress is kept.
    /// Returns whether the orbit had moved before the reset (`BoundedOrbit.isMoved`), so a game can stay quiet when
    /// nothing changed (R03-G08-06 lift M2; callers that ignore it compile unchanged).
    ///
    /// Range: any time; true exactly when yaw, pitch or distance differed from the authored view. Cost: O(1).
    /// Deterministic.
    @discardableResult
    public mutating func resetView() -> Bool {
        let moved: Bool = orbit.isMoved
        orbit.reset()
        return moved
    }

    /// Makes a press on a control or a twist in progress inert with no event: nothing more selects, twists or
    /// orbits until every pointer lifts. Ripple Clockwork calls it when a snapshot of another level arrives
    /// mid-touch (it clears its own selection and pending turn then); any other phase is unchanged.
    ///
    /// Range: any time. Cost: O(1). Deterministic.
    public mutating func makeInert() {
        switch phase {
        case .controlPress, .twisting: phase = .inert
        case .idle, .press, .cameraDrag, .pinch, .explaining, .inert: break
        }
    }

    /// The travel of the twist in progress, or nil (for tests and previews). Cost: O(1).
    var twistTravel: Double? {
        if case .twisting(_, _, _, _, let travel, _, _) = phase { return travel }
        return nil
    }

    // MARK: - Touch phases

    /// Enters the phase of the target reported at the first `began` of a touch.
    private mutating func touchDown(_ event: PointerEvent, target: TwistTarget<Control>) {
        downTarget = target
        switch target {
        case .control(let control, let twist, let limit):
            phase = .controlPress(control: control, limit: limit, down: event.location, twist: twist)
        case .selectable(let control):
            phase = .controlPress(control: control, limit: nil, down: event.location, twist: nil)
        case .blocker, .empty:
            phase = .press
        }
    }

    /// Applies one arbiter outcome to the phase and the camera, appending the events it causes.
    private mutating func process(_ outcome: GestureOutcome, event: PointerEvent?, ended: Bool,
                                  events: inout [TwistGestureEvent<Control>]) {
        switch outcome.gesture {
        case "drag":
            processDrag(outcome, event: event, ended: ended, events: &events)
        case "pinch":
            if case .twisting = phase { events.append(.discardPending) }
            if outcome.phase == .began || outcome.phase == .changed { phase = .pinch }
            cameraMap.apply(outcome, kind: .pinch, to: &orbit)
        case "double":
            guard outcome.phase == .recognized, case .empty = downTarget else { return }
            cameraMap.apply(outcome, kind: .doubleTap, to: &orbit)
        case "tap":
            guard outcome.phase == .recognized else { return }
            switch downTarget {
            case .control(let control, _, _), .selectable(let control):
                guard case .controlPress = phase else { return }
                events.append(.select(control))
            case .empty:
                events.append(.clearSelection)
                events.append(.discardPending)
            case .blocker:
                break
            }
        default:
            break
        }
    }

    /// The drag outcomes: a twist (pending counts, one commit on release), a block, an explanation or a camera drag.
    private mutating func processDrag(_ outcome: GestureOutcome, event: PointerEvent?, ended: Bool,
                                      events: inout [TwistGestureEvent<Control>]) {
        switch phase {
        case .controlPress(let control, let limit, let down, let twist):
            guard outcome.phase == .began else { return }
            guard let limit, limit >= 1 else {
                // A selectable part has nothing to twist and a fixed control refuses once: the drag orbits.
                if limit != nil { events.append(.blocked(control)) }
                phase = .cameraDrag
                cameraMap.apply(outcome, kind: .drag, to: &orbit)
                return
            }
            if ended {
                phase = .explaining
                events.append(.explain)
                return
            }
            events.append(.select(control))
            let moved: (travel: Double, last: Vec2) = advance(outcome, event: event, down: down, twist: twist,
                                                              travel: 0, last: .zero)
            let steps: Int = pendingSteps(travel: moved.travel, limit: limit)
            phase = .twisting(control: control, limit: limit, down: down, twist: twist, travel: moved.travel,
                              last: moved.last, steps: steps)
            events.append(.pending(control, steps))
        case .twisting(let control, let limit, let down, let twist, let travel, let last, _):
            switch outcome.phase {
            case .began, .changed, .ended:
                let moved: (travel: Double, last: Vec2) = advance(outcome, event: event, down: down, twist: twist,
                                                                  travel: travel, last: last)
                let steps: Int = pendingSteps(travel: moved.travel, limit: limit)
                if outcome.phase == .ended {
                    // Every twisting outcome restates the count, so a pending step a command set meanwhile is
                    // replaced exactly as the per-game controllers did before the lift.
                    if steps != 0 {
                        events.append(.commit(control, steps))
                    } else {
                        events.append(.pending(control, 0))
                    }
                    phase = .inert
                } else {
                    events.append(.pending(control, steps))
                    phase = .twisting(control: control, limit: limit, down: down, twist: twist,
                                      travel: moved.travel, last: moved.last, steps: steps)
                }
            case .cancelled:
                events.append(.discardPending)
                phase = .inert
            case .recognized:
                break
            }
        case .press, .cameraDrag:
            if outcome.phase == .began || outcome.phase == .changed { phase = .cameraDrag }
            cameraMap.apply(outcome, kind: .drag, to: &orbit)
        case .idle, .pinch, .explaining, .inert:
            // Only let the camera map forget a drag the pinch took over.
            if outcome.phase == .cancelled { cameraMap.apply(outcome, kind: .drag, to: &orbit) }
        }
    }

    /// The twist travel after one drag outcome: with a ring twist, `travel` plus the tangential travel of the move
    /// since `last` at the finger; without one, the x component of the total offset. Returns the new travel and the
    /// translation now counted.
    private func advance(_ outcome: GestureOutcome, event: PointerEvent?, down: Vec2, twist: RingTwist?,
                         travel: Double, last: Vec2) -> (travel: Double, last: Vec2) {
        let finger: Vec2
        let translation: Vec2
        if outcome.values.count >= 4 {
            finger = Vec2(outcome.values[0], outcome.values[1])
            translation = Vec2(outcome.values[2], outcome.values[3])
        } else if let event {
            finger = event.location
            translation = event.location - down
        } else {
            return (travel, last)
        }
        guard finger.isFinite, translation.isFinite else { return (travel, last) }
        guard let twist else { return (translation.x, translation) }
        let step: Double = twist.travel(at: finger, delta: translation - last)
        return (step.isFinite ? travel + step : travel, translation)
    }

    /// The pending count of a twist travel: `SteppedDrag.steps` at the step travel, clamped to ±limit.
    private func pendingSteps(travel: Double, limit: Int) -> Int {
        SteppedDrag.steps(travel: travel, stepTravel: stepTravel, limit: limit)
    }

    /// Forgets the touch: back to idle with an empty target.
    private mutating func endTouch() {
        phase = .idle
        downTarget = .empty
    }
}
