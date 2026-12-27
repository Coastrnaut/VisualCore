// DrawnStatePacerTests — feature R03-G18-06 T-R03G1806-003 (contract
// specs/r03-g18-06-touch-and-spatial-interaction/contracts/shared.md §L1 "Tests"; FR-R03G1806-010, SC-R03G1806-006).
// Every test counts in frame numbers; no clock is read. The long series check the three promises of the type by
// themselves: gaps of at least ten frames, at most six changes in every window of sixty, and the last wanted state on
// screen at most ten frames after the last request.
import Testing
import VisualCoreParameters

@Suite struct DrawnStatePacerTests {
    /// What a series drew: the state of every frame, and the frames on which it changed (the first frame is no change).
    struct Series {
        var drawn: [Int] = []
        var changes: [Int] = []
    }

    /// Runs `wanted` (one state per frame from frame 0), then `tail` frames that repeat the last request.
    static func run(_ wanted: [Int], tail: Int = 10) -> Series {
        var pacer: DrawnStatePacer<Int> = DrawnStatePacer<Int>()
        var series: Series = Series()
        for frame in 0..<(wanted.count + tail) {
            let ask: Int = wanted[min(frame, wanted.count - 1)]
            let shown: Int = pacer.state(at: frame, wanted: ask)
            if let last = series.drawn.last, last != shown { series.changes.append(frame) }
            series.drawn.append(shown)
        }
        return series
    }

    /// The three promises of the type for one series of requests; `least` guards against a series that never changes.
    static func check(_ wanted: [Int], least: Int, _ name: String) {
        let series: Series = run(wanted)
        #expect(series.changes.count >= least, "\(name): \(series.changes.count) changes")
        #expect(series.drawn.first == wanted.first, "\(name): the first state at once")
        var previous: Int = 0
        for change in series.changes {
            #expect(change - previous >= 10, "\(name): a change \(change - previous) frames after the last")
            previous = change
        }
        for start in 0..<max(series.drawn.count - 59, 1) {
            var inside: Int = 0
            for change in series.changes where change >= start && change < start + 60 { inside += 1 }
            #expect(inside <= 6, "\(name): \(inside) changes in the window from \(start)")
        }
        #expect(series.drawn.last == wanted.last, "\(name): the last wanted state within ten frames")
    }

    @Test func firstStateIsDrawnAtOnce() {
        var pacer: DrawnStatePacer<Int> = DrawnStatePacer<Int>()
        #expect(pacer.spacing == 10)
        #expect(pacer.drawn == nil && pacer.countedFrom == nil)
        #expect(pacer.isReady(at: 7))
        #expect(pacer.state(at: 7, wanted: 3) == 3)
        #expect(pacer.drawn == 3 && pacer.countedFrom == 7)
        #expect(!pacer.isReady(at: 7) && !pacer.isReady(at: 16) && pacer.isReady(at: 17))
    }

    @Test func spacingBelowOneActsAsOne() {
        for spacing in [0, -5, Int.min, 1] {
            var pacer: DrawnStatePacer<Int> = DrawnStatePacer<Int>(spacing: spacing)
            #expect(pacer.spacing == 1)
            #expect(pacer.state(at: 0, wanted: 1) == 1)
            #expect(pacer.state(at: 0, wanted: 2) == 1, "never two changes on one frame")
            #expect(pacer.state(at: 1, wanted: 2) == 2)
        }
        #expect(DrawnStatePacer<Int>(spacing: 24).spacing == 24)
    }

