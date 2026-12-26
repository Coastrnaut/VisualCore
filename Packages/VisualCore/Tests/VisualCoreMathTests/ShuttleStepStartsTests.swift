// ShuttleStepStartsTests — feature R03-G20-03 T-R03G2003-004 (FR-R03G2003-012; research D1; contract
// specs/r03-g20-03-procedural-level-compiler-and-autho/contracts/lifts.md §L2). The inverse of
// ``ShuttleStep/stepped()``: for every amplitude 1 … 5, offset −A … +A and tick count 0 … 12A, ``ShuttleStep/starts``
// equals, in order, every valid start that stands on the offset after that many steps, offset ascending and +1 before
// −1 (two starts for an inner offset, one at an end; 1,535 checks); refusals of out-of-range arguments; and amplitude
// `Int.max` / 4 with `Int.max` ticks gives its two starts without trapping (research D1 overflow finding). Explicit
// types and plain loops (CI type-check rule); short and fast.
import Testing
import VisualCoreMath

@Suite struct ShuttleStepStartsTests {
    /// Equal to brute force over every valid start, amplitude 1 … 5, every offset, ticks 0 … 12A (1,535 checks).
    @Test func equalsBruteForce() {
        var checked: Int = 0
        let directions: [Int] = [1, -1]
        for amplitude in 1...5 {
            var states: [ShuttleStep] = []
            for offset in -amplitude...amplitude {
                for direction in directions {
                    if let state = ShuttleStep(amplitude: amplitude, offset: offset, direction: direction) {
                        states.append(state)
                    }
                }
            }
            for ticks in 0...(12 * amplitude) {
                for offset in -amplitude...amplitude {
                    var expected: [ShuttleStep] = []
                    for start in states {
                        var state: ShuttleStep = start
                        for _ in 0..<ticks { state = state.stepped() }
                        if state.offset == offset { expected.append(start) }
                    }
                    let found: [ShuttleStep] = ShuttleStep.starts(
                        amplitude: amplitude, standingAt: offset, afterTicks: ticks)
                    #expect(found == expected, "amplitude \(amplitude) offset \(offset) ticks \(ticks)")
                    let atEnd: Bool = offset == amplitude || offset == -amplitude
                    #expect(found.count == (atEnd ? 1 : 2), "amplitude \(amplitude) offset \(offset) ticks \(ticks)")
                    checked += 1
                }
            }
        }
        #expect(checked == 1_535)
    }

    /// Amplitude 0, an offset beyond ±amplitude, negative ticks and amplitude `Int.max` (above `Int.max` / 4) give [].
    @Test func refusals() {
        #expect(ShuttleStep.starts(amplitude: 0, standingAt: 0, afterTicks: 0).isEmpty)
        #expect(ShuttleStep.starts(amplitude: -1, standingAt: 0, afterTicks: 0).isEmpty)
        #expect(ShuttleStep.starts(amplitude: 2, standingAt: 3, afterTicks: 0).isEmpty)
        #expect(ShuttleStep.starts(amplitude: 2, standingAt: -3, afterTicks: 0).isEmpty)
        #expect(ShuttleStep.starts(amplitude: 2, standingAt: 0, afterTicks: -1).isEmpty)
        #expect(ShuttleStep.starts(amplitude: Int.max, standingAt: 0, afterTicks: 5).isEmpty)
        #expect(ShuttleStep.starts(amplitude: Int.max / 4 + 1, standingAt: 0, afterTicks: 5).isEmpty)
    }

    /// Amplitude `Int.max` / 4 and `Int.max` ticks (`Int.max` mod 4 × amplitude is 3): the two starts are offset −3
    /// moving +1 and offset +3 moving −1, and each stands on offset 0 after three steps; nothing traps.
    @Test func extremeAmplitudeDoesNotTrap() throws {
        let amplitude: Int = Int.max / 4
        let found: [ShuttleStep] = ShuttleStep.starts(amplitude: amplitude, standingAt: 0, afterTicks: Int.max)
        #expect(found.count == 2)
        let first: ShuttleStep = try #require(ShuttleStep(amplitude: amplitude, offset: -3, direction: 1))
        let second: ShuttleStep = try #require(ShuttleStep(amplitude: amplitude, offset: 3, direction: -1))
        let expected: [ShuttleStep] = [first, second]
        #expect(found == expected)
        for start in found {
            var state: ShuttleStep = start
            for _ in 0..<3 { state = state.stepped() }
            #expect(state.offset == 0)
        }
    }
}
