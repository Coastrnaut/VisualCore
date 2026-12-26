// GridSymmetryStepTests — feature R03-G20-03 T-R03G2003-003 (FR-R03G2003-012; research D1; contract
// specs/r03-g20-03-procedural-level-compiler-and-autho/contracts/lifts.md §L1). The image of a unit step under the
// eight grid symmetries: on every grid 2 … 5 × 2 … 5, for every symmetry, cell, axis and sign whose step stays in the
// grid, stepping a cell then mapping both cells equals mapping the cell then stepping along ``stepImage`` (through
// ``CellGrid/image(of:under:)`` on squares and every non-swapping symmetry, ``CellGrid/transposedImage(of:under:)``
// for the four row-column swaps on rectangles; 4,480 checks); refusals of other axes and signs; and the 16 cells of
// data-model.md's step-image table written out, on a rectangle and a square. Explicit types and plain loops (CI
// type-check rule); short and fast.
import Testing
import VisualCoreMath

@Suite struct GridSymmetryStepTests {
    /// The four symmetries that swap rows and columns.
    private static let swaps: [GridSymmetry] = [.quarterTurn, .threeQuarterTurn, .transpose, .antiTranspose]

    /// The image of `cell` under `symmetry`: ``CellGrid/image(of:under:)`` unless the symmetry swaps rows and
    /// columns on a rectangle, then ``CellGrid/transposedImage(of:under:)`` (a cell of the transposed grid).
    private static func mapped(_ grid: CellGrid, _ cell: Int, _ symmetry: GridSymmetry) -> Int? {
        if swaps.contains(symmetry) && grid.rows != grid.columns {
            return grid.transposedImage(of: cell, under: symmetry)
        }
        return grid.image(of: cell, under: symmetry)
    }

    /// The cell one unit step from `cell` along `axis` (0: the column changes, 1: the row changes) with `sign`, or nil
    /// when the step leaves `grid`.
    private static func step(_ grid: CellGrid, _ cell: Int, axis: Int, sign: Int) -> Int? {
        let row: Int = grid.row(of: cell) + (axis == 1 ? sign : 0)
        let column: Int = grid.column(of: cell) + (axis == 0 ? sign : 0)
        return grid.index(row: row, column: column)
    }

    /// Stepping then mapping equals mapping then stepping along the image, every grid 2 … 5 × 2 … 5, every symmetry,
    /// cell, axis and sign whose step stays in the grid (4,480 checks).
    @Test func stepCommutesWithEveryCellMap() throws {
        var checked: Int = 0
        let signs: [Int] = [1, -1]
        for rows in 2...5 {
            for columns in 2...5 {
                let grid: CellGrid = try #require(CellGrid(rows: rows, columns: columns))
                for symmetry in GridSymmetry.allCases {
                    let swapped: Bool = GridSymmetryStepTests.swaps.contains(symmetry)
                    let target: CellGrid = swapped ? grid.transposed : grid
                    for cell in 0..<grid.count {
                        for axis in 0...1 {
                            for sign in signs {
                                guard let next = GridSymmetryStepTests.step(grid, cell, axis: axis, sign: sign) else {
                                    continue
                                }
                                let from: Int = try #require(GridSymmetryStepTests.mapped(grid, cell, symmetry))
                                let to: Int = try #require(GridSymmetryStepTests.mapped(grid, next, symmetry))
                                let image = try #require(grid.stepImage(axis: axis, sign: sign, under: symmetry))
                                let stepped: Int? = GridSymmetryStepTests.step(
                                    target, from, axis: image.axis, sign: image.sign)
                                #expect(stepped == to, "\(rows) × \(columns) \(symmetry) cell \(cell) \(axis) \(sign)")
                                checked += 1
                            }
                        }
                    }
                }
            }
        }
        #expect(checked == 4_480)
    }

    /// Axes other than 0 and 1 and signs other than ±1 give nil under every symmetry.
    @Test func refusesOtherAxesAndSigns() throws {
        let grid: CellGrid = try #require(CellGrid(rows: 3, columns: 4))
        let badAxes: [Int] = [-1, 2]
        let badSigns: [Int] = [0, 2, -2]
        for symmetry in GridSymmetry.allCases {
            for axis in badAxes {
                #expect(grid.stepImage(axis: axis, sign: 1, under: symmetry) == nil)
                #expect(grid.stepImage(axis: axis, sign: -1, under: symmetry) == nil)
            }
            for sign in badSigns {
                #expect(grid.stepImage(axis: 0, sign: sign, under: symmetry) == nil)
                #expect(grid.stepImage(axis: 1, sign: sign, under: symmetry) == nil)
            }
        }
    }

    /// The step-image table of data-model.md (s = sign): per symmetry, the image axis and the sign factor of an axis-0
    /// and an axis-1 step, checked for s = +1 and −1 on a 3 × 4 and a 4 × 4 grid (the result is size-independent).
    @Test func tableIsExact() throws {
        let symmetries: [GridSymmetry] = [
            .identity, .halfTurn, .mirrorRows, .mirrorColumns,
            .quarterTurn, .threeQuarterTurn, .transpose, .antiTranspose,
        ]
        let axis0Axis: [Int] = [0, 0, 0, 0, 1, 1, 1, 1]
        let axis0Factor: [Int] = [1, -1, 1, -1, 1, -1, 1, -1]
        let axis1Axis: [Int] = [1, 1, 1, 1, 0, 0, 0, 0]
        let axis1Factor: [Int] = [1, -1, -1, 1, -1, 1, 1, -1]
        let signs: [Int] = [1, -1]
        let rectangle: CellGrid = try #require(CellGrid(rows: 3, columns: 4))
        let square: CellGrid = try #require(CellGrid(rows: 4, columns: 4))
        let grids: [CellGrid] = [rectangle, square]
        for grid in grids {
            for index in 0..<symmetries.count {
                let symmetry: GridSymmetry = symmetries[index]
                for sign in signs {
                    let along0 = try #require(grid.stepImage(axis: 0, sign: sign, under: symmetry))
                    #expect(along0.axis == axis0Axis[index], "\(symmetry) axis 0")
                    #expect(along0.sign == axis0Factor[index] * sign, "\(symmetry) axis 0 sign \(sign)")
                    let along1 = try #require(grid.stepImage(axis: 1, sign: sign, under: symmetry))
                    #expect(along1.axis == axis1Axis[index], "\(symmetry) axis 1")
                    #expect(along1.sign == axis1Factor[index] * sign, "\(symmetry) axis 1 sign \(sign)")
                }
            }
        }
    }
}
