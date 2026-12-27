// DrawnStatePacer — feature R03-G18-06 T-R03G1806-004 (contract
// specs/r03-g18-06-touch-and-spatial-interaction/contracts/shared.md §L1; research D1). A picture that changes on every
// frame can flash; the round-three games therefore change a drawn state at most every tenth frame, six times in sixty
// frames, so a region brightens and darkens at most three times. The caller asks once per drawn frame and says what it
// wants now, so the newest wanted state wins and no waiting state is stored. First used by Wavefront Weaver and Photon
// Orchard; `TickPacer` (R03-G19-06) builds on it. Pure value code: no clock, no randomness, no UIKit, no import.

/// Spaces the changes of a drawn state: two changes are at least `spacing` frames apart, the newest wanted state wins.
/// Range: any equatable state. Cost: O(1) plus one comparison per frame. Deterministic: frame numbers only, no clock.
public struct DrawnStatePacer<State: Equatable & Sendable>: Equatable, Sendable {
    /// The least number of frames between two changes, ≥ 1. Cost: O(1) to read. Deterministic.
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
