// TickScrubSession — feature R03-G19-06, second lift (contract
// specs/r03-g19-06-touch-and-spatial-interaction/contracts/shared.md §4). What a controller with a time axis keeps round
// `TickScrub`: the tick its picture shall show, the scrub in progress, and the flag that a command ended the touch, so
// that the rest of it sends nothing. It holds no pointer and no flow: the caller ends its `TwistControlSession` itself
// and says whether a finger is down. First used by Pendulum Timeglass, then by Time-Lock Labyrinth. Pure value code: no
// clock, no randomness, no UIKit, no import.

/// The tick a picture shall show, moved by scrubs, and what a command leaves of the touch in progress.
/// Range: 0 ≤ `wantedTick` ≤ `last`, always. Cost: O(1) for every member. Deterministic.
public struct TickScrubSession: Equatable, Sendable {
    /// The last tick, ≥ 0. Cost: O(1). Deterministic.
    public let last: Int
    /// The tick the picture shall show, 0 … `last`. Cost: O(1). Deterministic.
    public private(set) var wantedTick: Int
    /// The scrub in progress, or nil. Cost: O(1). Deterministic.
    public private(set) var pending: TickScrub?
    /// Whether a command ended the touch in progress: the caller drops what the rest of it sends, but for the camera.
    /// Cost: O(1). Deterministic.
    public private(set) var isTouchEnded: Bool = false

    /// A session without a scrub at `tick`, clamped to 0 … `last`; a `last` below 0 is taken as 0. Range: any two
    /// numbers. Cost: O(1). Deterministic.
    public init(tick: Int, last: Int) {
        self.last = max(last, 0)
        wantedTick = TickScrub.moved(tick, by: 0, last: last)
    }

    /// A new touch begins with no other finger down: nothing of it is dropped. Range: any time. Cost: O(1).
    /// Deterministic.
    public mutating func touchBegan() {
        isTouchEnded = false
    }

    /// Moves the scrub to `steps` from its first tick, a total; the first call starts it at the wanted tick.
    /// Range: any number of steps. Cost: O(1). Deterministic.
    public mutating func move(to steps: Int) {
        guard var scrub = pending ?? TickScrub(start: wantedTick, last: last) else { return }
        scrub.move(to: steps)
        pending = scrub
        wantedTick = scrub.tick
    }

    /// Ends the scrub and keeps its tick; nothing without one. Range: any time. Cost: O(1). Deterministic.
    public mutating func keep() {
        pending = nil
    }

    /// Ends the scrub at the tick it began on; nothing without one. Range: any time. Cost: O(1). Deterministic.
    public mutating func discard() {
        guard let scrub = pending else { return }
        wantedTick = scrub.start
        pending = nil
    }

    /// The first step of a command: `discard()`, and with a finger down the rest of the touch is dropped.
    /// Range: any time; `isTouched` says whether a finger is down. Cost: O(1). Deterministic.
    public mutating func endForCommand(isTouched: Bool) {
        discard()
        if isTouched { isTouchEnded = true }
    }

    /// Shows `tick`, clamped to 0 … `last`; a scrub in progress ends there. Range: any tick. Cost: O(1). Deterministic.
    public mutating func show(_ tick: Int) {
        wantedTick = TickScrub.moved(tick, by: 0, last: last)
        pending = nil
    }
}
