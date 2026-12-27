// TickScrubSessionTests — feature R03-G19-06, second lift (contract
// specs/r03-g19-06-touch-and-spatial-interaction/contracts/shared.md §4, properties S1 … S4). Integer arithmetic only.
import Testing
import VisualCoreScenes

@Suite struct TickScrubSessionTests {
    /// Every start of every `last` 0 … 6 with steps −9 … 9.
    private static func each(_ body: (_ last: Int, _ start: Int, _ steps: Int) -> Void) {
        for last in 0...6 {
            for start in 0...last {
                for steps in -9...9 { body(last, start, steps) }
            }
        }
    }

    @Test func wantedTickStaysInRange() {
        let none: TickScrubSession = TickScrubSession(tick: 3, last: -1)
        #expect(none.last == 0 && none.wantedTick == 0, "one tick only")
        for tick in [Int.min, -1, 0, 3, 5, 6, Int.max] {
            var session: TickScrubSession = TickScrubSession(tick: tick, last: 5)
            #expect(session.wantedTick == min(max(tick, 0), 5) && session.pending == nil && !session.isTouchEnded)
            for steps in [Int.max, Int.min, 0] {
                session.move(to: steps)
                #expect((0...5).contains(session.wantedTick), "\(tick) and \(steps)")
            }
            session.show(tick)
            #expect(session.wantedTick == min(max(tick, 0), 5) && session.pending == nil, "show ends a scrub")
        }
    }

    @Test func movesCountFromTheFirstTick() {
        Self.each { (last: Int, start: Int, steps: Int) in
            var session: TickScrubSession = TickScrubSession(tick: start, last: last)
            session.move(to: 9)
            session.move(to: steps)
            #expect(session.wantedTick == TickScrub.moved(start, by: steps, last: last))
            #expect(session.pending?.start == start && session.pending?.steps == steps)
        }
    }

    @Test func discardAndCommandReturnToTheStart() {
        Self.each { (last: Int, start: Int, steps: Int) in
            var discarded: TickScrubSession = TickScrubSession(tick: start, last: last)
            discarded.discard()
            #expect(discarded.wantedTick == start, "nothing to discard")
            discarded.move(to: steps)
            var commanded: TickScrubSession = discarded
            discarded.discard()
            #expect(discarded.wantedTick == start && discarded.pending == nil && !discarded.isTouchEnded)
            commanded.endForCommand(isTouched: true)
            #expect(commanded.wantedTick == start && commanded.pending == nil && commanded.isTouchEnded)
        }
    }

    @Test func keepChangesNoTick() {
        Self.each { (last: Int, start: Int, steps: Int) in
            var session: TickScrubSession = TickScrubSession(tick: start, last: last)
            session.keep()
            #expect(session.wantedTick == start)
            session.move(to: steps)
            let shown: Int = session.wantedTick
            session.keep()
            #expect(session.wantedTick == shown && session.pending == nil)
            session.move(to: 1)
            #expect(session.pending?.start == shown, "the next scrub starts where the last one ended")
        }
    }

    @Test func onlyACommandUnderAFingerEndsTheTouch() {
        var session: TickScrubSession = TickScrubSession(tick: 2, last: 5)
        session.endForCommand(isTouched: false)
        #expect(!session.isTouchEnded, "no finger is down")
        session.endForCommand(isTouched: true)
        session.move(to: 1)
        session.keep()
        session.discard()
        session.show(4)
        session.endForCommand(isTouched: false)
        #expect(session.isTouchEnded, "only a new touch clears it")
        session.touchBegan()
        #expect(!session.isTouchEnded && session.wantedTick == 4)
    }
}
