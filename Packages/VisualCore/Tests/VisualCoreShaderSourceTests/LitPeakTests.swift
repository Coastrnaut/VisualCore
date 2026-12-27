// LitPeakTests — feature R04-F05 T-R04F05-021 (agent C) (FR-R04F05-008; contracts/shaders.md §P5; written before the
// source). The peak cap of a lit colour: the largest channel ends at or below the cap, the ratios of the channels stay,
// a colour under the cap is returned bit for bit, and a cap that is negative or not finite gives black. Explicit types,
// plain loops, literals only.
import Testing
import VisualCoreShaderSource

@Suite struct LitPeakTests {
    /// Linear colours: the seven full hues, dim and bright mixtures, black.
    private static let colours: [SIMD3<Double>] = [
        SIMD3<Double>(1, 0, 0), SIMD3<Double>(0, 1, 0), SIMD3<Double>(0, 0, 1), SIMD3<Double>(1, 1, 0),
        SIMD3<Double>(0, 1, 1), SIMD3<Double>(1, 0, 1), SIMD3<Double>(1, 1, 1), SIMD3<Double>(2, 1, 0.5),
        SIMD3<Double>(0.2, 0.1, 0), SIMD3<Double>(0, 0, 3), SIMD3<Double>(0.31, 0.62, 0.17),
        SIMD3<Double>(900, 30, 7), SIMD3<Double>(0, 0, 0),
    ]
    /// Valid caps.
    private static let caps: [Double] = [0, 0.001, 0.25, 0.44, 1, 2.5, 1e6]

    /// The largest channel, written apart from the source.
    private static func largest(_ c: SIMD3<Double>) -> Double {
        var top: Double = c.x
        if c.y > top { top = c.y }
        if c.z > top { top = c.z }
        return top
    }

    @Test func peakStaysAtOrBelowTheCap() {
        for colour in Self.colours {
            for cap in Self.caps {
                let capped: SIMD3<Double> = LitShading.capPeak(colour, cap: cap)
                let peak: Double = Self.largest(capped)
                let before: Double = Self.largest(colour)
                #expect(peak <= cap * (1 + 1e-15), "\(colour) cap \(cap): \(peak)")
                // It ends at the cap when it was above, so the cap takes no more light than it must.
                let want: Double = before > cap ? cap : before
                #expect(abs(peak - want) <= 1e-12 * max(1, want), "\(colour) cap \(cap): \(peak)")
            }
        }
    }

    @Test func hueRatiosAreKept() {
        for colour in Self.colours {
            for cap in Self.caps where cap > 0 {
                let capped: SIMD3<Double> = LitShading.capPeak(colour, cap: cap)
                let xy: Double = capped.x * colour.y - capped.y * colour.x
                let yz: Double = capped.y * colour.z - capped.z * colour.y
                let zx: Double = capped.z * colour.x - capped.x * colour.z
                let limit: Double = 1e-14 * max(1, Self.largest(colour) * Self.largest(capped))
                #expect(abs(xy) <= limit, "\(colour) cap \(cap)")
                #expect(abs(yz) <= limit, "\(colour) cap \(cap)")
                #expect(abs(zx) <= limit, "\(colour) cap \(cap)")
            }
        }
        // Halved as a whole, not clamped per channel.
        #expect(LitShading.capPeak(SIMD3<Double>(2, 1, 0.5), cap: 1) == SIMD3<Double>(1, 0.5, 0.25))
    }

    @Test func coloursUnderTheCapAreUnchanged() {
        var seen: Int = 0
        for colour in Self.colours {
            for cap in Self.caps where cap > 1e-5 && Self.largest(colour) <= cap {
                let capped: SIMD3<Double> = LitShading.capPeak(colour, cap: cap)
                #expect(capped.x.bitPattern == colour.x.bitPattern, "\(colour) cap \(cap)")
                #expect(capped.y.bitPattern == colour.y.bitPattern, "\(colour) cap \(cap)")
                #expect(capped.z.bitPattern == colour.z.bitPattern, "\(colour) cap \(cap)")
                seen += 1
            }
        }
        #expect(seen > 20, "enough pairs lie under the cap: \(seen)")
    }

    @Test func badCapsGiveBlack() {
        let bad: [Double] = [-1, -1e-9, -.infinity, .infinity, .nan, 0]
        for colour in Self.colours {
            for cap in bad {
                #expect(LitShading.capPeak(colour, cap: cap) == SIMD3<Double>(0, 0, 0), "\(colour) cap \(cap)")
            }
        }
    }
}
