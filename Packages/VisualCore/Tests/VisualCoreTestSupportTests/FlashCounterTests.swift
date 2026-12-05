// FlashCounterTests — feature R03-G05-05 T-R03G0505-006 (agent B) (research D2): the shared flash counter gives the
// counts of the four lit still tests' copies (Prism Symphony, Ripple Clockwork, Harmonic Helix, Harmonic
// Archipelago) on literal series, the most flashes in a window, region means in row-major order and the Rec. 709
// linear luminance of decoded sRGB bytes.
import Foundation
import Testing
import VisualCoreTestSupport

@Suite struct FlashCounterTests {
    @Test func constantSeriesHasNoFlash() {
        let series: [Double] = [0.5, 0.5, 0.5, 0.5, 0.5, 0.5, 0.5, 0.5, 0.5, 0.5]
        #expect(FlashCounter.flashes(series) == 0)
        #expect(FlashCounter.flashes([Double]()) == 0)
    }

    @Test func oneSwingIsNoFlash() {
        // One rise 0.2 → 0.5 is one counted swing (at the end); 1 / 2 = 0.
        let series: [Double] = [0.2, 0.5]
        #expect(FlashCounter.flashes(series) == 0)
    }

    @Test func upDownPairBelowDarkerIsOneFlash() {
        // Rise 0.2 → 0.5, then the fall ends it (counted 1); the fall counts at the end (2); 2 / 2 = 1.
        let series: [Double] = [0.2, 0.5, 0.2]
        #expect(FlashCounter.flashes(series) == 1)
    }

    @Test func darkerEndAtOrAboveLimitIsNotCounted() {
        // Both swings have their darker end 0.85 ≥ 0.8: counted 0.
        let series: [Double] = [0.85, 1.0, 0.85]
        #expect(FlashCounter.flashes(series) == 0)
        // A darker end of exactly 0.8 is not below 0.8 either.
        let edge: [Double] = [0.8, 1.0, 0.8]
        #expect(FlashCounter.flashes(edge) == 0)
    }

    @Test func swingsBelowTheSwingAreIgnored() {
        // Every change is 0.05 < 0.1: no direction is ever set.
        let series: [Double] = [0.5, 0.55, 0.5, 0.55]
        #expect(FlashCounter.flashes(series) == 0)
    }

    /// Six literal series with the counts the four copies give (derived by hand from their shared body).
    @Test func literalSeriesMatchTheCopies() {
        // (1) rise, fall, rise, fall: three reversals counted in the loop, the last swing at the end: 4 / 2 = 2.
        let alternating: [Double] = [0.1, 0.5, 0.1, 0.5, 0.1]
        #expect(FlashCounter.flashes(alternating) == 2)
        // (2) rise 0 → 0.6; fall to 0.2 (1); the 0.05 retreat is ignored; rise to 0.7 (2); fall to 0.1 (3); end (4).
        let retreat: [Double] = [0.0, 0.3, 0.6, 0.2, 0.25, 0.7, 0.1]
        #expect(FlashCounter.flashes(retreat) == 2)
        // (3) a first fall 0.9 → 0.7, two reversals (1, 2), end (3); darker end 0.7 < 0.8 each time: 3 / 2 = 1.
        let bright: [Double] = [0.9, 0.7, 0.9, 0.7]
        #expect(FlashCounter.flashes(bright) == 1)
        // (4) three swings (two reversals and the end): an odd count rounds down, 3 / 2 = 1.
        let odd: [Double] = [0.2, 0.5, 0.2, 0.5]
        #expect(FlashCounter.flashes(odd) == 1)
        // (5) drift 0.5 → 0.42 sets the low before any swing; rise from 0.42 to 0.6, fall to 0.3 (1), end (2).
        let drift: [Double] = [0.5, 0.45, 0.42, 0.6, 0.3]
        #expect(FlashCounter.flashes(drift) == 1)
        // (6) three swings with darker end 0.8 are not counted; 1.0 → 0.3 (1) and 0.3 → 1.0 (2) are: 2 / 2 = 1.
        let mixed: [Double] = [0.8, 1.0, 0.8, 1.0, 0.3, 1.0]
        #expect(FlashCounter.flashes(mixed) == 1)
        // The same body on a slice (Harmonic Archipelago's copy takes `ArraySlice<Double>`).
        #expect(FlashCounter.flashes(retreat[0...]) == 2)
        #expect(FlashCounter.flashes(alternating[1...3]) == 1)
    }

