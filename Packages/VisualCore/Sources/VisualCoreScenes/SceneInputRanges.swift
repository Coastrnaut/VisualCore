// SceneInputRanges — feature R03-G05-06 T-R03G0506-005/006 (agent B; research D8; contract
// specs/r03-g05-06-touch-and-spatial-interaction/contracts/interaction.md). The input-setting ranges and their check,
// lifted from the four copies in `PrismSymphonyInputSettings`, `RippleClockworkInputSettings`,
// `ArchipelagoInputSettings` and `HelixInputSettings` (step travel 8 … 64 points, touch radius 22 … 44 points,
// highlight gain 0 … 1; a value is accepted when it is finite and inside its range), so the next game does not copy
// them. Each game keeps its own field order, typed errors and any range of its own (Helix's rim). Pure Double
// comparisons; no clock, no randomness, no UIKit.

/// The shared ranges of a scene's input settings and the check every setting passes.
///
/// Range: three closed ranges of Double. Cost: O(1). Deterministic.
public enum SceneInputRanges {
    /// The travel in points of one step of a stepped drag.
    ///
    /// Range: 8 … 64 points. Cost: O(1). Deterministic.
    public static let stepTravel: ClosedRange<Double> = 8...64

    /// The radius in points of a touch's pick area.
    ///
    /// Range: 22 … 44 points (44-point minimum touch target at the top). Cost: O(1). Deterministic.
    public static let touchRadius: ClosedRange<Double> = 22...44

    /// The gain of the selection highlight (see ``SelectionHighlight/strength(_:)``).
    ///
    /// Range: 0 … 1. Cost: O(1). Deterministic.
    public static let highlightGain: ClosedRange<Double> = 0...1

    /// Whether `value` is a valid setting for `range`: finite and contained (both ends included).
    ///
    /// Range: false for NaN, ±∞ and any value outside `range`. Cost: O(1). Deterministic.
    public static func check(_ value: Double, in range: ClosedRange<Double>) -> Bool {
        value.isFinite && range.contains(value)
    }
}
