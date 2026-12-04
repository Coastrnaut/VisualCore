// GuideCelebrationClockTests — feature R03-G03-10, task T-R03G0310-030: the shared solve celebration clock and the
// clue button's title, as the three round-three presenters computed them before the lift.
import Testing
import VisualCoreExperience

@Suite struct GuideCelebrationClockTests {
    @Test func unsolvedFramesGiveOneAndClear() {
        var clock: GuideCelebrationClock = GuideCelebrationClock()
        #expect(clock.factor(solved: false, fingerprint: "a", time: 3, reduced: false) == 1)
        #expect(clock.fingerprint == nil && clock.start == nil)
        _ = clock.factor(solved: true, fingerprint: "a", time: 1, reduced: false)
        #expect(clock.factor(solved: false, fingerprint: "a", time: 1.1, reduced: false) == 1)
        #expect(clock == GuideCelebrationClock(), "an unsolved frame clears the celebration")
    }

    @Test func theCurveRunsFromTheFirstSolvedFrame() {
        var clock: GuideCelebrationClock = GuideCelebrationClock()
        #expect(clock.factor(solved: true, fingerprint: "a", time: 10, reduced: false) == 1, "t = 0 gives 1")
        #expect(clock.start == 10)
        let peak: Double = clock.factor(solved: true, fingerprint: "a", time: 10.15, reduced: false)
        #expect(peak == GuideCelebration.glowFactor(t: 10.15 - 10, reduced: false))
        #expect(clock.factor(solved: true, fingerprint: "a", time: 11, reduced: false) == 1, "ended after 0.6 s")
        #expect(clock.start == 10, "the same solve keeps its start")
    }

    @Test func aNewSolveRestartsAndReducedUsesTheRamp() {
        var clock: GuideCelebrationClock = GuideCelebrationClock()
        _ = clock.factor(solved: true, fingerprint: "a", time: 1, reduced: true)
        #expect(clock.factor(solved: true, fingerprint: "b", time: 5, reduced: true) == 1, "restarted at 5")
        #expect(clock.start == 5 && clock.fingerprint == "b")
        #expect(clock.factor(solved: true, fingerprint: "b", time: 5.5, reduced: true)
                == GuideCelebration.glowFactor(t: 0.5, reduced: true))
        #expect(clock.factor(solved: true, fingerprint: "b", time: 9, reduced: true) == 1.25, "held at 1.25")
    }

    @Test func aBadTimeCountsAsZero() {
        var clock: GuideCelebrationClock = GuideCelebrationClock()
        #expect(clock.factor(solved: true, fingerprint: "a", time: .nan, reduced: false) == 1)
        #expect(clock.start == 0)
        var negative: GuideCelebrationClock = GuideCelebrationClock()
        _ = negative.factor(solved: true, fingerprint: "a", time: -4, reduced: false)
        #expect(negative.start == 0)
    }

    @Test func theClueTitleNamesTheSetting() {
        #expect(GuideSettings.cluesTitle(0) == "Clues: system")
        #expect(GuideSettings.cluesTitle(1) == "Clues: on")
        #expect(GuideSettings.cluesTitle(2) == "Clues: off")
        #expect(GuideSettings.cluesTitle(7) == "Clues: system")
    }
}
