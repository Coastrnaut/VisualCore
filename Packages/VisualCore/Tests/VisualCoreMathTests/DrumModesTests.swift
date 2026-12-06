// DrumModesTests — feature R03-G07-01 T-R03G0701-003 (FR-R03G0701-004, 012).
// Every one of the 195 entries of shape(rings:mode:) for R in {8, 12, 16} and n in 1 … 5 equals 1,024 · J₀(j₀,ₙ k / R)
// from the power series Σ (−x²/4)ᵐ / (m!)² in Double (terms until below 10⁻¹⁸), rounded half away from zero, and each
// unrounded value lies at least 10⁻⁶ from a rounding boundary; the R = 8 rows equal the spec's fixture table; every row
// has R + 1 entries, starts at 1,024 and ends at 0; zeros equal the five constants and the series vanishes there within
// 10⁻¹²; profile(rings:terms:) equals a plain loop on the fixture's and the counterexamples' settings; peak is |shape|;
// unknown ring counts (10), modes (0, 6) and rings outside 0 … R give nil. Explicit types, plain loops, fixed values.
import Testing
@testable import VisualCoreMath

@Suite struct DrumModesTests {
    /// Counts mismatches and keeps the first description, so a loop of many checks records one expectation.
    private struct Tally {
        var failures: Int = 0
        var first: String = ""

        mutating func check(_ condition: Bool, _ description: @autoclosure () -> String) {
            guard !condition else { return }
            if failures == 0 { first = description() }
            failures += 1
        }
    }

    /// J₀(x) from its power series Σ (−x²/4)ᵐ / (m!)², summed until a term falls below 10⁻¹⁸ in magnitude.
    private static func besselJ0(_ x: Double) -> Double {
        let q: Double = -x * x / 4
        var sum: Double = 0
        var term: Double = 1
        var m: Int = 0
        while abs(term) >= 1e-18 {
            sum += term
            m += 1
            term = term * q / Double(m * m)
        }
        return sum
    }

    /// 1,024 · J₀(j₀,ₙ · k / R) before rounding.
    private static func unrounded(rings: Int, mode: Int, ring: Int) -> Double {
        let x: Double = DrumModes.zeros[mode - 1] * Double(ring) / Double(rings)
        return 1_024 * besselJ0(x)
    }

    /// The fixture table of the spec for R = 8, modes 1 … 5, rings 0 … 8.
    private static let ringEightRows: [[Int]] = [
        [1024, 1001, 934, 826, 686, 522, 346, 168, 0],
        [1024, 906, 592, 188, -172, -382, -393, -237, 0],
        [1024, 746, 134, -340, -365, -39, 265, 262, 0],
        [1024, 539, -248, -346, 124, 289, -52, -253, 0],
        [1024, 309, -410, 27, 277, -168, -137, 216, 0]
    ]

    @Test func constantsAreTheContractValues() {
        #expect(DrumModes.ringCounts == [8, 12, 16])
        #expect(DrumModes.modeRange == 1...5)
        #expect(DrumModes.scale == 1_024)
        #expect(DrumModes.table.count == 15)
    }

    @Test func everyEntryEqualsThePowerSeriesRoundedHalfAwayFromZero() {
        var tally: Tally = Tally()
        var entries: Int = 0
        for rings in DrumModes.ringCounts {
            for mode in 1 ... 5 {
                guard let row: [Int] = DrumModes.shape(rings: rings, mode: mode) else {
                    tally.check(false, "R \(rings) mode \(mode): no shape")
                    continue
                }
                tally.check(row.count == rings + 1, "R \(rings) mode \(mode): \(row.count) entries")
                if row.count != rings + 1 { continue }
                for ring in 0 ... rings {
                    let value: Double = Self.unrounded(rings: rings, mode: mode, ring: ring)
                    let expected: Int = Int(value.rounded(.toNearestOrAwayFromZero))
                    tally.check(row[ring] == expected, "R \(rings) mode \(mode) ring \(ring): \(row[ring])")
                    let magnitude: Double = abs(value)
                    let distance: Double = abs(magnitude - magnitude.rounded(.down) - 0.5)
                    tally.check(distance >= 1e-6, "R \(rings) mode \(mode) ring \(ring): \(value) near a boundary")
                    entries += 1
                }
            }
        }
        #expect(entries == 195)
        #expect(tally.failures == 0, "\(tally.failures) failures, first: \(tally.first)")
    }

    @Test func ringEightRowsEqualTheSpecFixture() {
        for mode in 1 ... 5 {
            let row: [Int]? = DrumModes.shape(rings: 8, mode: mode)
            #expect(row == Self.ringEightRows[mode - 1], "mode \(mode)")
        }
    }

    @Test func everyRowStartsAtScaleAndEndsAtZero() {
        var tally: Tally = Tally()
        for rings in DrumModes.ringCounts {
            for mode in 1 ... 5 {
                let row: [Int] = DrumModes.shape(rings: rings, mode: mode) ?? []
                tally.check(row.count == rings + 1, "R \(rings) mode \(mode): \(row.count) entries")
                tally.check(row.first == DrumModes.scale, "R \(rings) mode \(mode): bad first entry")
                tally.check(row.last == 0, "R \(rings) mode \(mode): last \(String(describing: row.last))")
            }
        }
        #expect(tally.failures == 0, "\(tally.failures) failures, first: \(tally.first)")
    }

