// StandingModeTests — feature R03-G04-01 T-R03G0401-003 (FR-R03G0401-004; research D1; clarification 2).
// Refusals of the failable initializer and of decoding; the two terms (frequency n, amplitude A/2, phases θ_t and
// (65,536 − θ_t) mod 65,536 with θ_t = (θ + n · Ω · t) mod 65,536, recomputed here with `%`); the kernel tick
// k · 32,768 / M; and the kernel sum at that tick against an independent evaluation 2 · (A/2) · sin · cos in exact
// rational arithmetic over the kernel's own `sinCos` values, for M = 8, 16, 32, n = 1 … 8, 16 phases and t = 0, 3, 6.
// The comparison is |sum · 2³⁰ − A · s · c| ≤ errorBound · 2³⁰ in exact Int64 (the Q60 product is split into
// 2³⁰ · hi + lo). The reference's own error against the real product is at most 2.48 · √2 · A Q30 units (the measured
// sinCos error, HarmonicKernel header) and the kernel sum's at most 2.48 · A, together below errorBound = 16 · A.
// Explicit types, plain loops, fixed values.
import Foundation
import Testing
@testable import VisualCoreMath

@Suite struct StandingModeTests {
    /// The reference θ_t = (θ + n · drift · tick) mod 65,536, computed with `%` (not the masks of the source).
    private static func currentPhase(phase: Int, mode: Int, drift: Int, tick: Int) -> Int {
        let raw: Int = phase + mode * drift * tick
        return ((raw % 65_536) + 65_536) % 65_536
    }

    /// Whether |sum · 2³⁰ − amplitude · sine · cosine| ≤ tolerance · 2³⁰, exactly.
    private static func agrees(sum: Int64, amplitude: Int64, sine: Int64, cosine: Int64, tolerance: Int64) -> Bool {
        let product: Int64 = sine * cosine
        let hi: Int64 = product >> 30
        let lo: Int64 = product - (hi << 30)
        let difference: Int64 = amplitude * hi - sum
        if abs(difference) > tolerance + amplitude + 1 { return false }
        let scaled: Int64 = difference * (Int64(1) << 30) + amplitude * lo
        return abs(scaled) <= tolerance * (Int64(1) << 30)
    }

    @Test func initializerRefusesOutOfRange() {
        #expect(StandingMode(mode: 0, amplitude: 1_024, phase: 0) == nil)
        #expect(StandingMode(mode: 9, amplitude: 1_024, phase: 0) == nil)
        #expect(StandingMode(mode: 3, amplitude: 1_023, phase: 0) == nil)
        #expect(StandingMode(mode: 3, amplitude: 0, phase: 0) == nil)
        #expect(StandingMode(mode: 3, amplitude: 32_770, phase: 0) == nil)
        #expect(StandingMode(mode: 3, amplitude: -2, phase: 0) == nil)
        #expect(StandingMode(mode: 3, amplitude: 1_024, phase: 65_536) == nil)
        #expect(StandingMode(mode: 3, amplitude: 1_024, phase: -1) == nil)
        let low: StandingMode? = StandingMode(mode: 1, amplitude: 2, phase: 0)
        let high: StandingMode? = StandingMode(mode: 8, amplitude: 32_768, phase: 65_535)
        #expect(low?.mode == 1 && low?.amplitude == 2 && low?.phase == 0)
        #expect(high?.mode == 8 && high?.amplitude == 32_768 && high?.phase == 65_535)
        #expect(StandingMode.modeRange == 1...8)
        #expect(StandingMode.segmentCounts == [8, 16, 32])
    }

