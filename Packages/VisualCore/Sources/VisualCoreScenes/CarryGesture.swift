// CarryGesture — feature R03-G05-06 T-R03G0506-003/004 (agent A) (FR-R03G0506-001, -003, -005, -012; research D1;
// data-model.md §Shared; contract specs/r03-g05-06-touch-and-spatial-interaction/contracts/interaction.md
// §VisualCoreScenes). The touch-phase machine of a pick-up-and-drop scene, a sibling of `TwistControlGesture`: pointer
// events in, game-agnostic events out; the drop target under the finger is the one thing the twist flow cannot say.
//
// Every pointer event goes to one shared `GestureArbiter` over `GestureDeclaration.sceneDefaults` (pinch 4, double
// tap 3, tap 2, drag 1). The first `began` of a touch, while no pointer is down, asks the game once for a
// `CarryTarget`, and that target decides the whole gesture:
//   - `.source(s)`: a tap selects s; a drag (past the shared 10-point threshold) selects s and carries it: `.hover`
//     reports the game's drop target under the finger at carry start (possibly nil) and then only when it changes on
//     a move; release reports exactly one `.drop(s, t)` when the last hover t is not nil, else `.cancelCarry`; a
//     second pointer, a cancelled pointer or `cancel()` report `.cancelCarry` (the pinch then takes the camera);
//     while the game says the level has ended, the drag explains once instead and nothing is carried or orbited;
//   - `.blockedSource(s)`: a tap selects s; a drag reports `.blocked(s)` once and orbits;
//   - `.selectable(s)`: a tap selects s; a drag orbits; `.blocker`: a tap does nothing; a drag orbits;
//   - `.empty`: a tap clears the selection; a drag orbits; a double tap resets the view.
// A drag that does not carry orbits the bounded camera through `CameraGestureMap.standard` at π/600 rad per point; a
// pinch sets the distance within the limits; the camera never moves while carrying. A finished or cancelled carry, a
// pinch and an explanation stay inert until every pointer lifts. The game keeps the selection and the carry from the
// events, owns picking (`target` and `dropTarget`), the move a drop becomes, the texts and the preview. Non-finite
// locations and timestamps are ignored. Times come only from event timestamps and `time(now:)`: no clock, no
// randomness, no UIKit, so transcripts replay bit-identically.
// `resetView()` returns whether the orbit had moved: feature R03-G08-06 T-R03G0806-004 (agent A) (research D8,
// lift M2), replacing the moved-then-reset lines the input maps kept.
import VisualCoreMath

/// What the first touch-down of a gesture landed on, as the game reports it.
///
/// Range: any source id. Cost: O(1). Deterministic.
public enum CarryTarget<Source: Hashable & Sendable>: Sendable, Equatable {
    /// Something a tap selects and a drag carries.
    case source(Source)
    /// Something a tap selects but a drag may not carry: the drag reports `.blocked` once and orbits.
    case blockedSource(Source)
    /// A part a tap selects but a drag orbits past.
    case selectable(Source)
    /// A part a tap leaves alone and a drag orbits past.
    case blocker
    /// Empty space: a tap clears the selection, a drag orbits, a double tap resets the view.
    case empty
}

/// One thing a pointer event, a time step or a cancel produced, for the game to apply in order.
///
/// Range: at most one `.drop` per touch; `.hover` only while carrying, at carry start and on change. Cost: O(1).
/// Deterministic.
public enum CarryGestureEvent<Source: Hashable & Sendable, Target: Hashable & Sendable>: Sendable, Equatable {
    /// Select the source (a tap on it, or the start of its carry).
    case select(Source)
    /// The drop target under the finger of the carry in progress (nil: nowhere to drop).
    case hover(Target?)
    /// Drop the carried source on the target (once, on release over a non-nil target); the carry is over.
    case drop(Source, Target)
    /// A drag on a blocked source; the drag orbits instead.
    case blocked(Source)
    /// The carry ended without a drop (released over nothing, a second pointer, a cancelled pointer or `cancel()`).
    case cancelCarry
    /// Clear the selection (a tap on empty space).
    case clearSelection
    /// A carry was attempted while the level has ended: announce the game's explanation (once per gesture).
    case explain
}

