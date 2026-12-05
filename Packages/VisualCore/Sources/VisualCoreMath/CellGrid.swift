// CellGrid — feature R03-G05-01 T-R03G0501-004 (FR-R03G0501-005; contract
// specs/r03-g05-01-domain-rules-normalized-action-cont/contracts). The row-major rectangular cell grid that Colorfall
// Canyons' level and generator each computed privately, moved here so Color Alchemy Spires and later grid games share
// one rule: rows ≥ 1, columns ≥ 1, rows · columns ≤ 65,536; cell = row · columns + column; row 0 is north. The
// 4-neighbours come in the fixed order east, south, west, north (equal to `ColorfallCanyonsLevel.neighbours(of:)` on
// every in-grid cell), and the adjacent pairs row-major with east before south. Pure, deterministic, value semantics.

/// An unordered pair of adjacent cells of a ``CellGrid``, stored with `first` < `second`.
///
/// Encodes as the JSON object {"first": …, "second": …} (synthesized `Codable`). The initializer does not check its
/// values; ``CellGrid/pairs`` only produces pairs with `first` < `second` at Manhattan distance 1. Cost: O(1).
public struct CellPair: Sendable, Hashable, Codable {
    /// The smaller cell index of the pair (the west or north cell).
    public let first: Int
    /// The larger cell index of the pair (the east or south cell).
    public let second: Int

    /// The pair (first, second), unchecked (callers check their own order and range). Cost: O(1).
    public init(first: Int, second: Int) {
        self.first = first
        self.second = second
    }
}

/// A rectangular grid of `rows` × `columns` cells numbered row-major: cell = row · columns + column, row 0 north,
/// column 0 west.
///
/// Range: 1 ≤ rows, 1 ≤ columns, rows · columns ≤ ``maxCells`` (checked by the failable initializer, overflow-safe).
/// Every query is exact integer arithmetic and deterministic; cells outside `0 ..< count` give nil or empty results.
public struct CellGrid: Sendable, Hashable {
    /// The largest number of cells a grid may hold: 65,536 (2¹⁶).
    public static let maxCells: Int = 65_536

    /// The number of rows, 1 … ``maxCells``; row 0 is the north edge.
    public let rows: Int
    /// The number of columns, 1 … ``maxCells``; column 0 is the west edge.
    public let columns: Int

    /// A grid of `rows` × `columns` cells, or nil unless rows ≥ 1, columns ≥ 1 and rows · columns ≤ ``maxCells``.
    ///
    /// The product is computed with overflow reporting, so `Int.max` and other huge sizes return nil without
    /// trapping. Deterministic; cost O(1).
    public init?(rows: Int, columns: Int) {
        guard rows >= 1, columns >= 1 else { return nil }
        let product: (partialValue: Int, overflow: Bool) = rows.multipliedReportingOverflow(by: columns)
        guard !product.overflow, product.partialValue <= Self.maxCells else { return nil }
        self.rows = rows
        self.columns = columns
    }

    /// The number of cells, rows · columns, 1 … ``maxCells``. Cost: O(1).
    public var count: Int { rows * columns }

    /// Whether `cell` is a cell of the grid: 0 ≤ cell < ``count``. Any `Int` is accepted. Cost: O(1).
    public func contains(_ cell: Int) -> Bool {
        cell >= 0 && cell < count
    }

    /// The cell at (`row`, `column`), row · columns + column, or nil when either lies outside the grid.
    ///
    /// Any `Int` is accepted; out-of-range rows or columns give nil. Deterministic; cost O(1).
    public func index(row: Int, column: Int) -> Int? {
        guard row >= 0, row < rows, column >= 0, column < columns else { return nil }
        return row * columns + column
    }

    /// The row of `cell`, cell / columns, 0 ..< rows (0 is north).
    ///
    /// Precondition: ``contains(_:)`` is true for `cell`. Deterministic; cost O(1), one division.
    public func row(of cell: Int) -> Int {
        precondition(contains(cell), "cell \(cell) outside a \(rows) × \(columns) grid")
        return cell / columns
    }

    /// The column of `cell`, cell mod columns, 0 ..< columns (0 is west).
    ///
    /// Precondition: ``contains(_:)`` is true for `cell`. Deterministic; cost O(1), one division.
    public func column(of cell: Int) -> Int {
        precondition(contains(cell), "cell \(cell) outside a \(rows) × \(columns) grid")
        return cell % columns
    }

    /// The in-grid 4-neighbours of `cell` in the fixed order east, south, west, north (cell + 1, cell + columns,
    /// cell − 1, cell − columns), skipping those beyond an edge; empty when `cell` is outside the grid.
    ///
    /// Equal on every in-grid cell to Colorfall Canyons' level rule. At most four elements; deterministic; cost O(1).
    public func neighbours(of cell: Int) -> [Int] {
        guard contains(cell) else { return [] }
        let column: Int = cell % columns
        let row: Int = cell / columns
        var result: [Int] = []
        result.reserveCapacity(4)
        if column + 1 < columns { result.append(cell + 1) }
        if row + 1 < rows { result.append(cell + columns) }
        if column > 0 { result.append(cell - 1) }
        if row > 0 { result.append(cell - columns) }
        return result
    }

    /// The cells of `row` from west to east (columns 0 ..< columns); empty when `row` is outside 0 ..< rows.
    ///
    /// Deterministic; cost O(columns).
    public func rowCells(_ row: Int) -> [Int] {
        guard row >= 0, row < rows else { return [] }
        let start: Int = row * columns
        return Array(start ..< start + columns)
    }

    /// The cells of `column` from north to south (row 0 first); empty when `column` is outside 0 ..< columns.
    ///
    /// Deterministic; cost O(rows).
    public func columnCells(_ column: Int) -> [Int] {
        guard column >= 0, column < columns else { return [] }
        return Array(stride(from: column, to: count, by: columns))
    }

    /// Every pair of adjacent cells (Manhattan distance 1), each once with `first` < `second`: cells in row-major
    /// order, and for each cell its east pair (if any) before its south pair (if any).
    ///
    /// Count: rows · (columns − 1) + (rows − 1) · columns. Deterministic; cost O(count), one allocation.
    public var pairs: [CellPair] {
        var result: [CellPair] = []
        result.reserveCapacity(rows * (columns - 1) + (rows - 1) * columns)
        for row in 0 ..< rows {
            for column in 0 ..< columns {
                let cell: Int = row * columns + column
                if column + 1 < columns { result.append(CellPair(first: cell, second: cell + 1)) }
                if row + 1 < rows { result.append(CellPair(first: cell, second: cell + columns)) }
            }
        }
        return result
    }
}
