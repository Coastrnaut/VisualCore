// TwistGestureOutput+Start — feature R03-G07-06 T-R03G0706-004 (agent A) (research D8, lift L6; contract
// specs/r03-g07-06-touch-and-spatial-interaction/contracts/interaction.md §VisualCoreScenes). The twist-start test of
// a shared gesture output, lifted from Gradient Locksmith's `apply(_:state:tick:)` (a `.select` directly followed by
// `.pending` of the same control starts a twist and selects without reading the part; a tap's `.select` reads it) so
// Bessel Fountain does not copy it. Pure; no clock, no randomness, no UIKit.

extension TwistGestureOutput {
    /// True when `events[index]` is `.select(c)` and `events[index + 1]` is `.pending(c, _)` of the same control c:
    /// the start of a twist, which the flow reports as a select followed by its first pending count.
    ///
    /// Range: false for an index outside 0 ..< events.count − 1 (the last event included), for any other event at
    /// `index`, and for a following event that is not a pending count of the same control. Cost: O(1).
    /// Deterministic.
    public func startsTwist(at index: Int) -> Bool {
        guard index >= 0, index < events.count - 1 else { return false }
        guard case .select(let control) = events[index],
              case .pending(let next, _) = events[index + 1] else { return false }
        return next == control
    }
}
