// CellGrid+Transpose — feature R03-G13-03 T-R03G1303-007 (contract
// specs/r03-g13-03-procedural-level-compiler-and-autho/contracts/modular-rank-transpose.md, section
// "VisualCoreMath/CellGrid+Transpose.swift"; research D1). The four row-column swapping symmetries of
// ``GridSymmetry`` (quarterTurn, threeQuarterTurn, transpose, antiTranspose) on a rectangle, mapped into the
// transposed grid (columns × rows). ``CellGrid/image(of:under:)`` keeps its committed contract (nil for a swap on a
// rectangle); this separate image lets a level compiler key a rectangular layout over all eight symmetries. Same
// (row, column) formulas as ``GridSymmetry``, so the two agree on square grids. Pure, deterministic, exact integers.

extension CellGrid {
    /// The grid with rows and columns swapped: ``columns`` rows × ``rows`` columns.
    ///
    /// Range: always a valid grid (the cell count is unchanged, so 1 … ``maxCells``); never fails for a grid that
    /// exists. Determinism: a pure function of `rows` and `columns`. Cost: O(1).
    public var transposed: CellGrid {
        guard let grid: CellGrid = CellGrid(rows: columns, columns: rows) else {
            preconditionFailure("a \(rows) × \(columns) grid has no transpose")
        }
        return grid
    }

    /// The cell of ``transposed`` that `cell` (r, c) of this R × C grid moves to under `symmetry` when it swaps rows
    /// and columns: `quarterTurn` (c, R − 1 − r), clockwise; `threeQuarterTurn` (C − 1 − c, r); `transpose` (c, r);
    /// `antiTranspose` (C − 1 − c, R − 1 − r); each target numbered row-major in the C × R grid (index = row · R +
    /// column).
    ///
    /// Range: any `Int` and any symmetry are accepted; nil for `identity`, `halfTurn`, `mirrorRows`, `mirrorColumns`
    /// and for a cell outside 0 ..< ``count``. A result is in 0 ..< ``count``, each of the four maps is a bijection
    /// onto the cells of ``transposed`` that keeps 4-adjacency, and on a square grid the result equals
    /// ``image(of:under:)``. Determinism: exact integer arithmetic, no state. Cost: O(1).
    public func transposedImage(of cell: Int, under symmetry: GridSymmetry) -> Int? {
        guard contains(cell) else { return nil }
        let row: Int = cell / columns
        let column: Int = cell % columns
        let lastRow: Int = rows - 1
        let lastColumn: Int = columns - 1
        // The transposed grid has `rows` columns, so a target (row′, column′) is row′ · rows + column′.
        let width: Int = rows
        switch symmetry {
        case .identity, .halfTurn, .mirrorRows, .mirrorColumns:
            return nil
        case .quarterTurn:
            return column * width + (lastRow - row)
        case .threeQuarterTurn:
            return (lastColumn - column) * width + row
        case .transpose:
            return column * width + row
        case .antiTranspose:
            return (lastColumn - column) * width + (lastRow - row)
        }
    }
}
