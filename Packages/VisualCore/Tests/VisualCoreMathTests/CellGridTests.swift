// CellGridTests — feature R03-G05-01 T-R03G0501-003 (FR-R03G0501-005; SC-R03G0501-001).
// The shared cell grid equals a brute-force evaluation on every size 1 … 6 × 1 … 6 (index, row, column, contains,
// neighbours east/south/west/north, row and column cells, and the adjacent pairs at Manhattan distance 1, row-major,
// east before south), refuses empty, negative and oversized grids without overflow, and its neighbours equal Colorfall
// Canyons' level rule, copied here verbatim as a reference, on every cell of 2 … 6 × 2 … 6. Explicit types, plain
// loops, fixed values.
import Testing
@testable import VisualCoreMath

@Suite struct CellGridTests {
    /// `ColorfallCanyonsLevel.neighbours(of:)` as committed (R02-G05), with the level's columns and rows as arguments.
    private static func colorfallNeighbours(of cell: Int, columns: Int, rows: Int) -> [Int] {
        let column: Int = cell % columns
        let row: Int = cell / columns
        var result: [Int] = []
        if column + 1 < columns { result.append(cell + 1) }
        if row + 1 < rows { result.append(cell + columns) }
        if column > 0 { result.append(cell - 1) }
        if row > 0 { result.append(cell - columns) }
        return result
    }

    /// The grid of a size the initializer must accept; records a failure and returns nil otherwise.
    private static func grid(_ rows: Int, _ columns: Int) -> CellGrid? {
        let grid: CellGrid? = CellGrid(rows: rows, columns: columns)
        #expect(grid != nil, "\(rows) × \(columns) refused")
        return grid
    }

    @Test func coordinatesMatchBruteForce() {
        for rows in 1...6 {
            for columns in 1...6 {
                guard let grid: CellGrid = Self.grid(rows, columns) else { continue }
                #expect(grid.rows == rows && grid.columns == columns && grid.count == rows * columns)
                var expected: Int = 0
                for row in 0..<rows {
                    for column in 0..<columns {
                        let cell: Int? = grid.index(row: row, column: column)
                        #expect(cell == expected, "\(rows) × \(columns) (\(row), \(column))")
                        #expect(grid.contains(expected))
                        #expect(grid.row(of: expected) == row && grid.column(of: expected) == column)
                        expected += 1
                    }
                }
                #expect(!grid.contains(-1) && !grid.contains(rows * columns) && !grid.contains(Int.max))
                #expect(!grid.contains(Int.min))
            }
        }
    }

    @Test func neighboursMatchBruteForce() {
        for rows in 1...6 {
            for columns in 1...6 {
                guard let grid: CellGrid = Self.grid(rows, columns) else { continue }
                for cell in 0..<grid.count {
                    let row: Int = cell / columns
                    let column: Int = cell % columns
                    // East, south, west, north, each kept only when its (row, column) lies inside the grid.
                    let offsets: [(Int, Int)] = [(0, 1), (1, 0), (0, -1), (-1, 0)]
                    var expected: [Int] = []
                    for (dr, dc) in offsets {
                        let r: Int = row + dr
                        let c: Int = column + dc
                        if r >= 0 && r < rows && c >= 0 && c < columns { expected.append(r * columns + c) }
                    }
                    #expect(grid.neighbours(of: cell) == expected, "\(rows) × \(columns) cell \(cell)")
                }
                #expect(grid.neighbours(of: -1).isEmpty && grid.neighbours(of: grid.count).isEmpty)
                #expect(grid.neighbours(of: Int.max).isEmpty && grid.neighbours(of: Int.min).isEmpty)
            }
        }
    }

