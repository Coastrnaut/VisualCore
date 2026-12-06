// SteppedDrag+Nudge — feature R03-G06-06 T-R03G0606-037 (agent P2) (FR-R03G0606-012, FR-R03G0606-007; contract
// specs/r03-g06-06-touch-and-spatial-interaction/contracts/interaction.md). The keyboard and accessibility forms of a
// pending step count, lifted from the input maps of the stepped-dial games:
//   - `nudge`: → / ← (and accessibility increment / decrement) move a pending count by ±1, clamped to ±limit
//     (Prism Symphony, Harmonic Archipelago, Ripple Clockwork, Harmonic Helix);
//   - `place`: digit d brings a control at place i to place d (1-based), a pending count of (d − 1) − i, nothing for
//     a digit outside 1 … places (Prism Symphony, Harmonic Archipelago).
// Pure Int arithmetic; no clock, no randomness, no UIKit.

extension SteppedDrag {
    /// The pending count `current` moved by `delta` and clamped: min(max(current + delta, −limit), limit).
    ///
    /// The sum saturates at `Int.min` / `Int.max` instead of trapping. A `limit` of 0 always gives 0; a negative
    /// `limit` gives `limit` (the outer min wins), so callers pass limit ≥ 0 (places − 1 or steps − 1).
    ///
    /// Range: −limit … limit for limit ≥ 0. Cost: O(1). Deterministic.
    public static func nudge(_ current: Int, by delta: Int, limit: Int) -> Int {
        let (sum, overflow): (Int, Bool) = current.addingReportingOverflow(delta)
        let moved: Int = overflow ? (delta > 0 ? Int.max : Int.min) : sum
        return min(max(moved, -limit), limit)
    }

    /// The pending count that brings a control at place `current` (0-based) to the place of digit `digit` (1-based):
    /// (digit − 1) − current; nil when `digit` is below 1 or above `places`.
    ///
    /// A digit naming the current place gives 0 (the caller clears its pending count). `current` is not checked
    /// against `places`; the games pass a place of the level.
    ///
    /// Range: nil, or (digit − 1) − current with 1 ≤ digit ≤ places. Cost: O(1). Deterministic.
    public static func place(digit: Int, current: Int, places: Int) -> Int? {
        guard digit >= 1, digit <= places else { return nil }
        return (digit - 1) - current
    }
}
