// FieldRangeCheck — feature R03-G04-05 T-R03G0405-038 (CLAUDE.md rule 13). The "first non-finite field, then first
// out-of-range field, in declaration order" check that the four round-three looks and `GlowSetting` each wrote out,
// lifted so every refusal names the same field the same way.
import Foundation

/// Finds the first refused field of a list of named Double values.
///
/// Fields are checked in list order. Every function is O(n) in the number of fields and deterministic.
public enum FieldRangeCheck {
    /// The first field whose value is not finite (NaN or ±∞), or nil when every value is finite.
    public static func firstNonFinite(_ fields: [(String, Double)]) -> (field: String, value: Double)? {
        for (name, value) in fields where !value.isFinite {
            return (name, value)
        }
        return nil
    }

    /// The first field whose value lies outside its closed range, or nil when every value lies inside (a NaN value
    /// lies outside every range).
    public static func firstOutOfRange(_ fields: [(String, Double, ClosedRange<Double>)])
        -> (field: String, value: Double)? {
        for (name, value, range) in fields where !range.contains(value) {
            return (name, value)
        }
        return nil
    }

    /// The first non-finite field of the whole list, else the first out-of-range field, else nil: a non-finite value
    /// late in the list is reported before an out-of-range value early in it.
    public static func firstRefusal(_ fields: [(String, Double, ClosedRange<Double>)])
        -> (field: String, value: Double)? {
        firstNonFinite(fields.map { ($0.0, $0.1) }) ?? firstOutOfRange(fields)
    }
}