    @Test func codingRoundTripsAndRefuses() throws {
        let mode: StandingMode = try #require(StandingMode(mode: 5, amplitude: 4_096, phase: 12_345))
        let encoder: JSONEncoder = JSONEncoder()
        encoder.outputFormatting = [.sortedKeys]
        let text: String = String(decoding: try encoder.encode(mode), as: UTF8.self)
        #expect(text == #"{"amplitude":4096,"mode":5,"phase":12345}"#)
        let back: StandingMode = try JSONDecoder().decode(StandingMode.self, from: Data(text.utf8))
        #expect(back == mode)
        let refused: [String] = [#"{"amplitude":4096,"mode":9,"phase":0}"#, #"{"amplitude":4095,"mode":1,"phase":0}"#,
                                 #"{"amplitude":4096,"mode":1,"phase":65536}"#, #"{"amplitude":4096,"mode":1}"#]
        for item in refused {
            #expect(throws: DecodingError.self) { try JSONDecoder().decode(StandingMode.self, from: Data(item.utf8)) }
        }
    }

    @Test func termsCarryModeHalfAmplitudeAndMirroredPhases() throws {
        let phases: [Int] = [0, 1, 50_000, 65_535, 32_768]
        let drifts: [Int] = [0, 37, 512, 512, -5]
        let ticks: [Int] = [0, 3, 6, 1 << 40, 7]
        for index in 0..<phases.count {
            for mode in 1...8 {
                let standing: StandingMode = try #require(StandingMode(mode: mode, amplitude: 6, phase: phases[index]))
                let terms: [Harmonic] = standing.terms(tick: ticks[index], drift: drifts[index])
                let current: Int = Self.currentPhase(phase: phases[index], mode: mode, drift: drifts[index],
                                                     tick: ticks[index])
                #expect(terms.count == 2)
                #expect(terms[0].frequency == Int32(mode) && terms[1].frequency == Int32(mode))
                #expect(terms[0].amplitude == 3 && terms[1].amplitude == 3)
                #expect(terms[0].phase == Int32(current), "case \(index) mode \(mode)")
                #expect(terms[1].phase == Int32((65_536 - current) % 65_536), "case \(index) mode \(mode) mirror")
            }
        }
        // Worked by hand: 50,000 + 8 · 512 · 6 = 74,576 ≡ 9,040; its mirror 56,496.
        let worked: StandingMode = try #require(StandingMode(mode: 8, amplitude: 32_768, phase: 50_000))
        let workedTerms: [Harmonic] = worked.terms(tick: 6, drift: 512)
        #expect(workedTerms[0] == Harmonic(amplitude: 16_384, frequency: 8, phase: 9_040))
        #expect(workedTerms[1] == Harmonic(amplitude: 16_384, frequency: 8, phase: 56_496))
        let zero: [Harmonic] = try #require(StandingMode(mode: 2, amplitude: 2, phase: 0)).terms(tick: 0, drift: 0)
        #expect(zero[0].phase == 0 && zero[1].phase == 0)
    }

    @Test func kernelTickIsHalfTurnPerString() {
        #expect(StandingMode.kernelTick(sample: 0, segments: 8) == 0)
        #expect(StandingMode.kernelTick(sample: 1, segments: 8) == 4_096)
        #expect(StandingMode.kernelTick(sample: 8, segments: 8) == 32_768)
        #expect(StandingMode.kernelTick(sample: 5, segments: 16) == 10_240)
        #expect(StandingMode.kernelTick(sample: 31, segments: 32) == 31_744)
        #expect(StandingMode.kernelTick(sample: 32, segments: 32) == 32_768)
    }

    @Test func kernelSumEqualsSineTimesCosine() throws {
        let phases: [Int] = [0, 1, 255, 4_096, 10_000, 16_383, 16_384, 20_000, 32_767, 32_768, 40_000, 49_152,
                             50_001, 60_000, 65_000, 65_535]
        let amplitudes: [Int] = [2, 1_024, 32_768, 4_098]
        let drift: Int = 37
        var compared: Int = 0
        for m in StandingMode.segmentCounts {
            for mode in 1...8 {
                for p in 0..<phases.count {
                    let amplitude: Int = amplitudes[p % amplitudes.count]
                    let standing: StandingMode = try #require(StandingMode(mode: mode, amplitude: amplitude,
                                                                           phase: phases[p]))
                    for tick in [0, 3, 6] {
                        let terms: [Harmonic] = standing.terms(tick: tick, drift: drift)
                        let tolerance: Int64 = HarmonicKernel.errorBound(terms)
                        let current: Int = Self.currentPhase(phase: phases[p], mode: mode, drift: drift, tick: tick)
                        let cosine: Int64 = HarmonicKernel.sinCos(phase: Int64(current)).cos
                        for k in 0...m {
                            let kernelTick: Int64 = StandingMode.kernelTick(sample: k, segments: m)
                            let sum: Int64 = try HarmonicKernel.sum(terms, tick: kernelTick)
                            let sine: Int64 = HarmonicKernel.sinCos(phase: Int64(mode) * kernelTick).sin
                            let ok: Bool = Self.agrees(sum: sum, amplitude: Int64(amplitude), sine: sine,
                                                       cosine: cosine, tolerance: tolerance)
                            #expect(ok, "M \(m) n \(mode) θ \(phases[p]) t \(tick) k \(k): sum \(sum)")
                            compared += 1
                        }
                    }
                }
            }
        }
        #expect(compared == 3 * 8 * 16 * (9 + 17 + 33))
    }
}
