// SceneAnnouncements+Numbers — feature R03-G07-06 T-R03G0706-004 (agent A) (research D8, lifts L3 and L4; contract
// specs/r03-g07-06-touch-and-spatial-interaction/contracts/interaction.md §VisualCoreScenes). The numbers of the
// spoken and shown texts: the typographic minus sign held by the input maps of Prism Symphony, Ripple Clockwork,
// Harmonic Archipelago and Harmonic Helix, the signed step count byte-equal in Prism Symphony's and Harmonic
// Archipelago's `signed(_:)`, and a fixed-decimal form for Bessel Fountain's readings (no earlier copy;
// `AssistiveStep.format` stays as it is: internal, ASCII "-"). `SceneAnnouncements` itself lives in
// SteppedControls.swift; this extension has its own file so that file keeps one writer. The decimal form prints
// through the POSIX formatter (nil locale), so the digits, the "." and the rounding do not follow the device's
// language or region. Pure; no clock, no randomness, no UIKit.
import Foundation

extension SceneAnnouncements {
    /// The typographic minus sign U+2212 ("−") of every negative number in a spoken or shown text.
    ///
    /// Range: fixed. Cost: O(1). Deterministic.
    public static let minusSign: String = "\u{2212}"

    /// A signed whole number: "+k" for k ≥ 0 ("+0", "+3") and ``minusSign`` followed by |k| below 0 ("−2"), byte-equal
    /// to Prism Symphony's and Harmonic Archipelago's `signed(_:)`.
    ///
    /// Range: every Int above `Int.min` (whose magnitude has no Int; as in the earlier copies it traps).
    /// Cost: O(digits). Deterministic.
    public static func signed(_ value: Int) -> String {
        value >= 0 ? "+\(value)" : minusSign + "\(-value)"
    }

    /// `value` with exactly `places` decimals ("1.25", "12.0"), independent of the current locale: ASCII digits, a
    /// "." separator, no grouping, ``minusSign`` for a negative value, and never a signed zero ("0.00" for −0 and for
    /// a small negative value that prints as zero); "?" for NaN and ±∞.
    ///
    /// The digits are `String(format: "%.<places>f", locale: nil, value)`: the exact binary value rounded to nearest,
    /// ties to even (1.25 at one place is "1.2", 0.5 at none is "0", while 0.15 at one place is "0.1" because the
    /// double nearest 0.15 lies below it).
    ///
    /// Range: any value; `places` is clamped to 0 … 6. Cost: O(digits). Deterministic.
    public static func decimal(_ value: Double, places: Int) -> String {
        guard value.isFinite else { return "?" }
        let count: Int = min(max(places, 0), 6)
        let text: String = String(format: "%.\(count)f", locale: nil, value)
        guard text.hasPrefix("-") else { return text }
        let magnitude: String = String(text.dropFirst())
        let zero: Bool = magnitude.allSatisfy { (character: Character) -> Bool in character == "0" || character == "." }
        return zero ? magnitude : minusSign + magnitude
    }
}
