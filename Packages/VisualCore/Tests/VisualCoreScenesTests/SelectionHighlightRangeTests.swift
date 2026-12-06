// SelectionHighlightRangeTests — feature R03-G07-06 T-R03G0706-005 (agent B; research D6, D8 lift L8; contract
// specs/r03-g07-06-touch-and-spatial-interaction/contracts/interaction.md). `SelectionHighlight.covered(strength:low:
// high:code:)`, the code-range form of the shared highlight coverage: it equals the single-code
// `covered(strength:want:code:)` whenever low == high on a 6 × 6 × 6 grid of (strength, want, code) with negatives,
// NaN, ±∞ and 0; it covers first … last inclusive after rounding half up (⌊x + 0.5⌋); a low that rounds below 0 is the
// whole part; a non-positive, NaN or infinite strength covers nothing; a NaN or +∞ bound covers nothing. Fixed
// inputs, plain loops and explicit types (CI type-check rule); no randomness, no wall-clock asserts.
import Testing
@testable import VisualCoreScenes

@Suite struct SelectionHighlightRangeTests {
    @Test func equalsTheSingleFormWhenLowEqualsHigh() {
        let strengths: [Double] = [-1, 0, 0.5, 2, Double.nan, Double.infinity]
        let wants: [Double] = [-Double.infinity, -0.6, 0, 2.5, Double.nan, Double.infinity]
        let codes: [Int] = [-1, 0, 1, 2, 3, 12]
        var compared: Int = 0
        for strength in strengths {
            for want in wants {
                for code in codes {
                    let single: Double = SelectionHighlight<Int>.covered(strength: strength, want: want, code: code)
                    let range: Double = SelectionHighlight<Int>.covered(strength: strength, low: want, high: want,
                                                                        code: code)
                    #expect(range == single, "strength \(strength) want \(want) code \(code)")
                    compared += 1
                }
            }
        }
        #expect(compared == 6 * 6 * 6)
    }

    @Test func equalsTheSingleFormOnRoundingEdges() {
        let wants: [Double] = [-0.5, -0.4, 0.49, 0.5, 1.5, 2.4, 1e300, -1e300]
        let codes: [Int] = [-1, 0, 1, 2, 3]
        for want in wants {
            for code in codes {
                let single: Double = SelectionHighlight<Int>.covered(strength: 0.3, want: want, code: code)
                let range: Double = SelectionHighlight<Int>.covered(strength: 0.3, low: want, high: want, code: code)
                #expect(range == single, "want \(want) code \(code)")
            }
        }
    }

    @Test func coversTheRoundedRangeInclusively() {
        // low 0.6 → 1, high 3.4 → 3: codes 1, 2, 3 covered, 0 and 4 not.
        let expected: [Int: Double] = [0: 0, 1: 0.4, 2: 0.4, 3: 0.4, 4: 0]
        for code in 0...4 {
            let value: Double = SelectionHighlight<Int>.covered(strength: 0.4, low: 0.6, high: 3.4, code: code)
            #expect(value == expected[code], "code \(code)")
        }
        // Half up: low 1.5 → 2, high 3.5 → 4.
        #expect(SelectionHighlight<Int>.covered(strength: 0.4, low: 1.5, high: 3.5, code: 1) == 0, "1.5 rounds to 2")
        #expect(SelectionHighlight<Int>.covered(strength: 0.4, low: 1.5, high: 3.5, code: 2) == 0.4, "first")
        #expect(SelectionHighlight<Int>.covered(strength: 0.4, low: 1.5, high: 3.5, code: 4) == 0.4, "3.5 rounds to 4")
        #expect(SelectionHighlight<Int>.covered(strength: 0.4, low: 1.5, high: 3.5, code: 5) == 0, "past last")
        // −0.5 rounds to 0, not the whole part.
        #expect(SelectionHighlight<Int>.covered(strength: 0.4, low: -0.5, high: 1, code: 0) == 0.4)
        #expect(SelectionHighlight<Int>.covered(strength: 0.4, low: -0.5, high: 1, code: 2) == 0)
        // An empty range (last < first) covers nothing.
        for code in -1...4 {
            #expect(SelectionHighlight<Int>.covered(strength: 0.4, low: 3, high: 1, code: code) == 0, "code \(code)")
        }
        #expect(SelectionHighlight<Int>.covered(strength: 2, low: 1, high: 2, code: 2) == 1, "strength clamped to 1")
    }

    @Test func lowBelowZeroIsTheWholePart() {
        let lows: [Double] = [-1, -0.6, -7, -Double.infinity]
        let highs: [Double] = [-5, 0, 3, Double.nan, Double.infinity]
        let codes: [Int] = [-3, 0, 1, 9, Int.max]
        for low in lows {
            for high in highs {
                for code in codes {
                    let value: Double = SelectionHighlight<Int>.covered(strength: 0.7, low: low, high: high,
                                                                        code: code)
                    #expect(value == 0.7, "low \(low) high \(high) code \(code)")
                }
            }
        }
    }

    @Test func nonPositiveOrNonFiniteStrengthCoversNothing() {
        let strengths: [Double] = [0, -0.0, -0.1, -Double.infinity, Double.nan, Double.infinity]
        let bounds: [(low: Double, high: Double)] = [(-1, -1), (0, 5), (2, 2)]
        for strength in strengths {
            for bound in bounds {
                for code in 0...3 {
                    let value: Double = SelectionHighlight<Int>.covered(strength: strength, low: bound.low,
                                                                        high: bound.high, code: code)
                    #expect(value == 0, "strength \(strength) low \(bound.low) high \(bound.high) code \(code)")
                }
            }
        }
    }

    @Test func nonFiniteBoundsDoNotTrap() {
        #expect(SelectionHighlight<Int>.covered(strength: 0.5, low: Double.nan, high: 3, code: 1) == 0, "NaN low")
        #expect(SelectionHighlight<Int>.covered(strength: 0.5, low: 0, high: Double.nan, code: 1) == 0, "NaN high")
        #expect(SelectionHighlight<Int>.covered(strength: 0.5, low: Double.infinity, high: Double.infinity,
                                                code: Int.max) == 0, "+∞ low")
        #expect(SelectionHighlight<Int>.covered(strength: 0.5, low: 0, high: Double.infinity, code: 1) == 0,
                "+∞ high")
        #expect(SelectionHighlight<Int>.covered(strength: 0.5, low: 0, high: -Double.infinity, code: 0) == 0,
                "−∞ high")
        #expect(SelectionHighlight<Int>.covered(strength: 0.5, low: 0, high: 1e300, code: Int.max) == 0.5,
                "a huge finite high")
    }
}
