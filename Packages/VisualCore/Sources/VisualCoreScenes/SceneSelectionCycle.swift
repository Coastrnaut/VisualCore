// SceneSelectionCycle — feature R03-G06-06 T-R03G0606-004 (agent A) (research D8, lift L3; contract
// specs/r03-g06-06-touch-and-spatial-interaction/contracts/interaction.md). The keyboard selection cycling of the
// stepped-dial games, lifted from Prism Symphony's, Harmonic Archipelago's and Ripple Clockwork's input maps (an
// ordered list of ids) and from Prism Symphony's, Harmonic Archipelago's, Harmonic Helix's and Color Alchemy Spires'
// input maps (a range 0 ..< count): forward moves to the next entry and back to the previous one, both wrapping; with
// no current entry (or one that is not among them) forward gives the first and back the last. Pure Int arithmetic;
// no clock, no randomness, no UIKit.

/// The next or previous entry of a selection cycle.
///
/// Range: see the two functions. Cost: O(1) for a range, O(entries) for a list. Deterministic.
public enum SceneSelectionCycle {
    /// The entry after (`forward`) or before `current` in `order`, wrapping at both ends.
    ///
    /// The position of `current` is its first index in `order`. When `current` is nil or not in `order`, forward
    /// gives the first entry and back the last.
    ///
    /// Range: nil for an empty `order`; otherwise an element of `order`. Cost: O(order). Deterministic.
    public static func next(in order: [Int], current: Int?, forward: Bool) -> Int? {
        guard let first = order.first, let last = order.last else { return nil }
        guard let current, let at = order.firstIndex(of: current) else { return forward ? first : last }
        if forward { return at + 1 < order.count ? order[at + 1] : first }
        return at > 0 ? order[at - 1] : last
    }

    /// The index after (`forward`) or before `current` in 0 ..< count, wrapping at both ends.
    ///
    /// When `current` is nil or outside 0 ..< count, forward gives 0 and back count − 1.
    ///
    /// Range: nil when `count` is below 1; otherwise 0 ..< count. Cost: O(1). Deterministic.
    public static func next(count: Int, current: Int?, forward: Bool) -> Int? {
        guard count >= 1 else { return nil }
        guard let current, current >= 0, current < count else { return forward ? 0 : count - 1 }
        if forward { return current + 1 < count ? current + 1 : 0 }
        return current > 0 ? current - 1 : count - 1
    }
}
