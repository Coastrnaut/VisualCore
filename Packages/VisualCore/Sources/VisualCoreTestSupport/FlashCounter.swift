// FlashCounter.swift — feature R03-G05-05 T-R03G0505-007 (research D2): the flash counter of the lit still tests,
// lifted from the identical copies in Prism Symphony, Ripple Clockwork, Harmonic Helix and Harmonic Archipelago.
// Swings of at least `swing` between local extremes, each direction change ending a swing; a swing counts when its
// darker end is below `darker`; two counted swings are one flash. Test-only (rule R5): evidence, never shipped.
import Foundation

/// Counts luminance flashes in per-region series of rendered frames (research D2; the lit still tests' copies).
public enum FlashCounter {
    /// The linear value of each sRGB-encoded byte 0 … 255 (exact piecewise decode), as the copies' `decodeTable`;
    /// public so that other pixel measurements of the lit tests decode with the same table.
    public static let decodeTable: [Double] = {
        var table: [Double] = []
        table.reserveCapacity(256)
        for byte in 0..<256 {
            let c: Double = Double(byte) / 255
            table.append(c <= 0.04045 ? c / 12.92 : pow((c + 0.055) / 1.055, 2.4))
        }
        return table
    }()

    /// The flashes of one luminance series: swings of at least `swing` between local extremes, each direction
    /// change ending a swing; a swing counts when its darker end is below `darker`; the result is the counted
    /// swings divided by two (two counted swings are one flash). An empty series has 0.
    public static func flashes<S: Collection>(_ series: S, swing: Double = 0.1, darker: Double = 0.8) -> Int
        where S.Element == Double {
        guard let first = series.first else { return 0 }
        var low: Double = first
        var high: Double = first
        var direction: Int = 0
        var start: Double = first
        var extreme: Double = first
        var counted: Int = 0
        for value in series.dropFirst() {
            if direction == 0 {
                low = min(low, value)
                high = max(high, value)
                if value - low >= swing {
                    direction = 1
                    start = low
                    extreme = value
                } else if high - value >= swing {
                    direction = -1
                    start = high
                    extreme = value
                }
                continue
            }
            let extends: Bool = direction > 0 ? value > extreme : value < extreme
            if extends {
                extreme = value
            } else if abs(extreme - value) >= swing {
                if min(start, extreme) < darker { counted += 1 }
                start = extreme
                extreme = value
                direction = -direction
            }
        }
        if direction != 0, min(start, extreme) < darker { counted += 1 }
        return counted / 2
    }

    /// The most flashes of `series` in any `window` consecutive values; the flashes of the whole series when it is
    /// not longer than `window`.
    public static func mostInWindow(_ series: [Double], window: Int = 60, swing: Double = 0.1,
                                    darker: Double = 0.8) -> Int {
        guard series.count > window else { return flashes(series[...], swing: swing, darker: darker) }
        var worst: Int = 0
        for start in 0...(series.count - window) {
            worst = max(worst, flashes(series[start..<(start + window)], swing: swing, darker: darker))
        }
        return worst
    }

    /// Each whole `region` × `region` block's mean linear luminance of a top-down RGBA8 image, row-major
    /// ((height ÷ region) rows of (width ÷ region) blocks); partial blocks at the right and bottom are left out.
    public static func regionMeans(rgba: [UInt8], width: Int, height: Int, region: Int) -> [Double] {
        guard region > 0 else { return [] }
        let columns: Int = width / region
        let rows: Int = height / region
        var means: [Double] = []
        means.reserveCapacity(max(columns * rows, 0))
        for ry in 0..<max(rows, 0) {
            for rx in 0..<max(columns, 0) {
                var sum: Double = 0
                for y in (ry * region)..<((ry + 1) * region) {
                    for x in (rx * region)..<((rx + 1) * region) {
                        sum += linearLuminance(rgba: rgba, offset: (y * width + x) * 4)
                    }
                }
                means.append(sum / Double(region * region))
            }
        }
        return means
    }

    /// Rec. 709 luminance (0.2126, 0.7152, 0.0722) of the sRGB-decoded red, green and blue bytes at `offset`.
    public static func linearLuminance(rgba: [UInt8], offset: Int) -> Double {
        let r: Double = decodeTable[Int(rgba[offset])]
        let g: Double = decodeTable[Int(rgba[offset + 1])]
        let b: Double = decodeTable[Int(rgba[offset + 2])]
        return 0.2126 * r + 0.7152 * g + 0.0722 * b
    }
}
