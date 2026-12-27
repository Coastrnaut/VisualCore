# Contract: the VisualCore lifts of R03-G18-06

Two new files in `Packages/VisualCore`. Both are pure values: no clock, no random source, no UIKit, no GL. The names are
new; nothing with these names exists on 2026-12-27. Why: [research.md](../research.md) D1 and D2.

## L1 — `Sources/VisualCoreParameters/DrawnStatePacer.swift` (new)

The whole type, so that R03-G17-06 and R03-G19-06 can build on it. Import: none.

```swift
/// Spaces the changes of a drawn state: two changes are at least `spacing` frames apart, the newest wanted state wins.
/// Range: any equatable state. Cost: O(1) plus one comparison per frame. Deterministic: frame numbers only, no clock.
public struct DrawnStatePacer<State: Equatable & Sendable>: Equatable, Sendable {
    /// The least number of frames between two changes, ≥ 1.
    public let spacing: Int
    /// The state drawn last; nil before the first frame.
    public private(set) var drawn: State?
    /// The frame the interval is counted from: the last change, or the lower frame a restarted count began with.
    public private(set) var countedFrom: Int?
    /// The highest frame of the current count, to notice a restarted one.
    private var latest: Int?

    /// A pacer that has drawn nothing. A `spacing` below 1 is taken as 1. Cost: O(1).
    public init(spacing: Int = 10) {
        self.spacing = max(spacing, 1)
    }

    /// Whether a new state asked for at `frame` would be drawn on that frame. Changes nothing. Cost: O(1).
    public func isReady(at frame: Int) -> Bool {
        guard drawn != nil, let from = countedFrom, let latest else { return true }
        guard frame >= latest else { return false }
        let gap: (partialValue: Int, overflow: Bool) = frame.subtractingReportingOverflow(from)
        return gap.overflow || gap.partialValue >= spacing
    }

    /// The state to draw at `frame` when `wanted` is wanted now. Call once per drawn frame. Cost: O(1).
    @discardableResult
    public mutating func state(at frame: Int, wanted: State) -> State {
        let ready: Bool = isReady(at: frame)
        if let latest, frame < latest { countedFrom = frame }
        latest = frame
        if let drawn, drawn == wanted || !ready { return drawn }
        drawn = wanted
        countedFrom = frame
        return wanted
    }

    /// Notes that the caller itself drew `state` on `frame` (a frame of a blend), so the interval counts from there.
    /// It never waits: when a blend may begin is the caller's own rule. Cost: O(1).
    public mutating func record(_ state: State, at frame: Int) {
        drawn = state
        countedFrom = frame
        latest = frame
    }
}
```

Rules:

| Case | `state(at:wanted:)` | Count |
|---|---|---|
| first call | the wanted state | from this frame |
| wanted = drawn | the drawn state | unchanged |
| wanted ≠ drawn, fewer than `spacing` frames since the count began | the drawn state | unchanged |
| wanted ≠ drawn, at least `spacing` frames | the wanted state | from this frame |
| the same frame number again | as if no time had passed | unchanged |
| a lower frame number | the drawn state | afresh from this number |

- The caller asks once per drawn frame and gives the state it wants *now*. That makes the newest wanted state win, and
  the type needs no waiting state.
- After the last request the wanted state is drawn at most `spacing` frames later, if the caller keeps asking.
- `isReady(at:)` changes nothing. A replay or a hint asks it before it gives its next step.
- Frame numbers near `Int.max` or `Int.min` do not trap.

Users:

| Caller | `State` | Uses |
|---|---|---|
| Wavefront Weaver, here | `WeaveDrawnState` | `state(at:wanted:)`, `isReady(at:)`; `record(_:at:)` when a new level's drawing is taken |
| Photon Orchard, R03-G17-06 | its drawn setting with the selection | `state(at:wanted:)`, `isReady(at:)` |
| `TickPacer`, R03-G19-06 | what a cut shows: tick and setting | all; `record(_:at:)` on each frame of a step |

