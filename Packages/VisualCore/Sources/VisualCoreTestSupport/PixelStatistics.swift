// PixelStatistics.swift — feature R03-G06-06 T-R03G0606-039 (agent S) (CLAUDE.md rule 13). The pixel readings of the
// selection stills, lifted from the input tests' copies with the same arithmetic in the same order, so every reading
// and probe line is bit-identical:
//   - `encodedLuminance`: the mean of 0.2126 r + 0.7152 g + 0.0722 b over the sRGB-encoded bytes ÷ 255 (Gradient
//     Locksmith, Color Alchemy Spires, Harmonic Archipelago);
//   - `linearMean`: the mean linear colour, each byte decoded through `FlashCounter.decodeTable` (Color Alchemy
//     Spires, Harmonic Archipelago; Prism Symphony's closure computes the same piecewise decode per byte);
//   - `liftHueDistance`: the `HueReading` distance of the lift (linear mean with the highlight minus without it)
//     from the hue of a linear reference (the three games' copies; Harmonic Archipelago's look-parity `hue` and
//     `hueDistance` are the `HueReading` arithmetic).
// The readings take the RGBA bytes (4 per pixel, rows top down, as `StillImage.rgba`) so this pure module needs no
// renderer. A pixel whose bytes lie past the buffer is skipped. Test-only (rule R5): evidence, never shipped.
import Foundation

/// The mean readings of a set of pixels of an RGBA still (see the file header).
///
/// Cost: O(pixels) per reading. Deterministic: equal bytes and indices give equal readings.
public enum PixelStatistics {
    /// The mean sRGB-encoded luminance (Rec. 709 weights on the encoded channels, each byte ÷ 255) of the pixels
    /// `pixels` (indices y × width + x) of `rgba`; 0 when no listed pixel lies inside the buffer.
    ///
    /// Range: 0 … 1. Cost: O(pixels). Deterministic.
    public static func encodedLuminance(_ rgba: [UInt8], pixels: [Int]) -> Double {
        var sum: Double = 0
        var count: Int = 0
        for p in pixels {
            let o: Int = p * 4
            guard o + 2 < rgba.count else { continue }
            let r: Double = Double(rgba[o]) / 255
            let g: Double = Double(rgba[o + 1]) / 255
            let b: Double = Double(rgba[o + 2]) / 255
            sum += 0.2126 * r + 0.7152 * g + 0.0722 * b
            count += 1
        }
        return count == 0 ? 0 : sum / Double(count)
    }

    /// The mean linear colour of the pixels `pixels` of `rgba`, each sRGB-encoded byte decoded through
    /// `FlashCounter.decodeTable`; zero when no listed pixel lies inside the buffer.
    ///
    /// Range: each channel 0 … 1. Cost: O(pixels). Deterministic.
    public static func linearMean(_ rgba: [UInt8], pixels: [Int]) -> SIMD3<Double> {
        let table: [Double] = FlashCounter.decodeTable
        var sum: SIMD3<Double> = .zero
        var count: Int = 0
        for p in pixels {
            let o: Int = p * 4
            guard o + 2 < rgba.count else { continue }
            sum += SIMD3<Double>(table[Int(rgba[o])], table[Int(rgba[o + 1])], table[Int(rgba[o + 2])])
            count += 1
        }
        return count == 0 ? .zero : sum / Double(count)
    }

    /// The hue distance in degrees of the lift over `pixels` — `linearMean(lit) − linearMean(plain)` — from the hue
    /// of `reference` (linear), or nil when either hue is undefined (`HueReading.hue` of a grey).
    ///
    /// Range: nil or 0 … 180. Cost: O(pixels). Deterministic.
    public static func liftHueDistance(plain: [UInt8], lit: [UInt8], pixels: [Int],
                                       reference: SIMD3<Double>) -> Double? {
        let lift: SIMD3<Double> = linearMean(lit, pixels: pixels) - linearMean(plain, pixels: pixels)
        guard let measured = HueReading.hue(lift), let wanted = HueReading.hue(reference) else { return nil }
        return HueReading.distance(measured, wanted)
    }
}