/// What one input to the flow produced.
///
/// Range: `events` in arbiter order (empty for an ignored input). Cost: O(events). Deterministic.
public struct CarryGestureOutput<Source: Hashable & Sendable, Target: Hashable & Sendable>: Sendable, Equatable {
    /// The events, in the order the game applies them.
    public var events: [CarryGestureEvent<Source, Target>]
    /// True when the orbit moved or was reset by this input.
    public var cameraChanged: Bool

    /// An output with the given fields.
    ///
    /// Range: any values. Cost: O(1). Deterministic.
    public init(events: [CarryGestureEvent<Source, Target>] = [], cameraChanged: Bool = false) {
        self.events = events
        self.cameraChanged = cameraChanged
    }
}

/// The shared carry gesture flow of a pick-up-and-drop scene (see the file header).
///
/// Range: 1 … 2 pointers (more are ignored); any `Source` and `Target` ids. Cost: O(1) per event besides the arbiter,
/// plus the one `target` call at a touch-down and at most one `dropTarget` call per carrying move. Deterministic:
/// equal input sequences give equal outputs on every platform.
public struct CarryGesture<Source: Hashable & Sendable, Target: Hashable & Sendable>: Sendable {
    /// The phase of the current touch (data-model.md §Shared).
    enum Phase: Sendable, Equatable {
        /// No pointer down.
        case idle
        /// Down on the target of the touch; no drag recognised yet.
        case press
        /// A carry of `source` in progress; `hover` the drop target last reported.
        case carrying(source: Source, hover: Target?)
        /// A camera drag in progress (a drag off a source, or on a blocked source).
        case cameraDrag
        /// Two pointers: the pinch owns the camera; nothing carries until every pointer lifts.
        case pinch
        /// A carry attempted while the level has ended: the explanation was sent; nothing carries or orbits.
        case explaining
        /// A finished or cancelled carry, or a press made inert: nothing more selects, carries or orbits until every
        /// pointer lifts.
        case inert
    }

    /// The bounded camera orbit the drags, pinches and double taps move.
    ///
    /// Range: always inside its limits. Cost: O(1) to read. Deterministic.
    public internal(set) var orbit: BoundedOrbit

    /// The phase of the current touch.
    var phase: Phase = .idle
    /// The target the first `began` of the current touch reported.
    var downTarget: CarryTarget<Source> = .empty
    /// The pointers down, in touch-down order (finite locations only, at most two).
    var pointers: [Int] = []
    /// The shared arbiter that gives each touch one owner.
    var arbiter: GestureArbiter = GestureArbiter(GestureDeclaration.sceneDefaults)
    /// The shared camera map at π/600 rad per point (drag, pinch, double tap).
    var cameraMap: CameraGestureMap = CameraGestureMap.standard

    /// A flow at `orbit` with no touch in progress.
    ///
    /// Range: any orbit. Cost: O(1). Deterministic.
    public init(orbit: BoundedOrbit) {
        self.orbit = orbit
    }

    /// True while a carry is in progress (between its `.select` and its `.drop` or `.cancelCarry`).
    ///
    /// Range: Bool. Cost: O(1). Deterministic.
    public var isCarrying: Bool {
        if case .carrying = phase { return true }
        return false
    }

