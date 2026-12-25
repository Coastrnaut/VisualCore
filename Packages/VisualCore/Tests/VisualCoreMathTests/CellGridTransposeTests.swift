// CellGridTransposeTests — feature R03-G13-03 T-R03G1303-006 (contract
// specs/r03-g13-03-procedural-level-compiler-and-autho/contracts/modular-rank-transpose.md, section
// "VisualCoreMath/CellGrid+Transpose.swift"). For every size 2 … 6 × 2 … 6: `transposed` swaps rows and columns; each
// of the four swapping symmetries is a bijection onto the transposed grid's cells that maps the adjacent pairs onto
// its adjacent pairs; equality with `image(of:under:)` on square grids; nil for the other four symmetries and for
// cells −1 and `count`. The formulas by hand on 3 × 4. Explicit types and plain loops (CI type-check rule); fast.
import Testing
import VisualCoreMath

@Suite struct CellGridTransposeTests {
    /// The four symmetries that swap rows and columns, in case order.
    private static let swapping: [GridSymmetry] = [.quarterTurn, .threeQuarterTurn, .transpose, .antiTranspose]
    /// The four symmetries that keep rows and columns, in case order.
    private static let keeping: [GridSymmetry] = [.identity, .halfTurn, .mirrorRows, .mirrorColumns]

    /// The grid of a size the initializer must accept; records a failure and returns nil otherwise.
    private static func grid(_ rows: Int, _ columns: Int) -> CellGrid? {
        let grid: CellGrid? = CellGrid(rows: rows, columns: columns)
        #expect(grid != nil, "\(rows) × \(columns) refused")
        return grid
    }

    /// The pair {a, b} in the stored order first < second.
    private static func ordered(_ a: Int, _ b: Int) -> CellPair {
        CellPair(first: min(a, b), second: max(a, b))
    }

    @Test func transposedSwapsRowsAndColumns() {
        for rows in 2...6 {
            for columns in 2...6 {
                guard let grid: CellGrid = Self.grid(rows, columns) else { continue }
                let flipped: CellGrid = grid.transposed
                #expect(flipped.rows == columns, "\(rows) × \(columns) rows")
                #expect(flipped.columns == rows, "\(rows) × \(columns) columns")
                #expect(flipped.count == grid.count)
                #expect(flipped.transposed == grid)
            }
        }
    }

    @Test func swappingSymmetriesAreBijectionsKeepingPairs() {
        for rows in 2...6 {
            for columns in 2...6 {
                guard let grid: CellGrid = Self.grid(rows, columns) else { continue }
                let flipped: CellGrid = grid.transposed
                let targetPairs: Set<CellPair> = Set(flipped.pairs)
                for symmetry in Self.swapping {
                    var seen: Set<Int> = []
                    for cell in 0..<grid.count {
                        guard let image: Int = grid.transposedImage(of: cell, under: symmetry) else {
                            Issue.record("\(rows) × \(columns) \(symmetry) cell \(cell): nil")
                            continue
                        }
                        #expect(flipped.contains(image), "\(rows) × \(columns) \(symmetry) cell \(cell) → \(image)")
                        seen.insert(image)
                    }
                    #expect(seen.count == flipped.count, "\(rows) × \(columns) \(symmetry) not a bijection")
                    var mapped: Set<CellPair> = []
                    for pair in grid.pairs {
                        guard let a: Int = grid.transposedImage(of: pair.first, under: symmetry),
                              let b: Int = grid.transposedImage(of: pair.second, under: symmetry) else { continue }
                        mapped.insert(Self.ordered(a, b))
                    }
                    #expect(mapped == targetPairs, "\(rows) × \(columns) \(symmetry) does not keep the pairs")
                }
            }
        }
    }

    @Test func formulasOnThreeByFourByHand() {
        guard let grid: CellGrid = Self.grid(3, 4) else { return }
        // R = 3, C = 4; the transposed grid is 4 × 3 (index = row · 3 + column). Order of `swapping`: quarterTurn
        // (c, 2 − r), threeQuarterTurn (3 − c, r), transpose (c, r), antiTranspose (3 − c, 2 − r).
        let cells: [Int] = [0, 1, 6, 11]
        // Cell 0 (0, 0): (0, 2), (3, 0), (0, 0), (3, 2).
        // Cell 1 (0, 1): (1, 2), (2, 0), (1, 0), (2, 2).
        // Cell 6 (1, 2): (2, 1), (1, 1), (2, 1), (1, 1).
        // Cell 11 (2, 3): (3, 0), (0, 2), (3, 2), (0, 0).
        let expected: [[Int]] = [[2, 9, 0, 11], [5, 6, 3, 8], [7, 4, 7, 4], [9, 2, 11, 0]]
        for (row, cell) in cells.enumerated() {
            for (index, symmetry) in Self.swapping.enumerated() {
                let image: Int? = grid.transposedImage(of: cell, under: symmetry)
                #expect(image == expected[row][index], "3 × 4 cell \(cell) \(symmetry)")
            }
        }
    }

    @Test func equalsImageOnSquareGrids() {
        for side in 2...6 {
            guard let grid: CellGrid = Self.grid(side, side) else { continue }
            #expect(grid.transposed == grid)
            for symmetry in Self.swapping {
                for cell in 0..<grid.count {
                    let transposedImage: Int? = grid.transposedImage(of: cell, under: symmetry)
                    let image: Int? = grid.image(of: cell, under: symmetry)
                    #expect(transposedImage != nil, "\(side) × \(side) \(symmetry) cell \(cell): nil")
                    #expect(transposedImage == image, "\(side) × \(side) \(symmetry) cell \(cell)")
                }
            }
        }
    }

    @Test func nilForKeepingSymmetriesAndOutsideCells() {
        for rows in 2...6 {
            for columns in 2...6 {
                guard let grid: CellGrid = Self.grid(rows, columns) else { continue }
                for symmetry in Self.keeping {
                    for cell in 0..<grid.count {
                        let image: Int? = grid.transposedImage(of: cell, under: symmetry)
                        #expect(image == nil, "\(rows) × \(columns) \(symmetry) cell \(cell)")
                    }
                }
                for symmetry in GridSymmetry.allCases {
                    #expect(grid.transposedImage(of: -1, under: symmetry) == nil, "\(rows) × \(columns) −1")
                    #expect(grid.transposedImage(of: grid.count, under: symmetry) == nil, "\(rows) × \(columns) count")
                }
            }
        }
    }
}
