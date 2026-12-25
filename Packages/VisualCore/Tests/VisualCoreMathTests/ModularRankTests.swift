// ModularRankTests — feature R03-G13-03 T-R03G1303-004 (contract
// specs/r03-g13-03-procedural-level-compiler-and-autho/contracts/modular-rank-transpose.md, section
// "VisualCoreMath/ModularRank.swift"). `rank` against brute-force span counting (the row span over GF(p) has p^rank
// vectors) on seeded random matrices up to 4 × 4 modulo 2, 3, 5 and 7; negative and large entries reduced; the empty
// matrix; nil for moduli 0, 1, 4 and ragged rows. `columnsIndependent` modulo 12 against a walk of every vector of
// Z₁₂ⁿ (n ≤ 3) on seeded random 0/1 tables of up to 6 rows; two equal columns; the 5-cycle incidence (det 2)
// dependent modulo 12 and independent modulo 3; no columns; nil cases. Explicit types and plain loops (CI type-check
// rule); deterministic, short and fast.
import Testing
import VisualCoreMath

@Suite struct ModularRankTests {
    /// SplitMix64 (VisualCoreMath has no seeded generator of its own).
    private struct SplitMix {
        var state: UInt64

        mutating func next() -> UInt64 {
            state &+= 0x9E37_79B9_7F4A_7C15
            var mixed: UInt64 = state
            mixed = (mixed ^ (mixed >> 30)) &* 0xBF58_476D_1CE4_E5B9
            mixed = (mixed ^ (mixed >> 27)) &* 0x94D0_49BB_1331_11EB
            return mixed ^ (mixed >> 31)
        }

        /// A value in 0 ..< bound (bound ≥ 1).
        mutating func below(_ bound: Int) -> Int {
            Int(next() % UInt64(bound))
        }
    }

    /// A rows × columns matrix of entries in 0 ..< bound.
    private static func randomMatrix(_ rows: Int, _ columns: Int, below bound: Int,
                                     _ random: inout SplitMix) -> [[Int]] {
        var matrix: [[Int]] = []
        for _ in 0..<rows {
            var row: [Int] = []
            for _ in 0..<columns { row.append(random.below(bound)) }
            matrix.append(row)
        }
        return matrix
    }

    /// The number of distinct vectors in the row span of `rows` over GF(prime), by enumerating every combination.
    private static func spanSize(_ rows: [[Int]], columns: Int, prime: Int) -> Int {
        var span: Set<[Int]> = []
        var combinations: Int = 1
        for _ in 0..<rows.count { combinations *= prime }
        for code in 0..<combinations {
            var vector: [Int] = Array(repeating: 0, count: columns)
            var rest: Int = code
            for row in rows {
                let coefficient: Int = rest % prime
                rest /= prime
                for column in 0..<columns {
                    let entry: Int = ((row[column] % prime) + prime) % prime
                    vector[column] = (vector[column] + coefficient * entry) % prime
                }
            }
            span.insert(vector)
        }
        return span.count
    }

    /// Whether some non-zero x in Zₙ^columns has rows · x ≡ 0 (mod n), by walking every vector.
    private static func hasKernelVector(_ rows: [[Int]], columns: Int, modulo n: Int) -> Bool {
        var total: Int = 1
        for _ in 0..<columns { total *= n }
        for code in 1..<total {
            var vector: [Int] = []
            var rest: Int = code
            for _ in 0..<columns {
                vector.append(rest % n)
                rest /= n
            }
            var zero: Bool = true
            for row in rows {
                var sum: Int = 0
                for column in 0..<columns { sum += row[column] * vector[column] }
                if sum % n != 0 {
                    zero = false
                    break
                }
            }
            if zero { return true }
        }
        return false
    }

    /// The 5-cycle incidence matrix: row i has 1 at columns i and i + 1 (mod 5); determinant 2.
    private static func fiveCycle() -> [[Int]] {
        var rows: [[Int]] = []
        for index in 0..<5 {
            var row: [Int] = Array(repeating: 0, count: 5)
            row[index] = 1
            row[(index + 1) % 5] = 1
            rows.append(row)
        }
        return rows
    }

    @Test func rankMatchesSpanCount() {
        var random: SplitMix = SplitMix(state: 1_303)
        let primes: [Int] = [2, 3, 5, 7]
        for prime in primes {
            for trial in 0..<24 {
                let rowCount: Int = 1 + random.below(4)
                let columnCount: Int = 1 + random.below(4)
                let matrix: [[Int]] = Self.randomMatrix(rowCount, columnCount, below: prime, &random)
                guard let rank: Int = ModularRank.rank(matrix, modulo: prime) else {
                    Issue.record("mod \(prime) trial \(trial): nil")
                    continue
                }
                #expect(rank >= 0 && rank <= min(rowCount, columnCount))
                var power: Int = 1
                for _ in 0..<rank { power *= prime }
                let size: Int = Self.spanSize(matrix, columns: columnCount, prime: prime)
                #expect(size == power, "mod \(prime) trial \(trial) \(matrix): rank \(rank), span \(size)")
            }
        }
    }

    @Test func handPickedRanks() {
        let identity: [[Int]] = [[1, 0, 0], [0, 1, 0], [0, 0, 1]]
        #expect(ModularRank.rank(identity, modulo: 2) == 3)
        let doubled: [[Int]] = [[1, 2], [2, 4]]
        #expect(ModularRank.rank(doubled, modulo: 5) == 1)
        let evenDiagonal: [[Int]] = [[2, 0], [0, 2]]
        #expect(ModularRank.rank(evenDiagonal, modulo: 2) == 0)
        #expect(ModularRank.rank(evenDiagonal, modulo: 3) == 2)
        let cycle: [[Int]] = Self.fiveCycle()
        #expect(ModularRank.rank(cycle, modulo: 2) == 4)
        #expect(ModularRank.rank(cycle, modulo: 3) == 5)
    }

