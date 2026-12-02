// HUDScaleTests — feature R03-F08 T-R03F08-010 (US5; FR-R03F08-010; SC-R03F08-007; clarification Q4).
import Testing
import VisualCoreExperience

@Suite struct HUDScaleTests {
    @Test func defaultAndSmallerStepsKeepFactorOne() throws {
        for step: Int in -3...0 {
            let factor: Double = try HUDScale.factor(step: step)
            #expect(factor == 1.0)
        }
    }

    @Test func factorNeverDecreasesAcrossSteps() throws {
        var previous: Double = try HUDScale.factor(step: -3)
        for step: Int in -2...8 {
            let factor: Double = try HUDScale.factor(step: step)
            #expect(factor >= previous)
            #expect(factor <= HUDScale.defaultMaximum)
            previous = factor
        }
    }

    @Test func defaultMaximumCapsLargestStep() throws {
        let factor: Double = try HUDScale.factor(step: 8)
        #expect(abs(factor - 1.8) < 1e-12)
    }

    @Test func maximumTwoLeavesLargestStepAtOnePointEight() throws {
        let factor: Double = try HUDScale.factor(step: 8, maximum: 2.0)
        #expect(abs(factor - 1.8) < 1e-12)
    }

    @Test func lowMaximumCapsFactor() throws {
        let factor: Double = try HUDScale.factor(step: 5, maximum: 1.2)
        #expect(factor == 1.2)
    }

    @Test func touchTargetNeverDropsUnderMinimum() throws {
        #expect(HUDScale.minimumTarget == 44)
        for step: Int in -3...8 {
            let factor: Double = try HUDScale.factor(step: step)
            let target: Double = try HUDScale.touchTarget(step: step)
            #expect(target >= 44)
            if factor > 1.0 {
                #expect(abs(target - 44 * factor) < 1e-9)
            } else {
                #expect(target == 44)
            }
        }
    }

    @Test func refusedMaximumsNameTheValue() {
        let refused: [Double] = [0.9, 2.1]
        for maximum: Double in refused {
            #expect(throws: HUDScaleError.maximum(maximum)) { try HUDScale.factor(step: 1, maximum: maximum) }
            #expect(throws: HUDScaleError.maximum(maximum)) { try HUDScale.touchTarget(step: 1, maximum: maximum) }
            #expect(HUDScaleError.maximum(maximum).reasonCode == "r3-f08.hud")
        }
    }

    @Test func notANumberMaximumIsRefused() {
        var caught: HUDScaleError?
        do throws(HUDScaleError) {
            _ = try HUDScale.factor(step: 1, maximum: Double.nan)
        } catch {
            caught = error
        }
        guard case .maximum(let value)? = caught else {
            Issue.record("expected HUDScaleError.maximum, got \(String(describing: caught))")
            return
        }
        #expect(value.isNaN)
        #expect(caught?.reasonCode == "r3-f08.hud")
    }

    @Test func refusedStepsNameTheStep() {
        let refused: [Int] = [9, -4]
        for step: Int in refused {
            #expect(throws: HUDScaleError.step(step)) { try HUDScale.factor(step: step) }
            #expect(throws: HUDScaleError.step(step)) { try HUDScale.touchTarget(step: step) }
            #expect(HUDScaleError.step(step).reasonCode == "r3-f08.hud")
        }
    }
}
