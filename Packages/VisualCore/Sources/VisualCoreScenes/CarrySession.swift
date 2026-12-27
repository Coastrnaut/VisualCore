// CarrySession — feature R03-G18-06 T-R03G1806-006 (FR-R03G1806-001; research D2; contract
// specs/r03-g18-06-touch-and-spatial-interaction/contracts/shared.md §L2). The per-session state round the shared
// `CarryGesture` that Color Alchemy Spires kept and Wavefront Weaver needs too, the sibling of `TwistControlSession`:
// the flow (it owns the orbit), the pointers down, the carryable source of the touch, the carry in progress and the
// flag that the rest of a touch sends nothing.
//
// A game drives one pointer event in this order (the order Color Alchemy Spires had):
//   1. ``CarrySession/beginsTouch(_:)``: on a new touch it calls ``CarrySession/reframe(framer:viewport:)``, keeps the
//      snapshot shown and its pickables, and computes the picking camera;
//   2. ``CarrySession/handle(_:viewport:usable:ended:target:dropTarget:)``: input of another level (`usable` false)
//      forgets what is stale; a new touch clears the source; the pointer is added; the flow runs once; the source takes
//      over a `.source` target; a lifted or cancelled pointer is removed; the carry follows the events;
//   3. it applies the events in order and reads ``CarrySession/suppressed`` before it acts;
//   4. ``CarrySession/settle()``.
// After ``CarrySession/time(now:)`` nothing has to be settled; after ``CarrySession/cancel()`` the game applies the
// events, then settles. ``CarrySession/forget()`` is the one call that ends a carry from outside the flow. Clearing the
// carry alone is not enough: the flow drops at release on the hover it last reported. The game keeps its selection, its
// texts, its picking, its preview and the action a drop becomes. Pure value state: no clock, no randomness, no UIKit,
// so transcripts replay bit-identically.
import VisualCoreMath

/// The state a game keeps round `CarryGesture`: pointers, carryable source, carry and the suppressed rest of a touch.
///
/// Range: 1 … 2 pointers (more are ignored by the flow). Cost: O(1) per call besides the flow. Deterministic: equal
/// input sequences give equal states and outputs on every platform.
public struct CarrySession<Source: Hashable & Sendable, Target: Hashable & Sendable>: Sendable {
    /// A carry in progress: its source and the drop target under the finger, nil when there is none.
    ///
    /// Range: any source and target. Cost: O(1). Deterministic.
    public struct Carry: Sendable, Equatable {
        /// What is carried.
        public let source: Source
        /// The drop target under the finger, or nil: a release then sends nothing.
        public let hover: Target?

        /// A carry of `source` over `hover`; not checked. Cost: O(1). Deterministic.
        public init(source: Source, hover: Target?) {
            self.source = source
            self.hover = hover
        }
    }

    /// The shared carry flow; it owns the orbit. Games call `resetView()` on it directly.
    ///
    /// Range: any flow. Cost: O(1) to read. Deterministic.
    public var gesture: CarryGesture<Source, Target>
    /// The pointers down now, so the end of a touch is known (the flow keeps its own list of at most two).
    ///
    /// Range: the ids of the `began` events not yet ended or cancelled. Cost: O(1) to read. Deterministic.
    public private(set) var pointers: Set<Int> = []
    /// Whether the rest of the current touch sends nothing (``forget()`` ran in it, or an unusable event).
    ///
    /// Range: false between touches. Cost: O(1) to read. Deterministic.
    public private(set) var suppressed: Bool = false
    /// The carryable source the current touch went down on, or nil.
    ///
    /// Range: nil between touches and for a touch on anything else. Cost: O(1) to read. Deterministic.
    public private(set) var source: Source?
    /// The carry in progress, or nil: nil after a drop, a cancel and a ``forget()`` too. A game that needs the last
    /// hover at a drop takes it from the event.
    ///
    /// Range: nil unless the flow is carrying. Cost: O(1) to read. Deterministic.
    public private(set) var carry: Carry?

    /// A session over `orbit` with no touch and no carry.
    ///
    /// Range: any orbit. Cost: O(1). Deterministic.
    public init(orbit: BoundedOrbit) {
        self.gesture = CarryGesture<Source, Target>(orbit: orbit)
    }

    /// The bounded camera orbit of the flow.
    ///
    /// Range: always within its limits. Cost: O(1). Deterministic.
    public var orbit: BoundedOrbit { gesture.orbit }

    /// Whether `event` begins a touch: a `began` with a finite location and timestamp while no pointer is down. Ask
    /// before ``handle(_:viewport:usable:ended:target:dropTarget:)``, which adds the pointer.
    ///
    /// Range: any event. Cost: O(1). Deterministic.
    public func beginsTouch(_ event: PointerEvent) -> Bool {
        event.phase == .began && pointers.isEmpty && event.location.isFinite && event.timestamp.isFinite
    }