`TickPacer` holds one as a stored property. It begins a step by its own rule (a step that follows in the same
direction starts at once, so `isReady(at:)` is not asked), records the step's target on each of the step's frames, and
makes every cut through `state(at:wanted:)`. Step length, `turnRest` and the choice
between step and cut are its own.

Tests (`Tests/VisualCoreParametersTests/DrawnStatePacerTests.swift`, new), all by frame numbers:
1. first state at once; default spacing 10; a spacing of 0 or less acts as 1;
2. A → B at frame 9 waits, at frame 10 draws; A → B → C inside the wait draws C, once; A → B → A changes nothing;
3. 600 frames with a new state each: gaps at least 10, at most 6 changes in every window of 60, the last wanted state at
   most 10 frames after the last request; the same for a two-state scrub, a burst of undo and redo, and a replay that
   asks `isReady(at:)`;
4. the same frame twice; a lower frame; extreme frame numbers;
5. `record`: a 16-frame step, then a cut back to the first state waits 10 frames from the step's last frame;
6. two equal scripts give equal pacers.

## L2 — `Sources/VisualCoreScenes/CarrySession.swift` (new)

The state a game keeps round `CarryGesture`; the sibling of `TwistControlSession`.

```swift
import VisualCoreMath

/// The state a game keeps round `CarryGesture`: pointers, carryable source, carry and the suppressed rest of a touch.
/// Range: 1 … 2 pointers (more are ignored by the flow). Cost: O(1) besides the flow. Deterministic value state.
public struct CarrySession<Source: Hashable & Sendable, Target: Hashable & Sendable>: Sendable {
    /// A carry in progress: its source and the drop target under the finger, nil when there is none.
    public struct Carry: Sendable, Equatable {
        /// What is carried.
        public let source: Source
        /// The drop target under the finger, or nil: a release then sends nothing.
        public let hover: Target?

        /// A carry of `source` over `hover`. Cost: O(1).
        public init(source: Source, hover: Target?)
    }

    /// The shared carry flow; it owns the orbit.
    public var gesture: CarryGesture<Source, Target>
    /// The pointers down now.
    public private(set) var pointers: Set<Int> = []
    /// Whether the rest of the current touch sends nothing (``forget()`` ran in it, or an unusable event).
    public private(set) var suppressed: Bool = false
    /// The carryable source the current touch went down on, or nil.
    public private(set) var source: Source?
    /// The carry in progress, or nil.
    public private(set) var carry: Carry?

    /// A session over `orbit` with no touch and no carry. Cost: O(1).
    public init(orbit: BoundedOrbit)

    /// The bounded camera orbit of the flow. Cost: O(1).
    public var orbit: BoundedOrbit { gesture.orbit }

    /// Whether `event` begins a touch: a usable `began` while no pointer is down. Cost: O(1).
    public func beginsTouch(_ event: PointerEvent) -> Bool

    /// Frames the orbit for `viewport` between touches; nothing with a pointer down or an unchanged aspect. O(1).
    public mutating func reframe(framer: inout SphereFramer, viewport: Vec2)

    /// Runs one pointer event: forgets what is stale when `usable` is false, follows the pointers and keeps the carry.
    /// `dropTarget` is asked only for a carryable source. Non-finite events give an empty output. Cost: the flow's.
    public mutating func handle(_ event: PointerEvent, viewport: Vec2, usable: Bool, ended: Bool,
                                target: () -> CarryTarget<Source>,
                                dropTarget: (Source, Vec2) -> Target?) -> CarryGestureOutput<Source, Target>

    /// Runs the flow's time-based transitions up to `now`. Cost: the flow's.
    public mutating func time(now: Double) -> CarryGestureOutput<Source, Target>

    /// Ends every touch without a drop; the caller applies the events, then calls ``settle()``. Cost: O(1).
    public mutating func cancel() -> CarryGestureOutput<Source, Target>

    /// Resets the per-touch values once no pointer is down. Call it after the events were applied. Cost: O(1).
    public mutating func settle()

    /// Drops the carry and, with a pointer down, makes the rest of that touch inert: another level arrived, or the game
    /// runs a command. A camera drag or pinch goes on. Cost: O(1).
    public mutating func forget()
}
```

