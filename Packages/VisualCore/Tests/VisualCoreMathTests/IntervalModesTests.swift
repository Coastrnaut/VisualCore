// IntervalModesTests — feature R03-G10-01 T-R03G1001-003 (contract
// specs/r03-g10-01-domain-rules-normalized-action-cont/contracts/standing-wave-garden-core.md, section
// "VisualCoreMath.IntervalModes"; spec decision 2, FR-R03G1001-004).
// The shared interval modes against exact values and plain reference loops: the 48-entry scale-16 sine table pinned
// entry by entry; other tables matched to the quarter-turn-shifted cosine table with their half-turn and reflection
// symmetries; the refused ranges; the phase index against a Double round-half-away-from-zero with exact rational ties
// decided in integers, for every mode 0 … 6, length 1 … 96 and position 0 … length; samples zero at both ends and
// equal to the table at the phase index on 500 triples from a fixed linear congruential sequence (seed 1). Explicit
// types and plain loops (CI type-check rule); short and fast.
import Testing
import VisualCoreMath

@Suite struct IntervalModesTests {
    /// The next value of the test's linear congruential sequence and a draw in 0 ..< bound from its high bits.
    private static func draw(_ state: inout UInt64, below bound: Int) -> Int {
        state = state &* 6_364_136_223_846_793_005 &+ 1_442_695_040_888_963_407
        return Int((state >> 33) % UInt64(bound))
    }

    /// Reference index: round-half-away-from-zero(h · m · x / L) as a Double, with an exact tie decided in integers
    /// (2 · n = (2q + 1) · L goes up to q + 1).
    private static func referenceIndex(mode: Int, position: Int, length: Int, halfTurnSteps: Int) -> Int {
        let numerator: Int = halfTurnSteps * mode * position
        let floorQuotient: Int = numerator / length
        if 2 * numerator == (2 * floorQuotient + 1) * length { return floorQuotient + 1 }
        let value: Double = Double(numerator) / Double(length)
        return Int(value.rounded(.toNearestOrAwayFromZero))
    }

    @Test func gardenTableIsPinned() {
        let expected: [Int] = [
            0, 2, 4, 6, 8, 10, 11, 13, 14, 15, 15, 16, 16, 16, 15, 15, 14, 13, 11, 10, 8, 6, 4, 2,
            0, -2, -4, -6, -8, -10, -11, -13, -14, -15, -15, -16,
            -16, -16, -15, -15, -14, -13, -11, -10, -8, -6, -4, -2,
        ]
        #expect(IntervalModes.sineTable(halfTurnSteps: 24, scale: 16) == expected)
    }

    @Test func tablesAreTheCosineTableAQuarterTurnLater() throws {
        let halfTurns: [Int] = [2, 4, 12, 24, 36]
        let scales: [Int] = [1, 16, 1_000]
        for h in halfTurns {
            for scale in scales {
                let count: Int = 2 * h
                let table: [Int] = try #require(IntervalModes.sineTable(halfTurnSteps: h, scale: scale))
                let cosine: [Int] = try #require(CyclicProfile.cosineTable(steps: count, scale: scale))
                #expect(table.count == count)
                #expect(table[0] == 0)
                #expect(table[h / 2] == scale)
                for k in 0..<count {
                    let shifted: Int = ((k - h / 2) % count + count) % count
                    #expect(table[k] == cosine[shifted], "h \(h) scale \(scale) k \(k)")
                    #expect(table[(k + h) % count] == -table[k], "half turn h \(h) scale \(scale) k \(k)")
                    #expect(table[((h - k) % count + count) % count] == table[k], "reflection h \(h) k \(k)")
                }
            }
        }
    }

    @Test func tablesRefuseOutOfRangeArguments() throws {
        #expect(IntervalModes.sineTable(halfTurnSteps: 3, scale: 16) == nil)
        #expect(IntervalModes.sineTable(halfTurnSteps: 25, scale: 16) == nil)
        #expect(IntervalModes.sineTable(halfTurnSteps: 0, scale: 16) == nil)
        #expect(IntervalModes.sineTable(halfTurnSteps: -2, scale: 16) == nil)
        #expect(IntervalModes.sineTable(halfTurnSteps: 32_770, scale: 16) == nil)
        #expect(IntervalModes.sineTable(halfTurnSteps: 24, scale: 0) == nil)
        #expect(IntervalModes.sineTable(halfTurnSteps: 24, scale: (1 << 20) + 1) == nil)
        let smallest: [Int] = try #require(IntervalModes.sineTable(halfTurnSteps: 2, scale: 1 << 20))
        #expect(smallest == [0, 1 << 20, 0, -(1 << 20)])
        let largest: [Int] = try #require(IntervalModes.sineTable(halfTurnSteps: 32_768, scale: 1))
        #expect(largest.count == 65_536)
    }