    @Test func mostInWindowTakesTheWorstWindow() {
        // First 60 values: eight swings (4 flashes) at 0 … 8, then flat; last 60: one bump at 100 (1 flash).
        var series: [Double] = Array(repeating: 0.1, count: 120)
        for index in stride(from: 1, to: 9, by: 2) { series[index] = 0.5 }
        series[100] = 0.5
        #expect(FlashCounter.flashes(series[0..<60]) == 4)
        #expect(FlashCounter.flashes(series[60..<120]) == 1)
        #expect(FlashCounter.flashes(series) == 5)
        #expect(FlashCounter.mostInWindow(series) == 4)
        #expect(FlashCounter.mostInWindow(series, window: 60, swing: 0.1, darker: 0.8) == 4)
    }

    @Test func mostInWindowOfAShortSeriesIsItsFlashes() {
        let short: [Double] = [0.0, 0.3, 0.6, 0.2, 0.25, 0.7, 0.1]
        #expect(FlashCounter.mostInWindow(short) == FlashCounter.flashes(short))
        #expect(FlashCounter.mostInWindow(short, window: 7) == 2)
        #expect(FlashCounter.mostInWindow([Double]()) == 0)
    }

    @Test func regionMeansAreRowMajor() {
        // 16 × 16 with region 8: top-left black, top-right white, bottom-left red, bottom-right green.
        let side: Int = 16
        var rgba: [UInt8] = Array(repeating: 0, count: side * side * 4)
        for y in 0..<side {
            for x in 0..<side {
                let offset: Int = (y * side + x) * 4
                rgba[offset + 3] = 255
                if y < 8, x >= 8 {
                    rgba[offset] = 255
                    rgba[offset + 1] = 255
                    rgba[offset + 2] = 255
                } else if y >= 8, x < 8 {
                    rgba[offset] = 255
                } else if y >= 8, x >= 8 {
                    rgba[offset + 1] = 255
                }
            }
        }
        let means: [Double] = FlashCounter.regionMeans(rgba: rgba, width: side, height: side, region: 8)
        let expected: [Double] = [0, 1, 0.2126, 0.7152]
        #expect(means.count == 4)
        for index in 0..<expected.count where index < means.count {
            #expect(abs(means[index] - expected[index]) < 1e-12, "region \(index): \(means[index])")
        }
    }

    @Test func regionMeansLeaveOutPartialBlocks() {
        // 17 × 9 with region 8: two whole blocks in one row; the 17th column and 9th row are left out.
        let rgba: [UInt8] = Array(repeating: 255, count: 17 * 9 * 4)
        let means: [Double] = FlashCounter.regionMeans(rgba: rgba, width: 17, height: 9, region: 8)
        #expect(means.count == 2)
    }

    @Test func decodeTableIsThePiecewiseSRGBDecode() {
        #expect(FlashCounter.decodeTable.count == 256)
        #expect(FlashCounter.decodeTable[0] == 0)
        #expect(abs(FlashCounter.decodeTable[255] - 1) < 1e-12)
        #expect(abs(FlashCounter.decodeTable[10] - 10.0 / 255 / 12.92) < 1e-15)
        #expect(abs(FlashCounter.decodeTable[128] - pow((128.0 / 255 + 0.055) / 1.055, 2.4)) < 1e-15)
    }

    @Test func linearLuminanceOfWhiteAndBlack() {
        #expect(abs(FlashCounter.linearLuminance(rgba: [255, 255, 255, 255], offset: 0) - 1) < 1e-12)
        #expect(FlashCounter.linearLuminance(rgba: [0, 0, 0, 255], offset: 0) == 0)
        // The offset selects the pixel; alpha is ignored.
        #expect(FlashCounter.linearLuminance(rgba: [0, 0, 0, 0, 0, 255, 0, 0], offset: 4) == 0.7152)
    }
}