    @Test func negativeAndLargeEntriesAreReduced() {
        var random: SplitMix = SplitMix(state: 4_242)
        let primes: [Int] = [2, 3, 5, 7]
        for prime in primes {
            for trial in 0..<16 {
                let base: [[Int]] = Self.randomMatrix(3, 3, below: prime, &random)
                var shifted: [[Int]] = []
                for row in base {
                    var shiftedRow: [Int] = []
                    for value in row {
                        let multiple: Int = random.below(2_000_001) - 1_000_000
                        shiftedRow.append(value + multiple * prime)
                    }
                    shifted.append(shiftedRow)
                }
                let expected: Int? = ModularRank.rank(base, modulo: prime)
                #expect(expected != nil)
                #expect(ModularRank.rank(shifted, modulo: prime) == expected, "mod \(prime) trial \(trial)")
            }
        }
        let extremes: [Int] = [Int.max, Int.min, Int.min + 1, -1, -7]
        for prime in primes {
            var extreme: [[Int]] = []
            var reduced: [[Int]] = []
            for (index, value) in extremes.enumerated() {
                let other: Int = extremes[(index + 2) % extremes.count]
                extreme.append([value, other])
                reduced.append([((value % prime) + prime) % prime, ((other % prime) + prime) % prime])
            }
            let expected: Int? = ModularRank.rank(reduced, modulo: prime)
            #expect(expected != nil)
            #expect(ModularRank.rank(extreme, modulo: prime) == expected, "extremes mod \(prime)")
        }
    }

    @Test func emptyMatrixHasRankZero() {
        let noRows: [[Int]] = []
        #expect(ModularRank.rank(noRows, modulo: 2) == 0)
        let noColumns: [[Int]] = [[], [], []]
        #expect(ModularRank.rank(noColumns, modulo: 7) == 0)
        let zeros: [[Int]] = [[0, 0], [0, 0]]
        #expect(ModularRank.rank(zeros, modulo: 3) == 0)
    }

    @Test func rankNilCases() {
        let matrix: [[Int]] = [[1, 2], [3, 4]]
        let refused: [Int] = [0, 1, 4, -3, 9, 12, 46_349]
        for modulus in refused {
            #expect(ModularRank.rank(matrix, modulo: modulus) == nil, "modulus \(modulus)")
        }
        let ragged: [[Int]] = [[1, 2], [3]]
        #expect(ModularRank.rank(ragged, modulo: 2) == nil)
        #expect(ModularRank.rank(matrix, modulo: 46_337) == 2)
    }

    @Test func columnsIndependentMatchesWalkModuloTwelve() {
        var random: SplitMix = SplitMix(state: 12)
        for trial in 0..<60 {
            let rowCount: Int = 1 + random.below(6)
            let columnCount: Int = 1 + random.below(3)
            let table: [[Int]] = Self.randomMatrix(rowCount, columnCount, below: 2, &random)
            let walked: Bool = !Self.hasKernelVector(table, columns: columnCount, modulo: 12)
            #expect(ModularRank.columnsIndependent(table, modulo: 12) == walked, "trial \(trial) \(table)")
        }
    }

    @Test func equalColumnsAreDependent() {
        var random: SplitMix = SplitMix(state: 77)
        for trial in 0..<12 {
            let rowCount: Int = 1 + random.below(6)
            var table: [[Int]] = Self.randomMatrix(rowCount, 3, below: 2, &random)
            for row in 0..<rowCount { table[row][2] = table[row][0] }
            #expect(ModularRank.columnsIndependent(table, modulo: 12) == false, "trial \(trial)")
        }
    }

    @Test func fiveCycleDependsOnTheModulus() {
        let cycle: [[Int]] = Self.fiveCycle()
        #expect(ModularRank.columnsIndependent(cycle, modulo: 12) == false)
        #expect(ModularRank.columnsIndependent(cycle, modulo: 2) == false)
        #expect(ModularRank.columnsIndependent(cycle, modulo: 3) == true)
        #expect(ModularRank.columnsIndependent(cycle, modulo: 9) == true)
        // The witness 6 · (1, 1, 1, 1, 1): every row sums to 12 ≡ 0 (mod 12).
        for row in cycle {
            var sum: Int = 0
            for value in row { sum += value * 6 }
            #expect(sum % 12 == 0)
        }
    }

    @Test func columnsIndependentEdgeCases() {
        let noColumns: [[Int]] = [[], []]
        #expect(ModularRank.columnsIndependent(noColumns, modulo: 12) == true)
        let noRows: [[Int]] = []
        #expect(ModularRank.columnsIndependent(noRows, modulo: 12) == true)
        let identity: [[Int]] = [[1, 0], [0, 1]]
        #expect(ModularRank.columnsIndependent(identity, modulo: 12) == true)
        let wide: [[Int]] = [[1, 0, 1]]
        #expect(ModularRank.columnsIndependent(wide, modulo: 12) == false)
        let refused: [Int] = [1, 0, -12, 46_341]
        for modulus in refused {
            #expect(ModularRank.columnsIndependent(identity, modulo: modulus) == nil, "modulus \(modulus)")
        }
        let ragged: [[Int]] = [[1, 0], [1]]
        #expect(ModularRank.columnsIndependent(ragged, modulo: 12) == nil)
    }
}
