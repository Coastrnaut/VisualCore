// LookEncoding — feature R03-G04-05 T-R03G0405-003 (agent A) (research D1; contracts/look.md). The canonical text of a
// look table: numbers as "%.17g" in the C locale (−0 is "-0"; non-finite values are "nan", "inf" and "-inf" so a
// refused value can still be logged), vectors as three numbers one space apart, lines as fields one space apart ending
// in one LF, and a digest that is the SHA-256 of the concatenated lines' UTF-8 as 64 lower-case hexadecimal digits.
// It lifts the private `number(_:)` and digest that Prism Symphony and Ripple Clockwork each hold, with equal text for
// equal numbers, so a later adoption keeps their digests. Foundation is imported for `String(format:)` only.
import Foundation

/// The canonical, locale-independent text encoding and digest of look tables (see the file header).
///
/// Range: any `Double`, including non-finite values, and any strings.
/// Cost: linear in the length of the text produced or hashed.
/// Deterministic: pure functions of their arguments; the same text and digest in every process and on every platform.
public enum LookEncoding {
    /// The shortest-round-trip-safe text of `value`: `String(format: "%.17g", value)` in the C locale.
    ///
    /// Range: any `Double`. Finite values (−0 written "-0") parse back with `Double(_:)` to the bit-equal value;
    /// NaN of either sign is "nan", +∞ is "inf" and −∞ is "-inf".
    /// Cost: one formatted conversion of at most 24 characters. Deterministic: no locale or global state is read.
    public static func number(_ value: Double) -> String {
        if value.isNaN { return "nan" }
        if value.isInfinite { return value < 0 ? "-inf" : "inf" }
        return String(format: "%.17g", value)
    }

    /// The three components of `value`, each as `number(_:)`, joined by one space.
    ///
    /// Range: any components, including non-finite ones. Cost: three `number(_:)` calls. Deterministic.
    public static func vector(_ value: SIMD3<Double>) -> String {
        number(value.x) + " " + number(value.y) + " " + number(value.z)
    }

    /// One encoded line: `fields` joined by one space, followed by one LF ("\n").
    ///
    /// Range: any fields; no field is escaped, so a field holding a space or LF is the caller's choice.
    /// An empty array gives "\n". Cost: linear in the total length. Deterministic.
    public static func line(_ fields: [String]) -> String {
        fields.joined(separator: " ") + "\n"
    }

    /// The SHA-256 of the UTF-8 of `lines` concatenated without separators, as 64 lower-case hexadecimal digits.
    ///
    /// Range: any lines; an empty array gives the SHA-256 of the empty string
    /// ("e3b0c442…b855"). Cost: one pure-Swift SHA-256 pass over the bytes (`StableHash.sha256Hex`), linear in length.
    /// Deterministic: equal on every process and platform.
    public static func digest(_ lines: [String]) -> String {
        StableHash.sha256Hex(Array(lines.joined().utf8))
    }
}