    @Test func neighboursEqualColorfallCanyonsRule() {
        for rows in 2...6 {
            for columns in 2...6 {
                guard let grid: CellGrid = Self.grid(rows, columns) else { continue }
                for cell in 0..<grid.count {
                    let reference: [Int] = Self.colorfallNeighbours(of: cell, columns: columns, rows: rows)
                    #expect(grid.neighbours(of: cell) == reference, "\(rows) × \(columns) cell \(cell)")
                }
            }
        }
    }

    @Test func rowAndColumnCellsMatchBruteForce() {
        for rows in 1...6 {
            for columns in 1...6 {
                guard let grid: CellGrid = Self.grid(rows, columns) else { continue }
                for row in 0..<rows {
                    var expected: [Int] = []
                    for cell in 0..<grid.count where cell / columns == row { expected.append(cell) }
                    #expect(grid.rowCells(row) == expected, "\(rows) × \(columns) row \(row)")
                }
                for column in 0..<columns {
                    var expected: [Int] = []
                    for cell in 0..<grid.count where cell % columns == column { expected.append(cell) }
                    #expect(grid.columnCells(column) == expected, "\(rows) × \(columns) column \(column)")
                }
                #expect(grid.rowCells(-1).isEmpty && grid.rowCells(rows).isEmpty && grid.rowCells(Int.max).isEmpty)
                #expect(grid.columnCells(-1).isEmpty && grid.columnCells(columns).isEmpty)
                #expect(grid.columnCells(Int.min).isEmpty)
            }
        }
    }

    @Test func pairsMatchBruteForce() {
        for rows in 1...6 {
            for columns in 1...6 {
                guard let grid: CellGrid = Self.grid(rows, columns) else { continue }
                // Every pair a < b at Manhattan distance 1, ordered by a, then east (b = a + 1) before south.
                var expected: [CellPair] = []
                for a in 0..<grid.count {
                    for b in 0..<grid.count where b > a {
                        let distance: Int = abs(a / columns - b / columns) + abs(a % columns - b % columns)
                        if distance == 1 { expected.append(CellPair(first: a, second: b)) }
                    }
                }
                let pairs: [CellPair] = grid.pairs
                #expect(pairs == expected, "\(rows) × \(columns)")
                #expect(pairs.count == rows * (columns - 1) + (rows - 1) * columns, "\(rows) × \(columns) count")
                for pair in pairs {
                    #expect(pair.first < pair.second)
                }
            }
        }
        #expect(CellGrid(rows: 1, columns: 1)?.pairs.isEmpty == true)
    }

    @Test func initRefusesInvalidSizes() {
        let refused: [(Int, Int)] = [(0, 1), (1, 0), (0, 0), (-1, 3), (3, -1), (-2, -2), (Int.min, 1), (1, Int.min),
                                     (65_537, 1), (1, 65_537), (257, 256), (256, 257), (Int.max, 1), (1, Int.max),
                                     (Int.max, Int.max), (Int.max, 2), (1 << 32, 1 << 32), (Int.min, -1)]
        for (rows, columns) in refused {
            #expect(CellGrid(rows: rows, columns: columns) == nil, "\(rows) × \(columns) accepted")
        }
        let accepted: [(Int, Int)] = [(1, 1), (256, 256), (65_536, 1), (1, 65_536), (2, 32_768)]
        for (rows, columns) in accepted {
            let grid: CellGrid? = CellGrid(rows: rows, columns: columns)
            #expect(grid?.count == rows * columns, "\(rows) × \(columns)")
        }
        #expect(CellGrid.maxCells == 65_536)
    }

    @Test func outOfRangeCoordinatesGiveNil() {
        guard let grid: CellGrid = Self.grid(3, 4) else { return }
        let outside: [(Int, Int)] = [(-1, 0), (0, -1), (3, 0), (0, 4), (3, 4), (Int.max, 0), (0, Int.max),
                                     (Int.min, Int.min)]
        for (row, column) in outside {
            #expect(grid.index(row: row, column: column) == nil, "(\(row), \(column))")
        }
        #expect(grid.index(row: 2, column: 3) == 11)
    }
}
