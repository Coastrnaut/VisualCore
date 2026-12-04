// TravellingWaveTests — feature R03-G04-05 T-R03G0405-004 (agent B) (research D2; contracts/look.md). The gain
// equals the formula on a 16 × 16 grid of (position, beat), wraps by the period in beat, counts a non-finite position
// as 0, passes degenerate inputs through as core, changes by at most maxStep between consecutive beats, and equals
// Prism Symphony's documented voiceGain values at literal points (no dependency on Prism's targets).
import Foundation
import Testing
@testable import VisualCoreParameters

/// The Prism-style look numbers (core, wave, length, rhythm, period) of the grid and the literal points.
private enum PrismNumbers {
    static let core: Double = 0.9
    static let wave: Double = 0.35
    static let length: Double = 2.4
    static let rhythm: Double = 0.15
    static let period: Int = 120
}

/// The gain of the Prism numbers at (`position`, `beat`).
private func prismGain(_ position: Double, _ beat: Int) -> Double {
    TravellingWave.gain(core: PrismNumbers.core, wave: PrismNumbers.wave, length: PrismNumbers.length,
                        rhythm: PrismNumbers.rhythm, position: position, beat: beat, period: PrismNumbers.period)
}

/// The formula computed independently: the beat reduced with a while loop and the wave sine taken of the unreduced
/// phase (equal to the reduced one up to rounding, since sine has period 2π).
private func expectedGain(core: Double, wave: Double, length: Double, rhythm: Double, position: Double,
                          beat: Int, period: Int) -> Double {
    var b: Int = beat
    while b < 0 { b += period }
    while b >= period { b -= period }
    let r: Double = Double(b) / Double(period)
    return core * (1 + wave * sin(2 * Double.pi * (position / length - r)) + rhythm * sin(2 * Double.pi * r))
}

@Test func travellingWaveMatchesFormulaOnGrid() {
    for i in 0..<16 {
        let position: Double = -3 + 0.5 * Double(i)
        for j in 0..<16 {
            let beat: Int = 37 * j - 100
            let got: Double = prismGain(position, beat)
            let want: Double = expectedGain(core: PrismNumbers.core, wave: PrismNumbers.wave,
                                            length: PrismNumbers.length, rhythm: PrismNumbers.rhythm,
                                            position: position, beat: beat, period: PrismNumbers.period)
            #expect(abs(got - want) <= 1e-12, "position \(position) beat \(beat): \(got) vs \(want)")
        }
    }
}

@Test func travellingWaveWrapsByPeriod() {
    let p: Int = PrismNumbers.period
    for position in [-1.7, 0, 0.6, 2.4, 5.25] {
        #expect(abs(prismGain(position, -1) - prismGain(position, p - 1)) <= 1e-12)
        #expect(abs(prismGain(position, p) - prismGain(position, 0)) <= 1e-12)
        #expect(abs(prismGain(position, 3 * p + 17) - prismGain(position, 17)) <= 1e-12)
    }
}

@Test func travellingWaveCountsNonFinitePositionAsZero() {
    for beat in [0, 7, 59, 119, -5] {
        let zero: Double = prismGain(0, beat)
        #expect(prismGain(.nan, beat) == zero)
        #expect(prismGain(.infinity, beat) == zero)
        #expect(prismGain(-.infinity, beat) == zero)
    }
}

@Test func travellingWaveDegenerateInputsReturnCore() {
    let core: Double = 0.9
    func gain(wave: Double = 0.35, length: Double = 2.4, rhythm: Double = 0.15, period: Int = 120) -> Double {
        TravellingWave.gain(core: core, wave: wave, length: length, rhythm: rhythm, position: 0.6, beat: 30,
                            period: period)
    }
    #expect(gain(period: 0) == core)
    #expect(gain(period: -4) == core)
    #expect(gain(length: 0) == core)
    #expect(gain(length: -2) == core)
    #expect(gain(length: .nan) == core)
    #expect(gain(length: .infinity) == core)
    #expect(gain(wave: .nan) == core)
    #expect(gain(rhythm: -.infinity) == core)
    #expect(TravellingWave.gain(core: .nan, wave: 0.35, length: 2.4, rhythm: 0.15, position: 0.6, beat: 30,
                                period: 120).isNaN)
    #expect(TravellingWave.maxStep(core: core, wave: 0.35, length: 0, rhythm: 0.15, period: 120) == 0)
    #expect(TravellingWave.maxStep(core: core, wave: 0.35, length: 2.4, rhythm: 0.15, period: 0) == 0)
    #expect(TravellingWave.maxStep(core: .nan, wave: 0.35, length: 2.4, rhythm: 0.15, period: 120) == 0)
}

@Test func travellingWaveConsecutiveBeatsStayWithinMaxStep() {
    let cases: [(core: Double, wave: Double, length: Double, rhythm: Double, period: Int)] = [
        (0.9, 0.35, 2.4, 0.15, 120), (0.9, 0.30, 0.25, 0.12, 420), (1.2, -0.4, 7.5, 0.2, 16)
    ]
    for c in cases {
        let step: Double = TravellingWave.maxStep(core: c.core, wave: c.wave, length: c.length, rhythm: c.rhythm,
                                                  period: c.period)
        #expect(step > 0)
        for position in [-2.0, 0, 0.6, 1.3, 9.9] {
            var previous: Double = TravellingWave.gain(core: c.core, wave: c.wave, length: c.length,
                                                       rhythm: c.rhythm, position: position, beat: -c.period,
                                                       period: c.period)
            for beat in (-c.period + 1)...(2 * c.period) {
                let next: Double = TravellingWave.gain(core: c.core, wave: c.wave, length: c.length,
                                                       rhythm: c.rhythm, position: position, beat: beat,
                                                       period: c.period)
                #expect(abs(next - previous) <= step + 1e-12, "position \(position) beat \(beat)")
                previous = next
            }
        }
    }
}

@Test func travellingWaveEqualsPrismVoiceGainLiterals() {
    // (position, beat, value): wave phase 0 at (0, 0); 0.25 at (0.6, 0); wave and rhythm phases 0.25 at (1.2, 30);
    // rhythm phase 0.75 against wave phase 0.25 at (0, 90); a general point at (0.3, 7) and its wrap (0.3, −113).
    let points: [(position: Double, beat: Int, value: Double)] = [
        (0, 0, 0.9), (0.6, 0, 1.215), (1.2, 30, 1.35), (0, 90, 1.08),
        (0.3, 7, 1.07650171575749), (0.3, -113, 1.07650171575749)
    ]
    for p in points {
        #expect(abs(prismGain(p.position, p.beat) - p.value) <= 1e-12, "(\(p.position), \(p.beat))")
    }
}

// R03-G04-05 T-R03G0405-033: the beat a shader receives.
@Test func reducedBeatWrapsIntoThePeriod() {
    #expect(TravellingWave.reducedBeat(0, period: 420) == 0)
    #expect(TravellingWave.reducedBeat(419, period: 420) == 419)
    #expect(TravellingWave.reducedBeat(420, period: 420) == 0)
    #expect(TravellingWave.reducedBeat(-1, period: 420) == 419)
    #expect(TravellingWave.reducedBeat(-841, period: 420) == 419)
    #expect(TravellingWave.reducedBeat(5, period: 0) == 0)
    #expect(TravellingWave.reducedBeat(5, period: -3) == 0)
}
