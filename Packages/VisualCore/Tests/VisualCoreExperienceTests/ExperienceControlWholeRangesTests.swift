// ExperienceControlWholeRangesTests — feature R03-G05-08 T-R03G0508-031 (convergence round 1). The whole-number form
// of a control, `ExperienceControl.init(id:wholeRanges:)`, lifted from the per-game `declared(_:)` copies:
// - each integer range declares its bounds as doubles, in order, and equals the `ranges:` form;
// - a negative bound and a one-value range keep their exact bounds;
// - no ranges declares a control that takes no values; more than `maxValues` ranges are cut to `maxValues`;
// - the shared tail declares level.open and watch.start as 1 … 100, settings.tutorial 0 … 1 and settings.clues 0 … 2.
// Explicit types, plain loops; no clock, no random source.
import Foundation
import Testing
import VisualCoreExperience

@Suite("ExperienceControl whole ranges")
struct ExperienceControlWholeRangesTests {
    @Test("Integer bounds are declared as doubles, equal to the ranges form")
    func boundsAreDeclaredAsDoubles() {
        let whole: ExperienceControl = ExperienceControl(id: "spire.place", wholeRanges: [0...35, 0...5])
        let explicit: ExperienceControl = ExperienceControl(id: "spire.place", ranges: [0.0...35.0, 0.0...5.0])
        #expect(whole == explicit)
        #expect(whole.ranges.count == 2)
    }

    @Test("A negative bound and a one-value range keep their exact bounds")
    func negativeAndSingleBounds() {
        let control: ExperienceControl = ExperienceControl(id: "prism.turn", wholeRanges: [-1...1, 7...7])
        #expect(control.ranges[0].lowerBound == -1.0)
        #expect(control.ranges[0].upperBound == 1.0)
        #expect(control.ranges[1].lowerBound == 7.0)
        #expect(control.ranges[1].upperBound == 7.0)
    }

    @Test("No ranges takes no values; extra ranges are cut to maxValues")
    func emptyAndOverlong() {
        let none: ExperienceControl = ExperienceControl(id: "play.undo", wholeRanges: [])
        #expect(none.ranges.isEmpty)
        var many: [ClosedRange<Int>] = []
        for index in 0..<(ExperienceControl.maxValues + 3) {
            many.append(0...index)
        }
        let cut: ExperienceControl = ExperienceControl(id: "many", wholeRanges: many)
        #expect(cut.ranges.count == ExperienceControl.maxValues)
        #expect(cut.ranges[ExperienceControl.maxValues - 1].upperBound == Double(ExperienceControl.maxValues - 1))
    }

    @Test("The shared tail declares its ranges through the whole form")
    func tailRanges() {
        let tail: [ExperienceControl] = PuzzleCoreParts.tailControls(levelNumbers: 1...100, hints: true)
        var byID: [String: ExperienceControl] = [:]
        for control in tail {
            byID[control.id] = control
        }
        #expect(byID["level.open"] == ExperienceControl(id: "level.open", ranges: [1.0...100.0]))
        #expect(byID["watch.start"] == ExperienceControl(id: "watch.start", ranges: [1.0...100.0]))
        #expect(byID["settings.tutorial"] == ExperienceControl(id: "settings.tutorial", ranges: [0.0...1.0]))
        #expect(byID["settings.clues"] == ExperienceControl(id: "settings.clues", ranges: [0.0...2.0]))
    }
}