    @Test func changeWaitsForTheTenthFrame() {
        var pacer: DrawnStatePacer<String> = DrawnStatePacer<String>()
        #expect(pacer.state(at: 0, wanted: "A") == "A")
        for frame in 1...9 { #expect(pacer.state(at: frame, wanted: "B") == "A", "frame \(frame)") }
        #expect(pacer.state(at: 10, wanted: "B") == "B")
        #expect(pacer.countedFrom == 10)
    }

    @Test func newestWantedStateWins() {
        var pacer: DrawnStatePacer<String> = DrawnStatePacer<String>()
        var changes: [String] = []
        var last: String = pacer.state(at: 0, wanted: "A")
        for frame in 1...40 {
            let shown: String = pacer.state(at: frame, wanted: frame < 5 ? "B" : "C")
            if shown != last { changes.append("\(frame) \(shown)") }
            last = shown
        }
        #expect(changes == ["10 C"], "B is never drawn, C once")
    }

    @Test func returnToTheDrawnStateChangesNothing() {
        var pacer: DrawnStatePacer<String> = DrawnStatePacer<String>()
        pacer.state(at: 0, wanted: "A")
        for frame in 1...5 { #expect(pacer.state(at: frame, wanted: "B") == "A") }
        for frame in 6...30 { #expect(pacer.state(at: frame, wanted: "A") == "A") }
        #expect(pacer.countedFrom == 0, "nothing changed, so the count is still that of frame 0")
        #expect(pacer.state(at: 31, wanted: "B") == "B", "a wait that has run out is not begun again")
    }

    @Test func newStateOnEveryFrame() {
        Self.check(Array(0..<600), least: 59, "a new state on every frame")
    }

    @Test func twoStateScrub() {
        // Changes every 1, 2, 3, 7 and 11 frames: a finger that trembles between two ticks.
        for period in [1, 2, 3, 7, 11] {
            var wanted: [Int] = []
            for frame in 0..<600 { wanted.append((frame / period) % 2) }
            Self.check(wanted, least: 20, "two states, period \(period)")
        }
    }

    @Test func undoAndRedoBurst() {
        // Eight undo steps and eight redo steps, one every second frame, over and over; then rest.
        var wanted: [Int] = []
        for frame in 0..<600 {
            let step: Int = (frame / 2) % 16
            wanted.append(step < 8 ? 8 - step : step - 8)
        }
        Self.check(wanted, least: 40, "undo and redo")
    }

    @Test func replayAsksIsReady() {
        // A replay gives its next step only when it would be drawn at once, so every step is seen, in order.
        var pacer: DrawnStatePacer<Int> = DrawnStatePacer<Int>()
        var shown: [Int] = []
        var frames: [Int] = []
        var next: Int = 0
        for frame in 0..<600 where next < 40 {
            let before: DrawnStatePacer<Int> = pacer
            let ready: Bool = pacer.isReady(at: frame)
            #expect(pacer == before, "asking changes nothing")
            guard ready else {
                pacer.state(at: frame, wanted: next - 1)
                continue
            }
            #expect(pacer.state(at: frame, wanted: next) == next)
            shown.append(next)
            frames.append(frame)
            next += 1
        }
        #expect(shown == Array(0..<40))
        #expect(frames == (0..<40).map { (index: Int) -> Int in 10 * index })
    }

    @Test func repeatedFrameIsNoTime() {
        var pacer: DrawnStatePacer<Int> = DrawnStatePacer<Int>()
        pacer.state(at: 5, wanted: 1)
        for _ in 0..<30 { #expect(pacer.state(at: 5, wanted: 2) == 1) }
        for _ in 0..<30 { #expect(pacer.state(at: 14, wanted: 2) == 1) }
        #expect(pacer.countedFrom == 5)
        #expect(pacer.state(at: 15, wanted: 2) == 2)
    }

    @Test func lowerFrameCountsAfresh() {
        var pacer: DrawnStatePacer<Int> = DrawnStatePacer<Int>()
        pacer.state(at: 1000, wanted: 1)
        #expect(!pacer.isReady(at: 3), "a lower frame never draws at once")
        #expect(pacer.state(at: 3, wanted: 2) == 1)
        #expect(pacer.countedFrom == 3)
        for frame in 4...12 { #expect(pacer.state(at: frame, wanted: 2) == 1, "frame \(frame)") }
        #expect(pacer.state(at: 13, wanted: 2) == 2)
        // A count that falls again and again never lets a change through early.
        for frame in stride(from: 12, through: 0, by: -1) { #expect(pacer.state(at: frame, wanted: 3) == 2) }
        #expect(pacer.state(at: 9, wanted: 3) == 2)
        #expect(pacer.state(at: 10, wanted: 3) == 3)
    }

    @Test func extremeFramesDoNotTrap() {
        var pacer: DrawnStatePacer<Int> = DrawnStatePacer<Int>()
        #expect(pacer.state(at: Int.min, wanted: 1) == 1)
        #expect(pacer.isReady(at: Int.max))
        #expect(pacer.state(at: Int.max, wanted: 2) == 2)
        #expect(pacer.state(at: Int.max, wanted: 3) == 2)
        #expect(pacer.state(at: Int.min, wanted: 3) == 2, "the lowest frame after the highest counts afresh")
        #expect(pacer.state(at: Int.min + 10, wanted: 3) == 3)
        var wide: DrawnStatePacer<Int> = DrawnStatePacer<Int>(spacing: Int.max)
        wide.state(at: 0, wanted: 1)
        #expect(wide.state(at: Int.max - 1, wanted: 2) == 1)
        #expect(wide.state(at: Int.max, wanted: 2) == 2)
    }

    @Test func recordCountsFromTheStepsLastFrame() {
        var pacer: DrawnStatePacer<Int> = DrawnStatePacer<Int>()
        pacer.state(at: 0, wanted: 0)
        // A 16-frame step to state 1, drawn by the caller on frames 20 … 36.
        for frame in 20...36 { pacer.record(1, at: frame) }
        #expect(pacer.drawn == 1 && pacer.countedFrom == 36)
        for frame in 37...45 { #expect(pacer.state(at: frame, wanted: 0) == 1, "frame \(frame)") }
        #expect(pacer.state(at: 46, wanted: 0) == 0)
        // `record` never waits, and it accepts a lower frame.
        pacer.record(5, at: 47)
        #expect(pacer.drawn == 5 && pacer.countedFrom == 47)
        pacer.record(6, at: 2)
        #expect(pacer.countedFrom == 2 && !pacer.isReady(at: 11) && pacer.isReady(at: 12))
    }

    @Test func equalScriptsGiveEqualPacers() {
        var first: DrawnStatePacer<Int> = DrawnStatePacer<Int>()
        var second: DrawnStatePacer<Int> = DrawnStatePacer<Int>()
        for frame in 0..<200 {
            let wanted: Int = (frame * 7) % 5
            #expect(first.state(at: frame, wanted: wanted) == second.state(at: frame, wanted: wanted))
        }
        #expect(first == second)
        second.state(at: 201, wanted: 9)
        #expect(first != second)
    }
}