    /// Applies one pointer event (screen points, origin top left).
    ///
    /// `target` is called exactly once per touch, at the first `began` while no pointer is down, and never kept;
    /// later events of the touch use that target whatever they carry. `dropTarget` is called with the finger location
    /// at carry start and on every carrying move, and never kept; it is not called otherwise. `ended` is true while
    /// the game's level has ended (solved or failed); it is read only when a drag on a `.source` starts. `viewport` is
    /// not read by the flow (the game picks inside `target` and `dropTarget`); it keeps the call shape of the games'
    /// own `handle`. A non-finite location or timestamp is ignored: no closure is called and nothing changes.
    ///
    /// Range: any event. Cost: O(1) plus the arbiter, at most one `target` call and at most one `dropTarget` call.
    /// Deterministic.
    public mutating func handle(_ event: PointerEvent, viewport: Vec2, target: () -> CarryTarget<Source>,
                                dropTarget: (Vec2) -> Target?, ended: Bool) -> CarryGestureOutput<Source, Target> {
        guard event.location.isFinite, event.timestamp.isFinite else { return CarryGestureOutput() }
        var events: [CarryGestureEvent<Source, Target>] = []
        if event.phase == .began {
            if pointers.isEmpty {
                touchDown(target: target())
            } else if pointers.count < 2, !pointers.contains(event.id) {
                // A second pointer ends a carry without a drop and hands the camera to the pinch.
                if isCarrying { events.append(.cancelCarry) }
                phase = .pinch
            }
            if pointers.count < 2, !pointers.contains(event.id) { pointers.append(event.id) }
        }
        let before: BoundedOrbit = orbit
        for outcome in arbiter.handle(event) {
            process(outcome, event: event, dropTarget: dropTarget, ended: ended, events: &events)
        }
        if event.phase == .ended || event.phase == .cancelled {
            if event.phase == .cancelled, isCarrying {
                events.append(.cancelCarry)
                phase = .inert
            }
            pointers.removeAll { (id: Int) -> Bool in id == event.id }
            if pointers.isEmpty { endTouch() }
        }
        return CarryGestureOutput(events: events, cameraChanged: orbit != before)
    }

    /// Advances the arbiter's time-based transitions (the tap and double-tap timeouts) to `now`, a time on the same
    /// clock as the event timestamps. A non-finite time changes nothing.
    ///
    /// Range: any time. Cost: O(1) plus the arbiter. Deterministic.
    public mutating func time(now: Double) -> CarryGestureOutput<Source, Target> {
        guard now.isFinite else { return CarryGestureOutput() }
        let before: BoundedOrbit = orbit
        var events: [CarryGestureEvent<Source, Target>] = []
        for outcome in arbiter.tick(now: now) {
            process(outcome, event: nil, dropTarget: { (_: Vec2) -> Target? in nil }, ended: false, events: &events)
        }
        return CarryGestureOutput(events: events, cameraChanged: orbit != before)
    }

