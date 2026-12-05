// HueReadingTests — feature R03-G05-05 T-R03G0505-045 (agent L): the shared hue reading gives the hues of pure
// colours, nil for greys, the circular distance across 0/360, and the same bits as the lit still tests' old copies
// (Prism Symphony, Ripple Clockwork, Harmonic Helix) over a grid of colours and hue pairs.
import Foundation
import Testing
import VisualCoreTestSupport

@Suite struct HueReadingTests {
    @Test func pureColoursHaveTheirHues() {
        #expect(HueReading.hue(SIMD3<Double>(1, 0, 0)) == 0)
        #expect(HueReading.hue(SIMD3<Double>(1, 1, 0)) == 60)
        #expect(HueReading.hue(SIMD3<Double>(0, 1, 0)) == 120)
        #expect(HueReading.hue(SIMD3<Double>(0, 1, 1)) == 180)
        #expect(HueReading.hue(SIMD3<Double>(0, 0, 1)) == 240)
        #expect(HueReading.hue(SIMD3<Double>(1, 0, 1)) == 300)
        // Scale does not matter: bytes read the same hue as 0 … 1 values.
        #expect(HueReading.hue(SIMD3<Double>(0, 0, 255)) == 240)
    }

    @Test func greysHaveNoHue() {
        #expect(HueReading.hue(SIMD3<Double>(0, 0, 0)) == nil)
        #expect(HueReading.hue(SIMD3<Double>(0.5, 0.5, 0.5)) == nil)
        #expect(HueReading.hue(SIMD3<Double>(1, 1, 1)) == nil)
        #expect(HueReading.hue(SIMD3<Double>(0.5, 0.5, 0.5 + 1e-10)) == nil)
        #expect(HueReading.hue(SIMD3<Double>(0.5, 0.5, 0.5 + 1e-6)) != nil)
    }

    @Test func distanceWrapsAround() {
        #expect(HueReading.distance(10, 350) == 20)
        #expect(HueReading.distance(350, 10) == 20)
        #expect(HueReading.distance(0, 180) == 180)
        #expect(HueReading.distance(90, 90) == 0)
        #expect(HueReading.distance(0, 360) == 0)
        #expect(HueReading.distance(-30, 30) == 60)
        #expect(HueReading.distance(725, 5) == 0)
    }

    @Test func matchesTheOldCopiesBitForBit() {
        let steps: [Double] = [0, 1e-12, 0.0031308, 0.01, 0.1, 0.25, 1.0 / 3.0, 0.5, 0.7, 0.9, 0.999, 1]
        for r in steps {
            for g in steps {
                for b in steps {
                    let c: SIMD3<Double> = SIMD3<Double>(r, g, b)
                    let shared: Double? = HueReading.hue(c)
                    let old: Double? = Self.oldHue(c)
                    #expect(shared?.bitPattern == old?.bitPattern, "hue of \(c)")
                }
            }
        }
        let hues: [Double] = [-400, -30, 0, 0.1, 59.9, 120, 179.99, 180, 240.5, 359.999, 360, 720.25]
        for a in hues {
            for b in hues {
                #expect(HueReading.distance(a, b).bitPattern == Self.oldHueDistance(a, b).bitPattern,
                        "distance of \(a), \(b)")
            }
        }
    }

    // MARK: Reference: the old copies' bodies, verbatim (PrismSymphonyLitStillTests before T-R03G0505-045)

    /// The HSV hue in degrees of `c`, or nil for a grey.
    static func oldHue(_ c: SIMD3<Double>) -> Double? {
        let high: Double = max(c.x, max(c.y, c.z))
        let low: Double = min(c.x, min(c.y, c.z))
        let d: Double = high - low
        guard d > 1e-9 else { return nil }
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
    static func oldHueDistance(_ a: Double, _ b: Double) -> Double {
        let d: Double = abs(a - b).truncatingRemainder(dividingBy: 360)
        return min(d, 360 - d)
    }
}
