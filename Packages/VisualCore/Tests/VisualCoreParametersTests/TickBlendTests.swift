// TickBlendTests — feature R03-G19-05 T-R03G1905-004 (agent A) (contracts/tick-blend.md; FR-R03G1905-006,
// FR-R03G1905-012; SC-R03G1905-004). A step forward at frame i and the step back at frame N − i build equal values with
// bit-equal τ over 11,400 pairs, while a blend written from the direction of travel differs in 176 of them; the ends
// are exact; the progress never decreases; ticks that are not adjacent and frames outside the step are refused;
// negative ticks are allowed.
import Testing
import VisualCoreMath
@testable import VisualCoreParameters

@Suite("TickBlend: the reversible blend between two adjacent ticks")
struct TickBlendTests {
    /// The lengths of the mirrored grid; with the lower ticks 0 … 119 it has 120 · Σ (N + 1) = 11,400 pairs.
    static let lengths: ClosedRange<Int> = 16...20
    static let lowerTicks: ClosedRange<Int> = 0...119

    /// The blend written from the direction of travel, the form the type replaces: b + (a − b) · ease(j ÷ N).
    static func travelForm(from b: Int, to a: Int, frame j: Int, length: Int) -> Double {
        Double(b) + Double(a - b) * ease(Double(j) / Double(length), .sine, .inOut)
    }

    @Test("Mirrored frames are equal values with bit-equal τ; the direction-of-travel form differs in 176 pairs")
    func mirroredFramesAreEqual() throws {
        var pairs: Int = 0
        var unequal: Int = 0
        var otherBits: Int = 0
        var travelMismatches: Int = 0
        for length in Self.lengths {
            for lower in Self.lowerTicks {
                for i in 0...length {
                    let forward: TickBlend = try #require(
                        TickBlend(from: lower, to: lower + 1, frame: i, length: length))
                    let backward: TickBlend = try #require(
                        TickBlend(from: lower + 1, to: lower, frame: length - i, length: length))
                    pairs += 1
                    if forward != backward { unequal += 1 }
                    if forward.tau.bitPattern != backward.tau.bitPattern { otherBits += 1 }
                    let travelled: Double = Self.travelForm(from: lower + 1, to: lower, frame: length - i,
                                                            length: length)
                    if travelled != forward.tau { travelMismatches += 1 }
                }
            }
        }
        print("PROBE tick-blend \(pairs) \(unequal) \(otherBits) travel=\(travelMismatches)")
        #expect(pairs == 11_400)
        #expect(unequal == 0)
        #expect(otherBits == 0)
        #expect(travelMismatches == 176)
    }

    @Test("Frame 0 is the lower tick and frame N the upper one exactly; half way is 0.5")
    func endsAreExact() throws {
        for length in Self.lengths {
            for lower in Self.lowerTicks {
                let first: TickBlend = try #require(TickBlend(from: lower, to: lower + 1, frame: 0, length: length))
                let last: TickBlend = try #require(
                    TickBlend(from: lower, to: lower + 1, frame: length, length: length))
                #expect(first.progress == 0)
                #expect(first.tau == Double(lower))
                #expect(first.restingTick == lower)
                #expect(last.progress == 1)
                #expect(last.tau == Double(lower + 1))
                #expect(last.restingTick == lower + 1)
                for i in 1..<length {
                    let between: TickBlend = try #require(
                        TickBlend(from: lower, to: lower + 1, frame: i, length: length))
                    #expect(between.restingTick == nil)
                    #expect(between.progress > 0 && between.progress < 1)
                }
            }
        }
        let half: TickBlend = try #require(TickBlend(from: 0, to: 1, frame: 9, length: 18))
        #expect(half.progress == 0.5)
        #expect(half.tau == 0.5)
        // A backward frame is stored from the lower tick: frame 0 of the step 3 → 2 rests on 3.
        let back: TickBlend = try #require(TickBlend(from: 3, to: 2, frame: 0, length: 18))
        #expect(back.lower == 2)
        #expect(back.frame == 18)
        #expect(back.length == 18)
        #expect(back.restingTick == 3)
    }

    @Test("The progress never decreases within a step", arguments: 1...60)
    func progressNeverDecreases(length: Int) throws {
        var previous: Double = -1
        for i in 0...length {
            let blend: TickBlend = try #require(TickBlend(from: 7, to: 8, frame: i, length: length))
            #expect(blend.progress >= previous)
            #expect(blend.progress >= 0 && blend.progress <= 1)
            previous = blend.progress
        }
        #expect(previous == 1)
    }

    @Test("Only adjacent ticks blend; the widest distance does not trap")
    func onlyAdjacentTicksBlend() {
        #expect(TickBlend(from: 4, to: 4, frame: 1, length: 18) == nil)
        #expect(TickBlend(from: 0, to: 2, frame: 1, length: 18) == nil)
        #expect(TickBlend(from: 2, to: 0, frame: 1, length: 18) == nil)
        #expect(TickBlend(from: Int.min, to: Int.max, frame: 1, length: 18) == nil)
        #expect(TickBlend(from: Int.max, to: Int.min, frame: 1, length: 18) == nil)
        #expect(TickBlend(from: 0, to: 1, frame: 1, length: 18) != nil)
        #expect(TickBlend(from: 1, to: 0, frame: 1, length: 18) != nil)
        // The highest step ends on Int.max and its resting tick is formed without a trap.
        let top: TickBlend? = TickBlend(from: Int.max - 1, to: Int.max, frame: 18, length: 18)
        #expect(top?.restingTick == Int.max)
    }

    @Test("A length below 1 and a frame outside 0 … N are refused")
    func badFramesAreRefused() {
        #expect(TickBlend(from: 0, to: 1, frame: 0, length: 0) == nil)
        #expect(TickBlend(from: 0, to: 1, frame: 0, length: -1) == nil)
        for length in Self.lengths {
            #expect(TickBlend(from: 0, to: 1, frame: -1, length: length) == nil)
            #expect(TickBlend(from: 0, to: 1, frame: length + 1, length: length) == nil)
            #expect(TickBlend(from: 1, to: 0, frame: -1, length: length) == nil)
            #expect(TickBlend(from: 1, to: 0, frame: length + 1, length: length) == nil)
        }
    }

    @Test("Negative ticks blend like any other, forward and back")
    func negativeTicksAreAllowed() throws {
        for i in 0...18 {
            let forward: TickBlend = try #require(TickBlend(from: -1, to: 0, frame: i, length: 18))
            let backward: TickBlend = try #require(TickBlend(from: 0, to: -1, frame: 18 - i, length: 18))
            #expect(forward == backward)
            #expect(forward.lower == -1)
            #expect(forward.tau == -1 + forward.progress)
        }
        #expect(TickBlend(from: -1, to: 0, frame: 0, length: 18)?.restingTick == -1)
        #expect(TickBlend(from: -1, to: 0, frame: 18, length: 18)?.restingTick == 0)
        #expect(TickBlend(from: -1, to: 0, frame: 18, length: 18)?.tau == 0)
    }
}
