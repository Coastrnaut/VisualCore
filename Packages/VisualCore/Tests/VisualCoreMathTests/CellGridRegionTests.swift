// CellGridRegionTests — feature R03-G12-01 T-R03G1201-004 (contract
// specs/r03-g12-01-domain-rules-normalized-action-cont/contracts/neon-mosaic-route-core.md, section
// "VisualCoreMath.CellGrid.isConnected"). The shared region check against a brute-force flood written here with its
// own row and column neighbour loop (not `neighbours(of:)`): every subset of the 2 × 2, 2 × 3, 3 × 2 and 3 × 3 grids;
// the empty set and sets holding −1 or `count`; a single cell; two diagonal cells; 300 subsets of a 6 × 6 grid from a
// fixed linear congruential sequence (seed 1). Explicit types and plain loops (CI type-check rule); short and fast.
import Testing
import VisualCoreMath

@Suite struct CellGridRegionTests {
    /// The next value of the test's linear congruential sequence and a draw in 0 ..< bound from its high bits.
    private static func draw(_ state: inout UInt64, below bound: Int) -> Int {
        state = state &* 6_364_136_223_846_793_005 &+ 1_442_695_040_888_963_407
        return Int((state >> 33) % UInt64(bound))
    }

    /// Reference flood: true when `cells` is non-empty, inside 0 ..< rows · columns, and 4-connected, stepping by
    /// (row, column) offsets.
    private static func floodConnected(_ cells: Set<Int>, rows: Int, columns: Int) -> Bool {
        if cells.isEmpty { return false }
        for cell in cells where cell < 0 || cell >= rows * columns {
            return false
        }
        let rowSteps: [Int] = [0, 1, 0, -1]
        let columnSteps: [Int] = [1, 0, -1, 0]
        var seen: Set<Int> = []
        var stack: [Int] = [cells.first ?? 0]
        seen.insert(stack[0])
        while let cell: Int = stack.popLast() {
            let row: Int = cell / columns
            let column: Int = cell % columns
            for step in 0..<4 {
                let nextRow: Int = row + rowSteps[step]
                let nextColumn: Int = column + columnSteps[step]
                if nextRow < 0 || nextRow >= rows || nextColumn < 0 || nextColumn >= columns { continue }
                let next: Int = nextRow * columns + nextColumn
                if cells.contains(next) && !seen.contains(next) {
                    seen.insert(next)
                    stack.append(next)
                }
            }
        }
        return seen.count == cells.count
    }

    /// The cells whose bits are set in `mask`, bit i for cell i.
    private static func cells(ofMask mask: Int, count: Int) -> Set<Int> {
        var result: Set<Int> = []
        for cell in 0..<count where mask & (1 << cell) != 0 {
            result.insert(cell)
        }
        return result
    }

    @Test func everySubsetOfSmallGridsMatchesTheFlood() throws {
        let sizes: [(Int, Int)] = [(2, 2), (2, 3), (3, 2), (3, 3)]
        for (rows, columns) in sizes {
            let grid: CellGrid = try #require(CellGrid(rows: rows, columns: columns))
            var connected: Int = 0
            for mask in 0..<(1 << grid.count) {
                let subset: Set<Int> = Self.cells(ofMask: mask, count: grid.count)
                let expected: Bool = Self.floodConnected(subset, rows: rows, columns: columns)
                #expect(grid.isConnected(subset) == expected, "\(rows) × \(columns) mask \(mask)")
                if expected { connected += 1 }
            }
            #expect(connected > grid.count, "\(rows) × \(columns): only \(connected) connected subsets")
        }
    }

    @Test func edgeCases() throws {
        let grid: CellGrid = try #require(CellGrid(rows: 3, columns: 3))
        #expect(!grid.isConnected([]))
        #expect(!grid.isConnected([-1]))
        #expect(!grid.isConnected([9]))
        #expect(!grid.isConnected([0, 1, -1]))
        #expect(!grid.isConnected([7, 8, 9]))
        #expect(!grid.isConnected([0, Int.max]))
        #expect(!grid.isConnected([Int.min, 0]))
        for cell in 0..<grid.count {
            #expect(grid.isConnected([cell]), "single cell \(cell)")
        }
        #expect(!grid.isConnected([0, 4]))
        #expect(!grid.isConnected([2, 4]))
        #expect(!grid.isConnected([1, 3]))
        #expect(grid.isConnected([0, 1, 4]))
        // Cells 2 and 3 are consecutive indices but sit at opposite edges of different rows.
        #expect(!grid.isConnected([2, 3]))
        let full: Set<Int> = Self.cells(ofMask: (1 << 9) - 1, count: 9)
        #expect(grid.isConnected(full))
    }

    @Test func randomSubsetsOfASixBySixGridMatchTheFlood() throws {
        let grid: CellGrid = try #require(CellGrid(rows: 6, columns: 6))
        var state: UInt64 = 1
        var connected: Int = 0
        for round in 0..<300 {
            // A density of 1 … 9 tenths per subset, so both connected and split subsets occur.
            let density: Int = 1 + Self.draw(&state, below: 9)
            var subset: Set<Int> = []
            for cell in 0..<grid.count where Self.draw(&state, below: 10) < density {
                subset.insert(cell)
            }
            let expected: Bool = Self.floodConnected(subset, rows: 6, columns: 6)
            #expect(grid.isConnected(subset) == expected, "round \(round): \(subset.sorted())")
            if expected { connected += 1 }
        }
        #expect(connected > 0 && connected < 300, "\(connected) of 300 connected")
    }
}
