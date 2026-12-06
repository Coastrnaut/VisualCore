// SceneInputRanges — feature R03-G05-06 T-R03G0506-005/006 (agent B; research D8; contract
// specs/r03-g05-06-touch-and-spatial-interaction/contracts/interaction.md). The input-setting ranges and their check,
// lifted from the four copies in `PrismSymphonyInputSettings`, `RippleClockworkInputSettings`,
// `ArchipelagoInputSettings` and `HelixInputSettings` (step travel 8 … 64 points, touch radius 22 … 44 points,
// highlight gain 0 … 1; a value is accepted when it is finite and inside its range), so the next game does not copy
// them. Each game keeps its own field order, typed errors and any range of its own (Helix's rim). Pure Double
// comparisons; no clock, no randomness, no UIKit.
//
// R03-G06-06 T-R03G0606-006 (agent B; research D8 lift L5; contract
// specs/r03-g06-06-touch-and-spatial-interaction/contracts/interaction.md): `firstRefusal(_:)`, the whole settings
// check (each field finite and inside its range, in field order) lifted from the settings inits of Prism Symphony,
// Ripple Clockwork and Color Alchemy Spires. Harmonic Archipelago checks every field's finiteness first and keeps
// its own body.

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

    // R03-G06-06 T-R03G0606-006 (agent B; research D8 lift L5): the settings check of Prism Symphony's, Ripple
    // Clockwork's and Color Alchemy Spires' settings inits (one ``check(_:in:)`` per field, in field order), so a
    // game's settings init reduces to one call and its own typed error.

    /// The first refused field of a settings check: the first (name, value), in array order, whose value fails
    /// ``check(_:in:)`` (not finite, or outside its range); nil when every field is valid. A field is judged whole
    /// before the next is looked at, so an out-of-range field is refused before a later non-finite one.
    ///
    /// Range: any fields (an empty list gives nil); the result is one of the given (name, value) pairs unchanged.
    /// Cost: O(fields). Deterministic.
    public static func firstRefusal(_ fields: [(name: String, value: Double, range: ClosedRange<Double>)])
        -> (name: String, value: Double)? {
        for field in fields where !check(field.value, in: field.range) {
            return (name: field.name, value: field.value)
        }
        return nil
    }
}
