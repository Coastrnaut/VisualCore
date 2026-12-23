// CyclicProfileHarmonicSumTests — feature R03-G14-01 T-R03G1401-003 (contract
// specs/r03-g14-01-domain-rules-normalized-action-cont/contracts/surface-sonata-core.md, section
// "VisualCoreMath.CyclicProfile.harmonicSum"). The shared summed table profile against a plain loop written here with
// its own non-negative remainder (not `RingTurns`): Surface Sonata's start membrane on the 24-step scale-16 table;
// negative offsets (Polar Waveglass's −twist form); 200 term lists of 1 … 4 terms over tables of 3 … 48 entries from a
// fixed linear congruential sequence (seed 1); no terms; and the nil cases (empty table, unequal lists, overflow).
// Explicit types and plain loops (CI type-check rule); short and fast.
import Testing
import VisualCoreMath

@Suite struct CyclicProfileHarmonicSumTests {
    /// The next value of the test's linear congruential sequence and a draw in 0 ..< bound from its high bits.
    private static func draw(_ state: inout UInt64, below bound: Int) -> Int {
        state = state &* 6_364_136_223_846_793_005 &+ 1_442_695_040_888_963_407
        return Int((state >> 33) % UInt64(bound))
    }

    /// Reference sum: for each x, Σ amplitudes[i] · table[((f · x + o) % n + n) % n], plain arithmetic (inputs small).
    private static func reference(_ table: [Int], _ amplitudes: [Int], _ frequencies: [Int],
                                  _ offsets: [Int]) -> [Int] {
        let n: Int = table.count
        var result: [Int] = []
        for x in 0..<n {
            var sum: Int = 0
            for term in 0..<amplitudes.count {
                let raw: Int = frequencies[term] * x + offsets[term]
                let index: Int = ((raw % n) + n) % n
                sum += amplitudes[term] * table[index]
            }
            result.append(sum)
        }
        return result
    }

    @Test func surfaceSonataStartMembraneMatchesTheFixture() throws {
        let table: [Int] = try #require(CyclicProfile.cosineTable(steps: 24, scale: 16))
        let amplitudes: [Int] = [2, 1, 4]
        let frequencies: [Int] = [4, 1, 2]
        let offsets: [Int] = [4, 6, 2]
        let expected: [Int] = [72, 12, -40, -59, -54, -47, -56, -63, -46, 5, 64, 92, 72, 20, -24, -37, -26, -17, -24,
                               -33, -18, 27, 80, 100]
        let sum: [Int]? = CyclicProfile.harmonicSum(table: table, amplitudes: amplitudes, frequencies: frequencies,
                                                    offsets: offsets)
        #expect(sum == expected)
        #expect(Self.reference(table, amplitudes, frequencies, offsets) == expected)
    }

    @Test func negativeOffsetsWrapLikeTheReference() throws {
        let table: [Int] = try #require(CyclicProfile.cosineTable(steps: 24, scale: 16))
        let shifted: [Int]? = CyclicProfile.harmonicSum(table: table, amplitudes: [1], frequencies: [1], offsets: [-1])
        var expectedShift: [Int] = []
        for x in 0..<24 {
            expectedShift.append(table[(x + 23) % 24])
        }
        #expect(shifted == expectedShift)
        let amplitudes: [Int] = [3, -2, 5]
        let frequencies: [Int] = [5, 3, 0]
        let offsets: [Int] = [-7, -30, -49]
        let sum: [Int]? = CyclicProfile.harmonicSum(table: table, amplitudes: amplitudes, frequencies: frequencies,
                                                    offsets: offsets)
        #expect(sum == Self.reference(table, amplitudes, frequencies, offsets))
        let negativeFrequency: [Int]? = CyclicProfile.harmonicSum(table: table, amplitudes: [2], frequencies: [-3],
                                                                  offsets: [-5])
        #expect(negativeFrequency == Self.reference(table, [2], [-3], [-5]))
    }

    @Test func randomTermListsMatchTheReference() {
        var state: UInt64 = 1
        for round in 0..<200 {
            let n: Int = 3 + Self.draw(&state, below: 46)
            var table: [Int] = []
            for _ in 0..<n {
                table.append(Self.draw(&state, below: 201) - 100)
            }
            let terms: Int = 1 + Self.draw(&state, below: 4)
            var amplitudes: [Int] = []
            var frequencies: [Int] = []
            var offsets: [Int] = []
            for _ in 0..<terms {
                amplitudes.append(Self.draw(&state, below: 11) - 5)
                frequencies.append(Self.draw(&state, below: 7))
                offsets.append(Self.draw(&state, below: 101) - 50)
            }
            let sum: [Int]? = CyclicProfile.harmonicSum(table: table, amplitudes: amplitudes,
                                                        frequencies: frequencies, offsets: offsets)
            #expect(sum == Self.reference(table, amplitudes, frequencies, offsets), "round \(round)")
        }
    }

    @Test func noTermsGiveZeros() {
        let table: [Int] = [5, -3, 8, 1]
        #expect(CyclicProfile.harmonicSum(table: table, amplitudes: [], frequencies: [], offsets: []) == [0, 0, 0, 0])
        #expect(CyclicProfile.harmonicSum(table: [7], amplitudes: [], frequencies: [], offsets: []) == [0])
    }

    @Test func invalidInputsAndOverflowGiveNil() {
        let table: [Int] = [2, 2, 2]
        #expect(CyclicProfile.harmonicSum(table: [], amplitudes: [], frequencies: [], offsets: []) == nil)
        #expect(CyclicProfile.harmonicSum(table: [], amplitudes: [1], frequencies: [1], offsets: [0]) == nil)
        #expect(CyclicProfile.harmonicSum(table: table, amplitudes: [1, 2], frequencies: [1], offsets: [0]) == nil)
        #expect(CyclicProfile.harmonicSum(table: table, amplitudes: [1], frequencies: [1, 2], offsets: [0]) == nil)
        #expect(CyclicProfile.harmonicSum(table: table, amplitudes: [1], frequencies: [1], offsets: [0, 1]) == nil)
        #expect(CyclicProfile.harmonicSum(table: table, amplitudes: [Int.max], frequencies: [0], offsets: [0]) == nil)
        #expect(CyclicProfile.harmonicSum(table: table, amplitudes: [Int.min], frequencies: [1], offsets: [0]) == nil)
        #expect(CyclicProfile.harmonicSum(table: [1, 1, 1], amplitudes: [Int.max, 1], frequencies: [0, 0],
                                          offsets: [0, 0]) == nil)
        #expect(CyclicProfile.harmonicSum(table: table, amplitudes: [1], frequencies: [Int.max], offsets: [0]) == nil)
        #expect(CyclicProfile.harmonicSum(table: table, amplitudes: [1], frequencies: [1], offsets: [Int.max]) == nil)
        #expect(CyclicProfile.harmonicSum(table: [1, 1, 1], amplitudes: [Int.max], frequencies: [0], offsets: [0])
            == [Int.max, Int.max, Int.max])
    }
}
