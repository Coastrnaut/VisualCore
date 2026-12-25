// GridSymmetry — feature R03-G12-03 T-R03G1203-005 (contract
// specs/r03-g12-03-procedural-level-compiler-and-autho/contracts/grid-symmetry-walk.md, section
// "VisualCoreMath/GridSymmetry.swift"). The eight symmetries of the square (the dihedral group of order 8) acting on
// the cells of a ``CellGrid``: four rotations, two mirrors and two diagonal reflections. A square grid admits all
// eight; a non-square grid only the four that keep its shape. Lifted here so a level compiler can recognise and
// collapse symmetric layouts without a private copy. Pure, deterministic, exact integer arithmetic.

/// One of the eight symmetries of a square, acting on the cells of a ``CellGrid`` of `R` rows and `C` columns.
///
/// Cell (r, c) maps to: `identity` (r, c); `quarterTurn` (c, R − 1 − r), clockwise; `halfTurn`
/// (R − 1 − r, C − 1 − c); `threeQuarterTurn` (C − 1 − c, r); `mirrorRows` (R − 1 − r, c); `mirrorColumns`
/// (r, C − 1 − c); `transpose` (c, r); `antiTranspose` (C − 1 − c, R − 1 − r). The four that swap rows and columns
/// (`quarterTurn`, `threeQuarterTurn`, `transpose`, `antiTranspose`) apply only to square grids. The raw value is the
/// case name; `allCases` is in declaration order. Deterministic.
public enum GridSymmetry: String, Sendable, Hashable, Codable, CaseIterable {
    /// Every cell stays where it is: (r, c) → (r, c).
    case identity
    /// A clockwise quarter turn, (r, c) → (c, R − 1 − r); square grids only.
    case quarterTurn
    /// A half turn about the centre, (r, c) → (R − 1 − r, C − 1 − c).
    case halfTurn
    /// A clockwise three-quarter turn (a counter-clockwise quarter turn), (r, c) → (C − 1 − c, r); square grids only.
    case threeQuarterTurn
    /// The mirror that reverses the rows (north ↔ south), (r, c) → (R − 1 − r, c).
    case mirrorRows
    /// The mirror that reverses the columns (west ↔ east), (r, c) → (r, C − 1 − c).
    case mirrorColumns
    /// The reflection across the main diagonal, (r, c) → (c, r); square grids only.
    case transpose
    /// The reflection across the anti-diagonal, (r, c) → (C − 1 − c, R − 1 − r); square grids only.
    case antiTranspose
}

extension CellGrid {
    /// The symmetries that map this grid onto itself: all eight ``GridSymmetry`` cases in case order when
    /// rows == columns, otherwise `[.identity, .halfTurn, .mirrorRows, .mirrorColumns]`.
    ///
    /// Eight or four elements, always beginning with `.identity`. Deterministic; cost O(1).
    public var symmetries: [GridSymmetry] {
        if rows == columns { return GridSymmetry.allCases }
        return [.identity, .halfTurn, .mirrorRows, .mirrorColumns]
    }

    /// The cell that `cell` moves to under `symmetry`, on this same grid, or nil when `cell` lies outside
    /// 0 ..< ``count`` or `symmetry` is not in ``symmetries`` (a row-column swapping symmetry of a non-square grid).
    ///
    /// Any `Int` is accepted. The result, when present, is in 0 ..< ``count``, and for each listed symmetry the map is
    /// a bijection on the cells that keeps 4-adjacency. Exact integer arithmetic; deterministic; cost O(1).
    public func image(of cell: Int, under symmetry: GridSymmetry) -> Int? {
        guard contains(cell) else { return nil }
        let square: Bool = rows == columns
        let row: Int = cell / columns
        let column: Int = cell % columns
        let lastRow: Int = rows - 1
        let lastColumn: Int = columns - 1
        switch symmetry {
        case .identity:
            return cell
        case .halfTurn:
            return (lastRow - row) * columns + (lastColumn - column)
        case .mirrorRows:
            return (lastRow - row) * columns + column
        case .mirrorColumns:
            return row * columns + (lastColumn - column)
        case .quarterTurn:
            guard square else { return nil }
            return column * columns + (lastRow - row)
        case .threeQuarterTurn:
            guard square else { return nil }
            return (lastColumn - column) * columns + row
        case .transpose:
            guard square else { return nil }
            return column * columns + row
        case .antiTranspose:
            guard square else { return nil }
            return (lastColumn - column) * columns + (lastRow - row)
        }
    }
}
