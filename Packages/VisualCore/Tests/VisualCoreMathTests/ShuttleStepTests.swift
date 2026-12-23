// ShuttleStepTests — feature R03-G19-01 T-R03G1901-003 (FR-R03G1901-004; research S1).
// The shared integer shuttle against a triangle wave computed here: for every amplitude 1 … 6, offset and direction,
// the initialiser accepts exactly the valid starts (|offset| ≤ amplitude, direction ±1, inward at the ends); from
// every accepted start, 8 × amplitude steps equal the wave of period 4 × amplitude read at a phase (never leaving
// −amplitude … +amplitude, reversing exactly at ±amplitude). Extreme values step and refuse without overflow, and
// coding round-trips and refuses invalid values. Explicit types, plain loops.
import Foundation
import Testing
@testable import VisualCoreMath

@Suite struct ShuttleStepTests {
    /// The triangle wave of amplitude `a` at phase `phase` (taken modulo 4a): 0 at phase 0, rising to +a at phase a,
    /// falling to −a at phase 3a and rising back to 0 at phase 4a.
    private static func wave(_ phase: Int, _ a: Int) -> Int {
        let period: Int = 4 * a
        let p: Int = ((phase % period) + period) % period
        if p <= a { return p }
        if p <= 3 * a { return 2 * a - p }
        return p - period
    }

    /// The phase of the wave of amplitude `a` at which it shows `offset` and moves in `direction` next.
    private static func phase(offset: Int, direction: Int, _ a: Int) -> Int {
        if direction == 1 { return offset >= 0 ? offset : 4 * a + offset }
        return 2 * a - offset
    }

    /// Whether the initialiser should accept (a, o, d), written out from the contract.
    private static func valid(_ a: Int, _ o: Int, _ d: Int) -> Bool {
        if a < 1 { return false }
        if o > a || o < -a { return false }
        if d != 1 && d != -1 { return false }
        if o == a && d == 1 { return false }
        if o == -a && d == -1 { return false }
        return true
    }

    @Test func initialiserAcceptsExactlyTheValidStarts() {
        var accepted: Int = 0
        for a in -1...6 {
            for o in (-a - 2)...(a + 2) {
                for d in -2...2 {
                    let shuttle: ShuttleStep? = ShuttleStep(amplitude: a, offset: o, direction: d)
                    let expected: Bool = Self.valid(a, o, d)
                    #expect((shuttle != nil) == expected, "a \(a) o \(o) d \(d)")
                    if let shuttle {
                        accepted += 1
                        #expect(shuttle.amplitude == a)
                        #expect(shuttle.offset == o)
                        #expect(shuttle.direction == d)
                    }
                }
            }
        }
        // Σ over a = 1 … 6 of 2 × (2a + 1) − 2 = 4a: 4 × 21 = 84 accepted starts.
        #expect(accepted == 84)
    }

    @Test func refusesTheNamedInvalidStarts() {
        #expect(ShuttleStep(amplitude: 0, offset: 0, direction: 1) == nil)
        #expect(ShuttleStep(amplitude: -3, offset: 0, direction: 1) == nil)
        #expect(ShuttleStep(amplitude: 2, offset: 3, direction: -1) == nil)
        #expect(ShuttleStep(amplitude: 2, offset: -3, direction: 1) == nil)
        #expect(ShuttleStep(amplitude: 2, offset: 0, direction: 0) == nil)
        #expect(ShuttleStep(amplitude: 2, offset: 0, direction: 2) == nil)
        #expect(ShuttleStep(amplitude: 2, offset: 2, direction: 1) == nil)
        #expect(ShuttleStep(amplitude: 2, offset: -2, direction: -1) == nil)
        #expect(ShuttleStep(amplitude: 2, offset: 2, direction: -1) != nil)
        #expect(ShuttleStep(amplitude: 2, offset: -2, direction: 1) != nil)
    }

