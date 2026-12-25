// MinimumSpanTests.swift — feature R03-G10-04 T-R03G1004-003 (research D0, copy check 1): the shared minimum-length
// span lifted from Polar Waveglass's gate posts and shard bands.
import Testing
import VisualCoreMath
@testable import VisualCoreScenes

@Test func longSpanIsUnchanged() {
    let span: ClosedRange<Double> = MinimumSpan.widened(low: 1, high: 3, minimumLength: 0.5)
    #expect(span.lowerBound == 1 && span.upperBound == 3)
}

@Test func shortSpanIsWidened() {
    let x: Double = 13.0 / 32.0
    let span: ClosedRange<Double> = MinimumSpan.widened(low: x, high: x, minimumLength: 0.08)
    #expect(abs((span.lowerBound + span.upperBound) / 2 - x) < 1e-15)
    #expect(abs((span.upperBound - span.lowerBound) - 0.08) < 1e-15)
}

@Test func reversedPairIsSwapped() {
    let span: ClosedRange<Double> = MinimumSpan.widened(low: 3, high: 1, minimumLength: 0)
    #expect(span.lowerBound == 1 && span.upperBound == 3)
    #expect(MinimumSpan.widened(low: 3, high: 1, minimumLength: 0.5) == MinimumSpan.widened(low: 1, high: 3,
                                                                                        minimumLength: 0.5))
}

@Test func negativeMinimumCountsAsZero() {
    let point: ClosedRange<Double> = MinimumSpan.widened(low: 1, high: 1, minimumLength: -5)
    #expect(point.lowerBound == 1 && point.upperBound == 1)
    let span: ClosedRange<Double> = MinimumSpan.widened(low: 1, high: 3, minimumLength: -1)
    #expect(span.lowerBound == 1 && span.upperBound == 3)
}

@Test func nonFiniteInputDoesNotTrap() {
    #expect(MinimumSpan.widened(low: .nan, high: 1, minimumLength: 0.1) == 0...0)
    #expect(MinimumSpan.widened(low: 0, high: .infinity, minimumLength: 0.1) == 0...0)
    #expect(MinimumSpan.widened(low: 0, high: 1, minimumLength: .nan) == 0...0)
}

@Test func polarGateExpressionIsReproduced() {
    // Polar Waveglass's gate posts (minimum half 0.06) and shard bands (0.03) on its 64-unit grid, bit for bit.
    let unitsPerWorld: Double = 64
    let minimumHalves: [Double] = [0.06, 0.03]
    let minimumLengths: [Double] = [0.12, 0.06]
    var checked: Int = 0
    for k in 0..<minimumHalves.count {
        for lo in stride(from: 0, through: 255, by: 17) {
            for hi in stride(from: lo, through: 255, by: 17) {
                let centre: Double = Double(lo + hi) / (2 * unitsPerWorld)
                let half: Double = max(Double(hi - lo) / (2 * unitsPerWorld), minimumHalves[k])
                let span: ClosedRange<Double> = MinimumSpan.widened(low: Double(lo) / unitsPerWorld,
                                                                    high: Double(hi) / unitsPerWorld,
                                                                    minimumLength: minimumLengths[k])
                let lowOK: Bool = span.lowerBound.bitPattern == (centre - half).bitPattern
                let highOK: Bool = span.upperBound.bitPattern == (centre + half).bitPattern
                #expect(lowOK && highOK, "lo \(lo) hi \(hi) minimum \(minimumLengths[k])")
                checked += 1
            }
        }
    }
    #expect(checked == 2 * 136)
}
