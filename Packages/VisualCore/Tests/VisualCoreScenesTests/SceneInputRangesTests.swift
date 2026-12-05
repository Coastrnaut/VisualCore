// SceneInputRangesTests — feature R03-G05-06 T-R03G0506-005 (agent B; research D8; contract
// specs/r03-g05-06-touch-and-spatial-interaction/contracts/interaction.md). The shared input-setting ranges: step
// travel 8 … 64, touch radius 22 … 44, highlight gain 0 … 1; `check` is false for NaN, ±∞ and values outside and true
// at both ends and inside. Fixed inputs only, plain loops and explicit types (CI type-check rule).
import Testing
@testable import VisualCoreScenes

@Suite struct SceneInputRangesTests {
    @Test func theRanges() {
        #expect(SceneInputRanges.stepTravel == 8...64)
        #expect(SceneInputRanges.touchRadius == 22...44)
        #expect(SceneInputRanges.highlightGain == 0...1)
    }

    @Test func bothEndsAndInsideAreAccepted() {
        let ranges: [ClosedRange<Double>] = [
            SceneInputRanges.stepTravel, SceneInputRanges.touchRadius, SceneInputRanges.highlightGain,
        ]
        for range in ranges {
            #expect(SceneInputRanges.check(range.lowerBound, in: range))
            #expect(SceneInputRanges.check(range.upperBound, in: range))
            #expect(SceneInputRanges.check((range.lowerBound + range.upperBound) / 2, in: range))
        }
    }

    @Test func nonFiniteAndOutsideAreRefused() {
        let ranges: [ClosedRange<Double>] = [
            SceneInputRanges.stepTravel, SceneInputRanges.touchRadius, SceneInputRanges.highlightGain,
        ]
        for range in ranges {
            #expect(!SceneInputRanges.check(Double.nan, in: range))
            #expect(!SceneInputRanges.check(Double.infinity, in: range))
            #expect(!SceneInputRanges.check(-Double.infinity, in: range))
            #expect(!SceneInputRanges.check(range.lowerBound.nextDown, in: range))
            #expect(!SceneInputRanges.check(range.upperBound.nextUp, in: range))
        }
        #expect(!SceneInputRanges.check(7.9, in: SceneInputRanges.stepTravel))
        #expect(!SceneInputRanges.check(64.1, in: SceneInputRanges.stepTravel))
        #expect(!SceneInputRanges.check(21.9, in: SceneInputRanges.touchRadius))
        #expect(!SceneInputRanges.check(44.1, in: SceneInputRanges.touchRadius))
        #expect(!SceneInputRanges.check(-0.1, in: SceneInputRanges.highlightGain))
        #expect(!SceneInputRanges.check(1.1, in: SceneInputRanges.highlightGain))
    }

    @Test func aNonFiniteRangeEndStillRefusesInfinity() {
        let open: ClosedRange<Double> = 0...Double.infinity
        #expect(SceneInputRanges.check(5, in: open))
        #expect(!SceneInputRanges.check(Double.infinity, in: open))
    }
}
