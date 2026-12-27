// TickScrubTests — feature R03-G19-06 T-R03G1906-005 (contract
// specs/r03-g19-06-touch-and-spatial-interaction/contracts/shared.md §2; FR-R03G1906-005, SC-R03G1906-001). Integer
// arithmetic only: both ends, the way back after an overshoot, the largest step counts and the refused starts.
import Testing
import VisualCoreScenes

@Suite struct TickScrubTests {
    @Test func tickClampsAtBothEnds() throws {
        var scrub: TickScrub = try #require(TickScrub(start: 2, last: 5))
        let wanted: [Int] = [0, 0, 0, 1, 2, 3, 4, 5, 5, 5]
        for (index, tick) in wanted.enumerated() {
            scrub.move(to: index - 4)
            #expect(scrub.tick == tick, "\(index - 4) steps")
            #expect(TickScrub.moved(2, by: index - 4, last: 5) == tick, "\(index - 4) steps")
        }
        var still: TickScrub = try #require(TickScrub(start: 0, last: 0))
        for steps in [-1, 0, 1] {
            still.move(to: steps)
            #expect(still.tick == 0, "one tick only")
        }
    }

    @Test func overshootAndReturn() throws {
        var scrub: TickScrub = try #require(TickScrub(start: 2, last: 5))
        scrub.move(to: 9)
        #expect(scrub.steps == 9 && scrub.tick == 5, "the steps stay unclamped")
        scrub.move(to: 2)
        #expect(scrub.steps == 2 && scrub.tick == 4, "counted from the start, not from the end reached")
        scrub.move(to: 0)
        #expect(scrub.steps == 0 && scrub.tick == 2)
        scrub.move(to: -9)
        #expect(scrub.steps == -9 && scrub.tick == 0)
        scrub.move(to: -1)
        #expect(scrub.tick == 1)
    }

    @Test func movedSaturates() throws {
        #expect(TickScrub.moved(3, by: Int.max, last: 5) == 5)
        #expect(TickScrub.moved(3, by: Int.min, last: 5) == 0)
        #expect(TickScrub.moved(Int.max, by: Int.max, last: Int.max) == Int.max)
        #expect(TickScrub.moved(Int.max, by: 1, last: 5) == 5)
        #expect(TickScrub.moved(Int.min, by: Int.min, last: 5) == 0)
        #expect(TickScrub.moved(0, by: Int.min, last: Int.max) == 0)
        #expect(TickScrub.moved(Int.max, by: -1, last: Int.max) == Int.max - 1)
        var scrub: TickScrub = try #require(TickScrub(start: 3, last: 5))
        scrub.move(to: Int.max)
        #expect(scrub.steps == Int.max && scrub.tick == 5)
        scrub.move(to: Int.min)
        #expect(scrub.steps == Int.min && scrub.tick == 0)
    }

    @Test func initRefusesOutOfRange() {
        #expect(TickScrub(start: -1, last: 5) == nil)
        #expect(TickScrub(start: 6, last: 5) == nil)
        #expect(TickScrub(start: 0, last: -1) == nil)
        #expect(TickScrub(start: -1, last: -1) == nil)
        #expect(TickScrub(start: 0, last: 5) != nil)
        #expect(TickScrub(start: 5, last: 5) != nil)
        #expect(TickScrub(start: 0, last: 0) != nil)
    }

    @Test func startIsKept() throws {
        var scrub: TickScrub = try #require(TickScrub(start: 4, last: 10))
        let fresh: TickScrub = scrub
        #expect(scrub.steps == 0 && scrub.tick == 4)
        for steps in [1, 7, -20, Int.max, Int.min] {
            scrub.move(to: steps)
            #expect(scrub.start == 4 && scrub.last == 10, "\(steps) steps")
            #expect(scrub != fresh)
        }
        scrub.move(to: 0)
        #expect(scrub == fresh)
    }
}
