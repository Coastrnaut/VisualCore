// PixelStatisticsTests.swift — feature R03-G06-06 T-R03G0606-039 (agent S). Host tests of the selection stills'
// pixel readings (PixelStatistics.swift):
//   - the encoded luminance of white is 1, of black 0, of pure green 0.7152; listed pixels past the buffer are
//     skipped and no pixel reads 0;
//   - the linear mean decodes 255 to 1 and 0 to 0 through `FlashCounter.decodeTable` and averages the pixels;
//   - the lift hue distance of a red lift from a red reference is 0, from a green one 120, and nil for a grey lift.
// Explicit types, plain loops; every test runs in milliseconds.
import Foundation
import Testing
@testable import VisualCoreTestSupport

/// RGBA bytes of the given RGB pixels (alpha 255).
private func statisticsPixels(_ colours: [(UInt8, UInt8, UInt8)]) -> [UInt8] {
    var out: [UInt8] = []
    for (r, g, b) in colours { out.append(contentsOf: [r, g, b, 255]) }
    return out
}

@Suite struct PixelStatisticsTests {
    @Test func encodedLuminanceWeighsTheEncodedBytes() {
        let rgba: [UInt8] = statisticsPixels([(255, 255, 255), (0, 0, 0), (0, 255, 0)])
        #expect(abs(PixelStatistics.encodedLuminance(rgba, pixels: [0]) - 1) < 1e-12, "white reads 1")
        #expect(PixelStatistics.encodedLuminance(rgba, pixels: [1]) == 0, "black reads 0")
        #expect(PixelStatistics.encodedLuminance(rgba, pixels: [2]) == 0.7152, "green reads its Rec. 709 weight")
        let mean: Double = PixelStatistics.encodedLuminance(rgba, pixels: [0, 1, 7])
        #expect(abs(mean - 0.5) < 1e-12, "the pixel past the buffer is skipped: \(mean)")
        #expect(PixelStatistics.encodedLuminance(rgba, pixels: []) == 0, "no pixel reads 0")
    }

    @Test func linearMeanDecodesEveryByte() {
        let rgba: [UInt8] = statisticsPixels([(255, 0, 128), (0, 0, 0)])
        let one: SIMD3<Double> = PixelStatistics.linearMean(rgba, pixels: [0])
        #expect(one.x == 1 && one.y == 0, "255 decodes to 1, 0 to 0")
        #expect(one.z == FlashCounter.decodeTable[128], "128 decodes through the shared table")
        let two: SIMD3<Double> = PixelStatistics.linearMean(rgba, pixels: [0, 1, 9])
        #expect(two.x == 0.5, "the mean of two pixels, the third past the buffer skipped")
        #expect(PixelStatistics.linearMean(rgba, pixels: []) == .zero, "no pixel reads zero")
    }

    @Test func liftHueDistanceMeasuresTheLift() {
        let plain: [UInt8] = statisticsPixels([(64, 64, 64)])
        let red: [UInt8] = statisticsPixels([(200, 64, 64)])
        let same: Double? = PixelStatistics.liftHueDistance(plain: plain, lit: red, pixels: [0],
                                                            reference: SIMD3<Double>(1, 0, 0))
        #expect(same != nil && abs(same ?? 1) < 1e-9, "a red lift is 0° from red: \(String(describing: same))")
        let green: Double? = PixelStatistics.liftHueDistance(plain: plain, lit: red, pixels: [0],
                                                             reference: SIMD3<Double>(0, 1, 0))
        #expect(green != nil && abs((green ?? 0) - 120) < 1e-9, "a red lift is 120° from green")
        let grey: Double? = PixelStatistics.liftHueDistance(plain: plain, lit: plain, pixels: [0],
                                                            reference: SIMD3<Double>(1, 0, 0))
        #expect(grey == nil, "no lift has no hue")
    }
}