    @Test func phaseIndexRoundsHalfAwayFromZero() {
        var checked: Int = 0
        for mode in 0...6 {
            for length in 1...96 {
                for position in 0...length {
                    let expected: Int = Self.referenceIndex(
                        mode: mode, position: position, length: length, halfTurnSteps: 24)
                    let actual: Int? = IntervalModes.phaseIndex(
                        mode: mode, position: position, length: length, halfTurnSteps: 24)
                    #expect(actual == expected, "m \(mode) x \(position) L \(length)")
                    checked += 1
                }
            }
        }
        #expect(checked == 7 * (96 * 97 / 2 + 96))
        // Ties go up: 24 · 1 · 1 / 48 = 0.5 → 1, 24 · 1 · 1 / 16 = 1.5 → 2.
        #expect(IntervalModes.phaseIndex(mode: 1, position: 1, length: 48, halfTurnSteps: 24) == 1)
        #expect(IntervalModes.phaseIndex(mode: 1, position: 1, length: 16, halfTurnSteps: 24) == 2)
    }

    @Test func phaseIndexRefusesOutOfRangeArguments() {
        #expect(IntervalModes.phaseIndex(mode: 1, position: 0, length: 0, halfTurnSteps: 24) == nil)
        #expect(IntervalModes.phaseIndex(mode: -1, position: 1, length: 8, halfTurnSteps: 24) == nil)
        #expect(IntervalModes.phaseIndex(mode: 1, position: -1, length: 8, halfTurnSteps: 24) == nil)
        #expect(IntervalModes.phaseIndex(mode: 1, position: 9, length: 8, halfTurnSteps: 24) == nil)
        #expect(IntervalModes.phaseIndex(mode: 1, position: 1, length: 8, halfTurnSteps: 0) == nil)
        #expect(IntervalModes.phaseIndex(mode: 2, position: 1, length: 1, halfTurnSteps: Int.max) == nil)
        #expect(IntervalModes.phaseIndex(mode: Int.max, position: 2, length: 2, halfTurnSteps: 1) == nil)
        #expect(IntervalModes.phaseIndex(mode: Int.max, position: 1, length: 1, halfTurnSteps: 1) == Int.max)
    }

    @Test func samplesAreZeroAtBothEnds() throws {
        let table: [Int] = try #require(IntervalModes.sineTable(halfTurnSteps: 24, scale: 16))
        for mode in 0...6 {
            for length in 1...96 {
                #expect(IntervalModes.sample(table, mode: mode, position: 0, length: length) == 0)
                #expect(IntervalModes.sample(table, mode: mode, position: length, length: length) == 0)
            }
        }
    }

    @Test func samplesReadTheTableAtThePhaseIndex() throws {
        let table: [Int] = try #require(IntervalModes.sineTable(halfTurnSteps: 24, scale: 16))
        var state: UInt64 = 1
        for _ in 0..<500 {
            let mode: Int = Self.draw(&state, below: 7)
            let length: Int = 1 + Self.draw(&state, below: 96)
            let position: Int = Self.draw(&state, below: length + 1)
            let index: Int = try #require(
                IntervalModes.phaseIndex(mode: mode, position: position, length: length, halfTurnSteps: 24))
            let reference: Int = Self.referenceIndex(mode: mode, position: position, length: length, halfTurnSteps: 24)
            #expect(index == reference)
            let actual: Int? = IntervalModes.sample(table, mode: mode, position: position, length: length)
            #expect(actual == table[index % 48], "m \(mode) x \(position) L \(length)")
        }
    }

    @Test func samplesRefuseBadTablesAndIndices() throws {
        let table: [Int] = try #require(IntervalModes.sineTable(halfTurnSteps: 24, scale: 16))
        #expect(IntervalModes.sample([], mode: 1, position: 1, length: 4) == nil)
        #expect(IntervalModes.sample([0, 1, 0], mode: 1, position: 1, length: 4) == nil)
        #expect(IntervalModes.sample(table, mode: 1, position: 5, length: 4) == nil)
        #expect(IntervalModes.sample(table, mode: -1, position: 1, length: 4) == nil)
        #expect(IntervalModes.sample(table, mode: 1, position: 0, length: 0) == nil)
        // Quarter of mode 1: sin(π / 2) is the scale.
        #expect(IntervalModes.sample(table, mode: 1, position: 2, length: 4) == 16)
    }
}
