// TravellingWaveBreathTests — feature R04-F05 T-R04F05-007 (agent C) (FR-R04F05-009; contracts/shaders.md §P6; written
// before the source). The breathing gain equals `TravellingWave.gain` with core 1, wave 0, length 1 and position 0 bit
// for bit and the values of the independent model, repeats after one period, and is 1 for degenerate input. Explicit
// types, plain loops, literals only.
import Testing
import VisualCoreParameters

@Suite struct TravellingWaveBreathTests {
    /// The rhythms of the tests: a still emitter, the usual one, a strong one and a mirrored one.
    private static let rhythms: [Double] = [0, 0.15, 1, -0.4]
    /// The beat periods of the tests.
    private static let periods: [Int] = [1, 7, 120, 600]

    @Test func equalsGainBitForBit() {
        let beats: [Int] = [-3601, -120, -1, 0, 1, 30, 59, 119, 120, 3600, 1_000_003]
        for rhythm in Self.rhythms {
            for period in Self.periods {
                for beat in beats {
                    let got: Double = TravellingWave.breath(rhythm: rhythm, beat: beat, period: period)
                    let want: Double = TravellingWave.gain(core: 1, wave: 0, length: 1, rhythm: rhythm, position: 0,
                                                           beat: beat, period: period)
                    #expect(got.bitPattern == want.bitPattern, "rhythm \(rhythm) beat \(beat) period \(period)")
                    #expect(abs(got - 1) <= abs(rhythm), "1 ± |rhythm|: \(got)")
                }
            }
        }
        // The values of the independent model for rhythm 0.15 and period 120.
        let model: [(beat: Int, value: Double)] = [
            (beat: -1, value: 0.992149606564), (beat: 0, value: 1), (beat: 30, value: 1.15),
            (beat: 119, value: 0.992149606564), (beat: 3600, value: 1),
        ]
        for entry in model {
            let got: Double = TravellingWave.breath(rhythm: 0.15, beat: entry.beat, period: 120)
            #expect(abs(got - entry.value) <= 1e-11, "beat \(entry.beat): \(got)")
        }
    }

    @Test func wrapsAfterOnePeriod() {
        for rhythm in Self.rhythms {
            for period in Self.periods {
                for beat in 0..<period {
                    let here: Double = TravellingWave.breath(rhythm: rhythm, beat: beat, period: period)
                    let next: Double = TravellingWave.breath(rhythm: rhythm, beat: beat + period, period: period)
                    let before: Double = TravellingWave.breath(rhythm: rhythm, beat: beat - period, period: period)
                    #expect(here.bitPattern == next.bitPattern, "beat \(beat) period \(period)")
                    #expect(here.bitPattern == before.bitPattern, "beat \(beat) period \(period)")
                }
            }
        }
        // The period is the argument and no shorter one: half a period later the breath is on its other side.
        let quarter: Double = TravellingWave.breath(rhythm: 0.15, beat: 30, period: 120)
        let threeQuarters: Double = TravellingWave.breath(rhythm: 0.15, beat: 90, period: 120)
        #expect(quarter > 1.149)
        #expect(threeQuarters < 0.851)
    }

    @Test func degenerateInputGivesOne() {
        let badPeriods: [Int] = [0, -1, -120]
        for period in badPeriods {
            #expect(TravellingWave.breath(rhythm: 0.15, beat: 7, period: period) == 1, "period \(period)")
        }
        let badRhythms: [Double] = [.nan, .infinity, -.infinity]
        for rhythm in badRhythms {
            #expect(TravellingWave.breath(rhythm: rhythm, beat: 7, period: 120) == 1, "rhythm \(rhythm)")
        }
    }
}