    /// The series in Double vanishes at the five zeros within 10⁻¹² (largest residual measured 3.7 · 10⁻¹³ at j₀,₅).
    @Test func zerosAreTheConstantsAndRootsOfTheSeries() {
        let constants: [Double] = [
            2.404825557695773, 5.520078110286311, 8.653727912911013, 11.79153443901428, 14.93091770848779
        ]
        #expect(DrumModes.zeros == constants)
        for index in 0 ..< constants.count {
            let residual: Double = abs(Self.besselJ0(DrumModes.zeros[index]))
            #expect(residual < 1e-12, "j0,\(index + 1): residual \(residual)")
        }
    }

    @Test func profileEqualsAPlainLoop() {
        let ringEight: [[DrumTerm]] = [
            [DrumTerm(mode: 3, level: 1), DrumTerm(mode: 2, level: -1)],
            [DrumTerm(mode: 1, level: 1)],
            [DrumTerm(mode: 2, level: 1)],
            [DrumTerm(mode: 1, level: 1), DrumTerm(mode: 3, level: 1)],
            [DrumTerm(mode: 1, level: 0), DrumTerm(mode: 3, level: 2)],
            [DrumTerm(mode: 1, level: 2), DrumTerm(mode: 3, level: 0)]
        ]
        let ringTwelve: [[DrumTerm]] = [
            [DrumTerm(mode: 3, level: 2), DrumTerm(mode: 1, level: 1)],
            [DrumTerm(mode: 1, level: 3)]
        ]
        var cases: [(rings: Int, terms: [DrumTerm])] = []
        for terms in ringEight { cases.append((rings: 8, terms: terms)) }
        for terms in ringTwelve { cases.append((rings: 12, terms: terms)) }
        cases.append((rings: 16, terms: []))
        var tally: Tally = Tally()
        for item in cases {
            var expected: [Int] = [Int](repeating: 0, count: item.rings + 1)
            for term in item.terms {
                let position: Int = DrumModes.ringCounts.firstIndex(of: item.rings) ?? 0
                let row: [Int] = DrumModes.table[position * 5 + term.mode - 1]
                for ring in 0 ... item.rings { expected[ring] += term.level * row[ring] }
            }
            let actual: [Int]? = DrumModes.profile(rings: item.rings, terms: item.terms)
            tally.check(actual == expected, "R \(item.rings) \(item.terms): \(String(describing: actual))")
        }
        #expect(tally.failures == 0, "\(tally.failures) failures, first: \(tally.first)")
        let fixture: [DrumTerm] = [DrumTerm(mode: 3, level: 1), DrumTerm(mode: 2, level: -1)]
        let crest: [Int]? = DrumModes.profile(rings: 8, terms: fixture)
        #expect(crest == [0, -160, -458, -528, -193, 343, 658, 499, 0])
    }

    @Test func unknownRingCountsAndModesGiveNil() {
        let one: [DrumTerm] = [DrumTerm(mode: 1, level: 1)]
        #expect(DrumModes.shape(rings: 10, mode: 1) == nil)
        #expect(DrumModes.profile(rings: 10, terms: one) == nil)
        #expect(DrumModes.profile(rings: 10, terms: []) == nil)
        #expect(DrumModes.peak(rings: 10, mode: 1, ring: 0) == nil)
        let badModes: [Int] = [0, 6]
        for mode in badModes {
            #expect(DrumModes.shape(rings: 8, mode: mode) == nil, "mode \(mode)")
            let terms: [DrumTerm] = [DrumTerm(mode: 1, level: 1), DrumTerm(mode: mode, level: 1)]
            #expect(DrumModes.profile(rings: 8, terms: terms) == nil, "mode \(mode)")
            #expect(DrumModes.peak(rings: 8, mode: mode, ring: 0) == nil, "mode \(mode)")
        }
    }

    @Test func peakIsTheMagnitudeOfTheShapeAndNilOutside() {
        var tally: Tally = Tally()
        for rings in DrumModes.ringCounts {
            for mode in 1 ... 5 {
                let row: [Int] = DrumModes.shape(rings: rings, mode: mode) ?? []
                for ring in 0 ..< row.count {
                    let peak: Int? = DrumModes.peak(rings: rings, mode: mode, ring: ring)
                    tally.check(peak == abs(row[ring]), "R \(rings) mode \(mode) ring \(ring): wrong peak")
                }
                tally.check(DrumModes.peak(rings: rings, mode: mode, ring: -1) == nil, "R \(rings) ring -1")
                tally.check(DrumModes.peak(rings: rings, mode: mode, ring: rings + 1) == nil, "R \(rings) ring R + 1")
            }
        }
        #expect(tally.failures == 0, "\(tally.failures) failures, first: \(tally.first)")
    }
}