    @Test func stepsFollowTheTriangleWave() {
        for a in 1...6 {
            for o in -a...a {
                for d in [-1, 1] {
                    guard var shuttle = ShuttleStep(amplitude: a, offset: o, direction: d) else { continue }
                    let start: ShuttleStep = shuttle
                    let phase0: Int = Self.phase(offset: o, direction: d, a)
                    #expect(Self.wave(phase0, a) == o, "a \(a) o \(o) d \(d): phase \(phase0)")
                    for k in 1...(8 * a) {
                        shuttle = shuttle.stepped()
                        let expected: Int = Self.wave(phase0 + k, a)
                        let ahead: Int = Self.wave(phase0 + k + 1, a)
                        #expect(shuttle.offset == expected, "a \(a) o \(o) d \(d) step \(k)")
                        #expect(shuttle.direction == ahead - expected, "a \(a) o \(o) d \(d) step \(k) direction")
                        #expect(shuttle.offset >= -a && shuttle.offset <= a)
                        #expect(shuttle.amplitude == a)
                        if k % (4 * a) == 0 { #expect(shuttle == start, "a \(a) o \(o) d \(d) period at \(k)") }
                    }
                }
            }
        }
    }

    @Test func reversesExactlyAtTheEnds() {
        guard let rising = ShuttleStep(amplitude: 2, offset: 1, direction: 1) else {
            Issue.record("(2, 1, +1) refused")
            return
        }
        let top: ShuttleStep = rising.stepped()
        #expect(top.offset == 2)
        #expect(top.direction == -1)
        let down: ShuttleStep = top.stepped()
        #expect(down.offset == 1)
        #expect(down.direction == -1)
        guard let one = ShuttleStep(amplitude: 1, offset: 0, direction: -1) else {
            Issue.record("(1, 0, -1) refused")
            return
        }
        let bottom: ShuttleStep = one.stepped()
        #expect(bottom.offset == -1)
        #expect(bottom.direction == 1)
        #expect(bottom.stepped().offset == 0)
        #expect(bottom.stepped().direction == 1)
    }

    @Test func extremeValuesStepWithoutOverflow() {
        let top: ShuttleStep? = ShuttleStep(amplitude: Int.max, offset: Int.max, direction: -1)
        #expect(top?.stepped().offset == Int.max - 1)
        #expect(top?.stepped().direction == -1)
        let bottom: ShuttleStep? = ShuttleStep(amplitude: Int.max, offset: -Int.max, direction: 1)
        #expect(bottom?.stepped().offset == -Int.max + 1)
        #expect(bottom?.stepped().direction == 1)
        let nearTop: ShuttleStep? = ShuttleStep(amplitude: Int.max, offset: Int.max - 1, direction: 1)
        #expect(nearTop?.stepped().offset == Int.max)
        #expect(nearTop?.stepped().direction == -1)
        #expect(ShuttleStep(amplitude: Int.max, offset: Int.min, direction: 1) == nil)
        #expect(ShuttleStep(amplitude: Int.min, offset: 0, direction: 1) == nil)
        #expect(ShuttleStep(amplitude: Int.max, offset: Int.max, direction: 1) == nil)
    }

    @Test func codingRoundTripsAndRefusesInvalidValues() throws {
        guard let shuttle = ShuttleStep(amplitude: 3, offset: -1, direction: 1) else {
            Issue.record("(3, -1, +1) refused")
            return
        }
        let encoder: JSONEncoder = JSONEncoder()
        encoder.outputFormatting = [.sortedKeys]
        let data: Data = try encoder.encode(shuttle)
        let text: String = String(decoding: data, as: UTF8.self)
        #expect(text == #"{"amplitude":3,"direction":1,"offset":-1}"#)
        let decoded: ShuttleStep = try JSONDecoder().decode(ShuttleStep.self, from: data)
        #expect(decoded == shuttle)
        let invalid: [String] = [
            #"{"amplitude":0,"direction":1,"offset":0}"#,
            #"{"amplitude":2,"direction":1,"offset":3}"#,
            #"{"amplitude":2,"direction":0,"offset":0}"#,
            #"{"amplitude":2,"direction":1,"offset":2}"#,
            #"{"amplitude":2,"direction":-1,"offset":-2}"#,
            #"{"amplitude":2,"offset":0}"#,
        ]
        for json in invalid {
            #expect(throws: (any Error).self, "\(json)") {
                _ = try JSONDecoder().decode(ShuttleStep.self, from: Data(json.utf8))
            }
        }
    }
}
