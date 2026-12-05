// HueReading.swift — feature R03-G05-05 T-R03G0505-045: the HSV hue reading of the lit still tests, lifted from the
// identical `hue(_:)` and `hueDistance(_:_:)` copies in Prism Symphony, Ripple Clockwork and Harmonic Helix (same
// arithmetic in the same order, so every reading is bit-identical). Test-only (rule R5): evidence, never shipped.
import Foundation

/// The HSV hue of a colour and the circular distance of two hues, as the lit still tests measure them.
public enum HueReading {
    /// The span `max − min` of the channels at or below which a colour counts as grey (no hue): 1e-9.
    public static let greySpan: Double = 1e-9

    /// The HSV hue in degrees of `c`, or nil for a grey.
    ///
    /// - Parameter c: Any RGB triple (sRGB-encoded 0 … 1 or bytes 0 … 255; the hue does not depend on scale).
    /// - Returns: The hue in 0 ..< 360 (red 0, green 120, blue 240), or nil when `max − min ≤ greySpan`.
    /// - Complexity: O(1): no allocation, one division. Deterministic.
    public static func hue(_ c: SIMD3<Double>) -> Double? {
        let high: Double = max(c.x, max(c.y, c.z))
        let low: Double = min(c.x, min(c.y, c.z))
        let d: Double = high - low
        guard d > greySpan else { return nil }
        var h: Double
        if high == c.x {
            h = (c.y - c.z) / d
        } else if high == c.y {
            h = 2 + (c.z - c.x) / d
        } else {
            h = 4 + (c.x - c.y) / d
        }
        h *= 60
        if h < 0 { h += 360 }
        return h
    }

    /// The circular distance of two hues, degrees.
    ///
    /// - Parameters:
    ///   - a: A hue in degrees, any finite value (wraps modulo 360).
    ///   - b: A hue in degrees, any finite value (wraps modulo 360).
    /// - Returns: The shorter way round the circle, 0 … 180.
    /// - Complexity: O(1). Deterministic.
    public static func distance(_ a: Double, _ b: Double) -> Double {
        let d: Double = abs(a - b).truncatingRemainder(dividingBy: 360)
        return min(d, 360 - d)
    }
}
