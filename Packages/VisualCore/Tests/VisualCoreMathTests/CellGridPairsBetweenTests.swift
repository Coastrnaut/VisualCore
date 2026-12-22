// CellGridPairsBetweenTests — feature R03-G13-01 T-R03G1301-003 (contract
// specs/r03-g13-01-domain-rules-normalized-action-cont/contracts/spectrum-garden-core.md, section
// "VisualCoreMath.CellGrid.pairs(between:and:)"). The shared pair filter against a brute-force filter written here with
// its own row and column adjacency loop (not `pairs` or `neighbours(of:)`): every pair of subsets of the 2 × 2 grid;
// every pair of disjoint subsets of the 2 × 3 grid; `a == b`; swapped sets; cells −1 and `count`; empty sets; 300
// subset pairs of a 6 × 6 grid from a fixed linear congruential sequence (seed 1). Explicit types and plain loops (CI
// type-check rule); short and fast.
import Testing
import VisualCoreMath

@Suite struct CellGridPairsBetweenTests {
    /// The next value of the test's linear congruential sequence and a draw in 0 ..< bound from its high bits.
    private static func draw(_ state: inout UInt64, below bound: Int) -> Int {
        state = state &* 6_364_136_223_846_793_005 &+ 1_442_695_040_888_963_407
        return Int((state >> 33) % UInt64(bound))
    }

    /// Reference filter: for each cell row-major, its east then its south neighbour by (row, column) arithmetic, kept
    /// as (cell, neighbour) when one cell is in `a` and the other in `b`.
    private static func bruteForce(_ a: Set<Int>, _ b: Set<Int>, rows: Int, columns: Int) -> [CellPair] {
        var result: [CellPair] = []
        for row in 0..<rows {
            for column in 0..<columns {
                let cell: Int = row * columns + column
                var partners: [Int] = []
                if column + 1 < columns { partners.append(cell + 1) }
                if row + 1 < rows { partners.append(cell + columns) }
                for other in partners {
                    let forward: Bool = a.contains(cell) && b.contains(other)
                    let backward: Bool = b.contains(cell) && a.contains(other)
                    if forward || backward { result.append(CellPair(first: cell, second: other)) }
                }
            }
        }
        return result
    }

    /// The cells whose bits are set in `mask`, bit i for cell i.
    private static func cells(ofMask mask: Int, count: Int) -> Set<Int> {
        var result: Set<Int> = []
        for cell in 0..<count where mask & (1 << cell) != 0 {
            result.insert(cell)
        }
        return result
    }

    /// True when every pair is (smaller, larger) and `list` keeps the order of `grid.pairs` (a subsequence of it).
    private static func ordered(_ list: [CellPair], in grid: CellGrid) -> Bool {
        let all: [CellPair] = grid.pairs
        var index: Int = 0
        for pair in list {
            if pair.first >= pair.second { return false }
            while index < all.count && all[index] != pair {
                index += 1
            }
            if index == all.count { return false }
            index += 1
        }
        return true
    }

    @Test func everySubsetPairOfTheTwoByTwoGridMatchesTheBruteForce() throws {
        let grid: CellGrid = try #require(CellGrid(rows: 2, columns: 2))
        var nonEmpty: Int = 0
        for maskA in 0..<(1 << grid.count) {
            let a: Set<Int> = Self.cells(ofMask: maskA, count: grid.count)
            for maskB in 0..<(1 << grid.count) {
                let b: Set<Int> = Self.cells(ofMask: maskB, count: grid.count)
                let actual: [CellPair] = grid.pairs(between: a, and: b)
                #expect(actual == Self.bruteForce(a, b, rows: 2, columns: 2), "masks \(maskA), \(maskB)")
                #expect(Self.ordered(actual, in: grid), "masks \(maskA), \(maskB)")
                #expect(actual == grid.pairs(between: b, and: a), "swapped masks \(maskA), \(maskB)")
                if !actual.isEmpty { nonEmpty += 1 }
            }
        }
        #expect(nonEmpty > 16, "only \(nonEmpty) of 256 subset pairs join")
    }

