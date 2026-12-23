// CyclicProfileWeightedSumTests — feature R03-G15-01 T-R03G1501-003 (contract
// specs/r03-g15-01-domain-rules-normalized-action-cont/contracts/interference-orchard-core.md, section
// "VisualCoreMath"; research S1). The shared weighted table sum against a plain loop written here with its own
// non-negative remainder (not `RingTurns`): Interference Orchard's spot 0 at the fixture's start on the 24-step
// scale-16 table; negative indices and indices beyond n; 200 term lists of 0 … 4 terms over tables of 1 … 48 entries
// from a fixed linear congruential sequence (seed 1); no terms; the nil cases (empty table, unequal lists, overflow);
// and agreement with `harmonicSum` when the indices are f · x + o. Explicit types and plain loops (CI type-check
// rule); short and fast.
import Testing
import VisualCoreMath

@Suite struct CyclicProfileWeightedSumTests {
    /// The next value of the test's linear congruential sequence and a draw in 0 ..< bound from its high bits.
    private static func draw(_ state: inout UInt64, below bound: Int) -> Int {
        state = state &* 6_364_136_223_846_793_005 &+ 1_442_695_040_888_963_407
        return Int((state >> 33) % UInt64(bound))
    }

    /// Reference sum: Σ weights[i] · table[((k % n) + n) % n], plain arithmetic (inputs small).
    private static func reference(_ table: [Int], _ weights: [Int], _ indices: [Int]) -> Int {
        let n: Int = table.count
        var sum: Int = 0
        for term in 0..<weights.count {
            let index: Int = ((indices[term] % n) + n) % n
            sum += weights[term] * table[index]
        }
        return sum
    }

    @Test func interferenceOrchardSpotZeroMatchesTheFixture() throws {
        let table: [Int] = try #require(CyclicProfile.cosineTable(steps: 24, scale: 16))
        let weights: [Int] = [1, 3, 2]
        let indices: [Int] = [2 * 5 + 6, 2 * 7 + 8, 2 * 3 + 16]
        #expect(indices == [16, 22, 22])
        #expect(table[16] == -8 && table[22] == 14)
        #expect(CyclicProfile.weightedSum(table: table, weights: weights, indices: indices) == 62)
        #expect(Self.reference(table, weights, indices) == 62)
    }

    @Test func negativeAndLargeIndicesWrapLikeTheReference() throws {
        let table: [Int] = try #require(CyclicProfile.cosineTable(steps: 24, scale: 16))
        #expect(CyclicProfile.weightedSum(table: table, weights: [1], indices: [-1]) == table[23])
        #expect(CyclicProfile.weightedSum(table: table, weights: [1], indices: [24]) == table[0])
        #expect(CyclicProfile.weightedSum(table: table, weights: [1], indices: [-49]) == table[23])
        #expect(CyclicProfile.weightedSum(table: table, weights: [1], indices: [1_000_003]) == table[1_000_003 % 24])
        let weights: [Int] = [3, -2, 5, 4]
        let indices: [Int] = [-7, 30, -49, Int.max]
        #expect(CyclicProfile.weightedSum(table: table, weights: weights, indices: indices)
            == Self.reference(table, weights, indices))
        let minimum: Int? = CyclicProfile.weightedSum(table: table, weights: [1], indices: [Int.min])
        #expect(minimum == Self.reference(table, [1], [Int.min]))
    }

    @Test func randomTermListsMatchTheReference() {
        var state: UInt64 = 1
        for round in 0..<200 {
            let n: Int = 1 + Self.draw(&state, below: 48)
            var table: [Int] = []
            for _ in 0..<n {
                table.append(Self.draw(&state, below: 201) - 100)
            }
            let terms: Int = Self.draw(&state, below: 5)
            var weights: [Int] = []
            var indices: [Int] = []
            for _ in 0..<terms {
                weights.append(Self.draw(&state, below: 11) - 5)
                indices.append(Self.draw(&state, below: 401) - 200)
            }
            let sum: Int? = CyclicProfile.weightedSum(table: table, weights: weights, indices: indices)
            #expect(sum == Self.reference(table, weights, indices), "round \(round)")
        }
    }

    @Test func noTermsGiveZero() {
        #expect(CyclicProfile.weightedSum(table: [5, -3, 8, 1], weights: [], indices: []) == 0)
        #expect(CyclicProfile.weightedSum(table: [7], weights: [], indices: []) == 0)
    }

    @Test func invalidInputsAndOverflowGiveNil() {
        let table: [Int] = [2, 2, 2]
        #expect(CyclicProfile.weightedSum(table: [], weights: [], indices: []) == nil)
        #expect(CyclicProfile.weightedSum(table: [], weights: [1], indices: [0]) == nil)
        #expect(CyclicProfile.weightedSum(table: table, weights: [1, 2], indices: [0]) == nil)
        #expect(CyclicProfile.weightedSum(table: table, weights: [1], indices: [0, 1]) == nil)
        #expect(CyclicProfile.weightedSum(table: table, weights: [Int.max], indices: [0]) == nil)
        #expect(CyclicProfile.weightedSum(table: table, weights: [Int.min], indices: [1]) == nil)
        #expect(CyclicProfile.weightedSum(table: [1, 1, 1], weights: [Int.max, 1], indices: [0, 2]) == nil)
        #expect(CyclicProfile.weightedSum(table: [1, 1, 1], weights: [Int.max], indices: [5]) == Int.max)
        #expect(CyclicProfile.weightedSum(table: [-1], weights: [Int.max, 1], indices: [0, 0]) == Int.min)
    }

    @Test func agreesWithHarmonicSumSamples() throws {
        let table: [Int] = try #require(CyclicProfile.cosineTable(steps: 24, scale: 16))
        let amplitudes: [Int] = [2, 1, 4]
        let frequencies: [Int] = [4, 1, 2]
        let offsets: [Int] = [4, -6, 2]
        let profile: [Int] = try #require(CyclicProfile.harmonicSum(table: table, amplitudes: amplitudes,
                                                                    frequencies: frequencies, offsets: offsets))
        for x in 0..<table.count {
            var indices: [Int] = []
            for term in 0..<frequencies.count {
                indices.append(frequencies[term] * x + offsets[term])
            }
            let sum: Int? = CyclicProfile.weightedSum(table: table, weights: amplitudes, indices: indices)
            #expect(sum == profile[x], "sample \(x)")
        }
    }
}