The order a caller keeps, for one event:
1. `beginsTouch(event)`: call `reframe(framer:viewport:)`, keep the snapshot and its pickables, compute the camera;
2. `handle(…)`: inside, in this order: forget when not usable; a new touch clears `source`; the pointer is added; the
   flow runs once; `source` takes over a `.source` target; the pointer is removed on `ended` or `cancelled`; `carry`
   follows the events;
3. apply the events in order; read `suppressed` before acting;
4. `settle()`.

After `time(now:)` nothing has to be settled. After `cancel()` apply the events, then `settle()`.

`forget()` is the one call that ends a carry from outside the flow. It sets `carry` and `source` to nil and, with a
pointer down, sets `suppressed` and calls `gesture.makeInert()`. Without the last call a release would still give
`.drop` on the last hover. Wavefront Weaver calls it before every command; Spires calls it, as today, for a
snapshot or state of another level, and since the repair below before every command too.

- `dropTarget` gets the held source and the finger. It is asked at the carry start and on every carrying move, never
  without a source.
- `carry` is nil after a drop, a cancel and a forget. A game that needs the last hover at a drop takes it from the
  event.
- `gesture` is settable, as in `TwistControlSession`, so that a game can call `gesture.resetView()`.

Tests (`Tests/VisualCoreScenesTests/CarrySessionTests.swift`, new): a carry with two targets and a drop; a release
without a target; a second finger; a cancelled pointer; `cancel()`; an unusable event in a touch (rest inert, nothing
sent, next touch normal); `forget()` during a carry and during a press (the release gives no drop and no selection, the
orbit stays, the next touch is normal), during a camera drag (it goes on) and between touches; `dropTarget` never asked
for a blocker; non-finite events; reframing only between touches; `carry` equal to a value rebuilt from the events.

## L3 — `SceneAnnouncements.finished` (one constant, `SteppedControls.swift`)

```swift
    /// An action after a solved level whose rules refuse undo and restart: "Solved — this level is finished".
    public static let finished: String = "Solved \u{2014} this level is finished"
```

The shared `solved` says "undo or restart to keep playing". Wavefront Weaver, Pendulum Timeglass, Time-Lock Labyrinth
and Phase Garden refuse both after the end, so that sentence would promise what the rules deny. The four use `finished`;
`solved` stays for the games whose rules allow undo then. (Lead ruling at analyze, 2026-12-27.)

## Adoption by Color Alchemy Spires (same commit)

The replacement table is research D2. Unchanged: every public declaration of the game, `SpireCarry`, `picks`, every
text, every test file, and the pinned digest `3fdf601906bcd034f621172ebd7c26224def89a75b82092504911c30be341ffc`
(`ColorAlchemySpiresInteractionTests.swift:96`). `carryValue` becomes a computed value, so tests that read it compile as
before. The package manifest is rewritten in the same commit.

**Repair commit, after the adoption.** (Corrected at tasks, 2026-12-27.) Today an undo, a restart or any other command
during a carry in Spires does not stop the drop (F1). The adoption commit keeps that behaviour, so the pinned digest
proves the lift. The next commit adds `session.forget()` as the first line of `command` and of the accessibility path,
and one test in `ColorAlchemySpiresInteractionTests`: a carry, then undo, then the release sends the undo and no drop.
The test is `commandDuringACarrySendsNoDrop`. It must fail once before the repair: the run-check `spires-undo-red` (row
43) runs it alone and stays on record as a failed attempt. If it passes, the fault does not exist and the lead decides
before the repair. The pinned digest must stay; if it moves, the repair stops and is reported.

## API baseline

`docs/api/visualcore-public-api.txt` gains 19 lines, 8 of L1, 10 of L2 and 1 of L3, and loses none. The baseline is a
set: the
other 9 public declarations of L2 have the text of existing lines of VisualCoreScenes. The count is recorded at row 17.
The window for this commit opens after the reference rows of R03-G17-06 are green. (Corrected at tasks, 2026-12-27.)