    /// A system cancel (incoming call, Control Centre, teardown): every pointer is forgotten, a carry ends with
    /// `.cancelCarry` and no drop, a camera gesture stops where it is.
    ///
    /// Range: any time. Cost: O(1). Deterministic.
    public mutating func cancel() -> CarryGestureOutput<Source, Target> {
        let before: BoundedOrbit = orbit
        for outcome in arbiter.cancelAll() {
            if let kind = CameraGestureMap.kind(ofDeclaration: outcome.gesture) {
                cameraMap.apply(outcome, kind: kind, to: &orbit)
            }
        }
        var events: [CarryGestureEvent<Source, Target>] = []
        if isCarrying { events.append(.cancelCarry) }
        pointers = []
        endTouch()
        return CarryGestureOutput(events: events, cameraChanged: orbit != before)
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

    /// Makes a press on a source or a selectable part, or a carry in progress, inert with no event: nothing more
    /// selects, carries or orbits until every pointer lifts. A game calls it when a snapshot of another level arrives
    /// mid-touch (it clears its own selection and carry then); any other phase is unchanged.
    ///
    /// Range: any time. Cost: O(1). Deterministic.
    public mutating func makeInert() {
        switch phase {
        case .carrying:
            phase = .inert
        case .press:
            switch downTarget {
            case .source, .blockedSource, .selectable: phase = .inert
            case .blocker, .empty: break
            }
        case .idle, .cameraDrag, .pinch, .explaining, .inert:
            break
        }
    }

    // MARK: - Touch phases

    /// Enters the press phase of the target reported at the first `began` of a touch.
    private mutating func touchDown(target: CarryTarget<Source>) {
        downTarget = target
        phase = .press
    }

    /// Applies one arbiter outcome to the phase and the camera, appending the events it causes.
    private mutating func process(_ outcome: GestureOutcome, event: PointerEvent?, dropTarget: (Vec2) -> Target?,
                                  ended: Bool, events: inout [CarryGestureEvent<Source, Target>]) {
        switch outcome.gesture {
        case "drag":
            processDrag(outcome, event: event, dropTarget: dropTarget, ended: ended, events: &events)
        case "pinch":
            if isCarrying { events.append(.cancelCarry) }
            if outcome.phase == .began || outcome.phase == .changed { phase = .pinch }
            cameraMap.apply(outcome, kind: .pinch, to: &orbit)
        case "double":
            guard outcome.phase == .recognized, case .empty = downTarget else { return }
            cameraMap.apply(outcome, kind: .doubleTap, to: &orbit)
        case "tap":
            guard outcome.phase == .recognized else { return }
            switch downTarget {
            case .source(let source), .blockedSource(let source), .selectable(let source):
                guard phase == .press else { return }
                events.append(.select(source))
            case .empty:
                events.append(.clearSelection)
            case .blocker:
                break
            }
        default:
            break
        }
    }

    /// The drag outcomes: a carry (hover on change, one drop or cancel on release), a block, an explanation or a
    /// camera drag.
    private mutating func processDrag(_ outcome: GestureOutcome, event: PointerEvent?, dropTarget: (Vec2) -> Target?,
                                      ended: Bool, events: inout [CarryGestureEvent<Source, Target>]) {
        switch phase {
        case .press:
            guard outcome.phase == .began else { return }
            switch downTarget {
            case .source(let source):
                if ended {
                    phase = .explaining
                    events.append(.explain)
                    return
                }
                events.append(.select(source))
                let hover: Target? = finger(outcome, event: event).flatMap(dropTarget)
                events.append(.hover(hover))
                phase = .carrying(source: source, hover: hover)
            case .blockedSource(let source):
                events.append(.blocked(source))
                phase = .cameraDrag
                cameraMap.apply(outcome, kind: .drag, to: &orbit)
            case .selectable, .blocker, .empty:
                phase = .cameraDrag
                cameraMap.apply(outcome, kind: .drag, to: &orbit)
            }
        case .carrying(let source, let hover):
            switch outcome.phase {
            case .began, .changed:
                guard let location = finger(outcome, event: event) else { return }
                let next: Target? = dropTarget(location)
                if next != hover {
                    events.append(.hover(next))
                    phase = .carrying(source: source, hover: next)
                }
            case .ended:
                // The release drops on the last reported hover; the drag's own location does not move on a lift.
                if let hover {
                    events.append(.drop(source, hover))
                } else {
                    events.append(.cancelCarry)
                }
                phase = .inert
            case .cancelled:
                events.append(.cancelCarry)
                phase = .inert
            case .recognized:
                break
            }
        case .cameraDrag:
            if outcome.phase == .began || outcome.phase == .changed { phase = .cameraDrag }
            cameraMap.apply(outcome, kind: .drag, to: &orbit)
        case .idle, .pinch, .explaining, .inert:
            // Only let the camera map forget a drag the pinch took over.
            if outcome.phase == .cancelled { cameraMap.apply(outcome, kind: .drag, to: &orbit) }
        }
    }

    /// The finger location of a drag outcome (its first two values), else the event location, or nil when neither is
    /// available and finite.
    private func finger(_ outcome: GestureOutcome, event: PointerEvent?) -> Vec2? {
        if outcome.values.count >= 2 {
            let location: Vec2 = Vec2(outcome.values[0], outcome.values[1])
            if location.isFinite { return location }
        }
        if let event, event.location.isFinite { return event.location }
        return nil
    }

    /// Forgets the touch: back to idle with an empty target.
    private mutating func endTouch() {
        phase = .idle
        downTarget = .empty
    }
}
