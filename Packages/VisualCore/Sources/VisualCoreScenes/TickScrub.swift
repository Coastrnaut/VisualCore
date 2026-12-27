// TickScrub — feature R03-G19-06 T-R03G1906-006 (contract
// specs/r03-g19-06-touch-and-spatial-interaction/contracts/shared.md §2; research D7). A finger that is drawn along a
// time axis gives signed steps (`SteppedDrag`); this value turns them into a tick between 0 and the last one. The steps
// stay unclamped, so a drag that went too far comes back over the same way, and 0 steps are the start again. First used
// by Pendulum Timeglass. Pure value code: no clock, no randomness, no UIKit, no import.

/// A scrub in progress: the tick it began on and the signed steps of the drag since then.
/// Range: 0 ≤ `start` ≤ `last`, any number of steps. Cost: O(1). Deterministic: integers only, no clock.
public struct TickScrub: Equatable, Sendable {
    /// The tick the scrub began on and returns to when it is discarded, 0 … `last`. Cost: O(1). Deterministic.
    public let start: Int
    /// The last tick, ≥ 0. Cost: O(1). Deterministic.
    public let last: Int
    /// The signed steps of the drag since the start, unclamped. Cost: O(1). Deterministic.
    public private(set) var steps: Int

    /// The wanted tick: `start` + `steps`, clamped to 0 … `last`. Cost: O(1). Deterministic.
    public var tick: Int { Self.moved(start, by: steps, last: last) }

    /// A scrub at `start` with 0 steps; nil unless 0 ≤ `start` ≤ `last`. Cost: O(1). Deterministic.
    public init?(start: Int, last: Int) {
        guard start >= 0, start <= last else { return nil }
        self.start = start
        self.last = last
        steps = 0
    }

    /// Sets the steps counted since the start (a total, not an addition). Range: any. Cost: O(1). Deterministic.
    public mutating func move(to steps: Int) {
        self.steps = steps
    }

    /// `tick` moved by `steps` and clamped to 0 … `last`, saturating; a `last` below 0 is taken as 0.
    /// Range: any three numbers. Cost: O(1). Deterministic.
    public static func moved(_ tick: Int, by steps: Int, last: Int) -> Int {
        let end: Int = max(last, 0)
        let sum: (partialValue: Int, overflow: Bool) = tick.addingReportingOverflow(steps)
        if sum.overflow { return steps > 0 ? end : 0 }
        return min(max(sum.partialValue, 0), end)
    }
}
