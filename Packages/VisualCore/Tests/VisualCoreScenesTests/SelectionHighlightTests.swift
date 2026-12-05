// SelectionHighlightTests — feature R03-G05-06 T-R03G0506-005 (agent B; research D8; contract
// specs/r03-g05-06-touch-and-spatial-interaction/contracts/interaction.md). The shared selection-highlight rule: the
// strength of a gain is 0 for NaN, ±∞, negative and zero gains and min(gain, 1) otherwise; the cap is 0.40; a set key
// answers its strength and every other key 0; a nil key or a zero gain clears both fields. Fixed inputs only, plain
// loops and explicit types (CI type-check rule).
import Testing
@testable import VisualCoreScenes

@Suite struct SelectionHighlightTests {
    @Test func strengthOfAGain() {
        let zeros: [Double] = [Double.nan, Double.infinity, -Double.infinity, -0.1, 0, -0.0]
        for gain in zeros {
            #expect(SelectionHighlight<Int>.strength(gain) == 0)
        }
        #expect(SelectionHighlight<Int>.strength(0.5) == 0.5)
        #expect(SelectionHighlight<Int>.strength(1) == 1)
        #expect(SelectionHighlight<Int>.strength(3) == 1)
        #expect(SelectionHighlight<Int>.strength(Double.leastNonzeroMagnitude) == Double.leastNonzeroMagnitude)
    }

    @Test func theCapIsFortyHundredths() {
        #expect(SelectionHighlight<Int>.cap == 0.40)
        #expect(SelectionHighlight<String>.cap == 0.40)
    }

    @Test func startsWithNothingSelected() {
        let highlight: SelectionHighlight<Int> = SelectionHighlight<Int>()
        #expect(highlight.key == nil)
        #expect(highlight.strength == 0)
        #expect(highlight.strength(for: 0) == 0)
    }

    @Test func aSetKeyAnswersItsStrength() {
        var highlight: SelectionHighlight<Int> = SelectionHighlight<Int>()
        highlight.set(3, gain: 0.5)
        #expect(highlight.key == 3)
        #expect(highlight.strength == 0.5)
        #expect(highlight.strength(for: 3) == 0.5)
        for other in [0, 1, 2, 4, -3] {
            #expect(highlight.strength(for: other) == 0)
        }
        highlight.set(4, gain: 3)
        #expect(highlight.key == 4)
        #expect(highlight.strength(for: 4) == 1)
        #expect(highlight.strength(for: 3) == 0)
    }

    @Test func nilOrZeroStrengthClearsBoth() {
        let clearing: [Double] = [0, -0.1, Double.nan, Double.infinity, -Double.infinity]
        for gain in clearing {
            var highlight: SelectionHighlight<Int> = SelectionHighlight<Int>()
            highlight.set(2, gain: 0.7)
            highlight.set(2, gain: gain)
            #expect(highlight.key == nil)
            #expect(highlight.strength == 0)
            #expect(highlight.strength(for: 2) == 0)
            #expect(highlight == SelectionHighlight<Int>())
        }
        var highlight: SelectionHighlight<Int> = SelectionHighlight<Int>()
        highlight.set(2, gain: 0.7)
        highlight.set(nil, gain: 0.7)
        #expect(highlight.key == nil)
        #expect(highlight.strength == 0)
        #expect(highlight == SelectionHighlight<Int>())
    }

    @Test func anyEquatableKey() {
        var highlight: SelectionHighlight<String> = SelectionHighlight<String>()
        highlight.set("ring", gain: 0.25)
        #expect(highlight.strength(for: "ring") == 0.25)
        #expect(highlight.strength(for: "prism") == 0)
        var same: SelectionHighlight<String> = SelectionHighlight<String>()
        same.set("ring", gain: 0.25)
        #expect(highlight == same)
    }

    @Test func storedStrengthStaysInRange() {
        var gains: [Double] = [Double.nan, Double.infinity, -Double.infinity]
        for step in -20...40 {
            gains.append(Double(step) * 0.1)
        }
        for gain in gains {
            var highlight: SelectionHighlight<Int> = SelectionHighlight<Int>()
            highlight.set(1, gain: gain)
            #expect(highlight.strength >= 0 && highlight.strength <= 1)
            #expect((highlight.key == nil) == (highlight.strength == 0))
            #expect(highlight.strength == SelectionHighlight<Int>.strength(gain))
        }
    }
}