    @Test func everyDisjointSubsetPairOfTheTwoByThreeGridMatchesTheBruteForce() throws {
        let grid: CellGrid = try #require(CellGrid(rows: 2, columns: 3))
        var checked: Int = 0
        // Each cell is outside both sets, in a, or in b: 3^6 = 729 disjoint pairs.
        for code in 0..<729 {
            var rest: Int = code
            var a: Set<Int> = []
            var b: Set<Int> = []
            for cell in 0..<grid.count {
                if rest % 3 == 1 { a.insert(cell) }
                if rest % 3 == 2 { b.insert(cell) }
                rest /= 3
            }
            let actual: [CellPair] = grid.pairs(between: a, and: b)
            #expect(actual == Self.bruteForce(a, b, rows: 2, columns: 3), "code \(code)")
            #expect(Self.ordered(actual, in: grid), "code \(code)")
            #expect(actual == grid.pairs(between: b, and: a), "swapped code \(code)")
            checked += 1
        }
        #expect(checked == 729)
    }

    @Test func oneSetTwiceGivesThePairsInsideIt() throws {
        let grid: CellGrid = try #require(CellGrid(rows: 2, columns: 3))
        for mask in 0..<(1 << grid.count) {
            let set: Set<Int> = Self.cells(ofMask: mask, count: grid.count)
            var inside: [CellPair] = []
            for pair in grid.pairs where set.contains(pair.first) && set.contains(pair.second) {
                inside.append(pair)
            }
            #expect(grid.pairs(between: set, and: set) == inside, "mask \(mask)")
        }
        let full: Set<Int> = Self.cells(ofMask: (1 << grid.count) - 1, count: grid.count)
        #expect(grid.pairs(between: full, and: full) == grid.pairs)
    }

    @Test func outsideCellsAndEmptySetsAreIgnored() throws {
        let grid: CellGrid = try #require(CellGrid(rows: 3, columns: 3))
        let full: Set<Int> = Self.cells(ofMask: (1 << grid.count) - 1, count: grid.count)
        #expect(grid.pairs(between: [], and: []).isEmpty)
        #expect(grid.pairs(between: [], and: full).isEmpty)
        #expect(grid.pairs(between: full, and: []).isEmpty)
        #expect(grid.pairs(between: [-1, 9], and: full).isEmpty)
        #expect(grid.pairs(between: full, and: [-1, 9, Int.min, Int.max]).isEmpty)
        let lamps: Set<Int> = [0, 2, 4, 6, 8]
        let flowers: Set<Int> = [1, 3, 5, 7]
        let plain: [CellPair] = grid.pairs(between: lamps, and: flowers)
        #expect(grid.pairs(between: lamps.union([-1, 9]), and: flowers.union([-1, 9])) == plain)
        // Cells 2 and 3 are consecutive indices at opposite edges of different rows: never a pair.
        #expect(grid.pairs(between: [2], and: [3]).isEmpty)
        // The 3 × 3 checkerboard: every one of the 12 pairs joins a lamp and a flower.
        #expect(plain == grid.pairs)
        #expect(plain.count == 12)
    }

    @Test func randomSubsetPairsOfASixBySixGridMatchTheBruteForce() throws {
        let grid: CellGrid = try #require(CellGrid(rows: 6, columns: 6))
        var state: UInt64 = 1
        var joined: Int = 0
        for round in 0..<300 {
            // A density of 1 … 9 tenths per set; cells may lie in both sets.
            let densityA: Int = 1 + Self.draw(&state, below: 9)
            let densityB: Int = 1 + Self.draw(&state, below: 9)
            var a: Set<Int> = []
            var b: Set<Int> = []
            for cell in 0..<grid.count {
                if Self.draw(&state, below: 10) < densityA { a.insert(cell) }
                if Self.draw(&state, below: 10) < densityB { b.insert(cell) }
            }
            let actual: [CellPair] = grid.pairs(between: a, and: b)
            #expect(actual == Self.bruteForce(a, b, rows: 6, columns: 6), "round \(round)")
            #expect(Self.ordered(actual, in: grid), "round \(round)")
            #expect(actual == grid.pairs(between: b, and: a), "swapped round \(round)")
            if !actual.isEmpty { joined += 1 }
        }
        #expect(joined > 0, "no random subset pair joined")
    }
}