    /// Frames the orbit for the aspect of `viewport` between touches (`SphereFramer.reframe(_:viewport:pointersDown:)`)
    /// and rebuilds the flow over the result; with a pointer down, an unusable viewport or an unchanged aspect nothing
    /// changes.
    ///
    /// Range: any framer and viewport. Cost: O(1). Deterministic.
    public mutating func reframe(framer: inout SphereFramer, viewport: Vec2) {
        guard let orbit = framer.reframe(gesture.orbit, viewport: viewport, pointersDown: !pointers.isEmpty) else {
            return
        }
        gesture = CarryGesture<Source, Target>(orbit: orbit)
    }

    /// Runs one pointer event through the flow (step 2 of the file header) and keeps the pointers, the source and the
    /// carry in step. `usable` false (a snapshot or state of another level) first forgets what is stale, see
    /// ``forget()``. `target` and `ended` go unchanged to the flow, whose events come back unchanged. `dropTarget` gets
    /// the held source and the finger; it is asked at the carry start and on every carrying move, never without a
    /// carryable source. A non-finite location or timestamp asks nothing, changes nothing and gives an empty output.
    ///
    /// Range: any event. Cost: O(1) plus the flow, at most one `target` and at most one `dropTarget` call.
    /// Deterministic.
    public mutating func handle(_ event: PointerEvent, viewport: Vec2, usable: Bool, ended: Bool,
                                target: () -> CarryTarget<Source>,
                                dropTarget: (Source, Vec2) -> Target?) -> CarryGestureOutput<Source, Target> {
        guard event.location.isFinite, event.timestamp.isFinite else { return CarryGestureOutput() }
        if !usable { forget() }
        if beginsTouch(event) { source = nil }
        if event.phase == .began { pointers.insert(event.id) }
        let held: Source? = source
        var picked: CarryTarget<Source>?
        let result: CarryGestureOutput<Source, Target> = gesture.handle(event, viewport: viewport, target: {
            () -> CarryTarget<Source> in
            let found: CarryTarget<Source> = target()
            picked = found
            return found
        }, dropTarget: { (point: Vec2) -> Target? in
            guard let held else { return nil }
            return dropTarget(held, point)
        }, ended: ended)
        if let picked {
            if case .source(let found) = picked { source = found } else { source = nil }
        }
        if event.phase == .ended || event.phase == .cancelled { pointers.remove(event.id) }
        follow(result.events)
        return result
    }

    /// Runs the flow's time-based transitions (the tap and double-tap timeouts) up to `now`; a non-finite time changes
    /// nothing and gives an empty output. No ``settle()`` is needed: the pointers are unchanged.
    ///
    /// Range: any time. Cost: O(1) plus the flow. Deterministic.
    public mutating func time(now: Double) -> CarryGestureOutput<Source, Target> {
        let result: CarryGestureOutput<Source, Target> = gesture.time(now: now)
        follow(result.events)
        return result
    }

    /// A system cancel: every touch ends without a drop, the carry goes and every pointer is forgotten; a camera
    /// gesture stops where it is. The caller applies the events, then calls ``settle()``.
    ///
    /// Range: any time. Cost: O(1). Deterministic.
    public mutating func cancel() -> CarryGestureOutput<Source, Target> {
        let result: CarryGestureOutput<Source, Target> = gesture.cancel()
        carry = nil
        pointers = []
        return result
    }

    /// Resets ``suppressed`` and ``source`` once no pointer is down; otherwise nothing changes. Call it after the
    /// events were applied.
    ///
    /// Range: any time. Cost: O(1). Deterministic.
    public mutating func settle() {
        guard pointers.isEmpty else { return }
        suppressed = false
        source = nil
    }

    /// Drops the carry and, with a pointer down, makes the rest of that touch inert: another level arrived, or the game
    /// runs a command. The release then gives no drop and no selection. A camera drag or pinch goes on, and the lift of
    /// a tap on empty space still clears the selection (`CarryGesture.makeInert()`).
    ///
    /// Range: any time; with no carry and no touch it changes nothing. Cost: O(1). Deterministic.
    public mutating func forget() {
        carry = nil
        source = nil
        guard !pointers.isEmpty else { return }
        suppressed = true
        gesture.makeInert()
    }

    /// Keeps ``carry`` in step with the flow's events. Cost: O(events). Deterministic.
    private mutating func follow(_ events: [CarryGestureEvent<Source, Target>]) {
        for event in events {
            switch event {
            case .hover(let target):
                guard !suppressed, let source else { continue }
                carry = Carry(source: source, hover: target)
            case .drop, .cancelCarry:
                carry = nil
            case .select, .blocked, .clearSelection, .explain:
                continue
            }
        }
    }
}
