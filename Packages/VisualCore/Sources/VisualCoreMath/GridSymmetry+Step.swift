// GridSymmetry+Step — feature R03-G20-03 T-R03G2003-005 (FR-R03G2003-012; lift L1; spec clarify Q7, Q12; contract
// specs/r03-g20-03-procedural-level-compiler-and-autho/contracts/lifts.md §L1). The image of an axis-aligned unit step
// under a ``GridSymmetry``: the axis (0 along a row, the column changes; 1 along a column, the row changes) and the
// sign the step takes after the symmetry, for all eight symmetries, so a level compiler can key the movers of a layout
// (corridors, shuttles, sliders, rails) under ``CellGrid/image(of:under:)`` and
// ``CellGrid/transposedImage(of:under:)``. Game-free; exact integers; standard library only.

extension CellGrid {
    /// The image of a unit step along `axis` with sign `sign` under `symmetry`: the axis and sign the step has after
    /// the symmetry maps both of its cells. Axis 0 is a step along a row (the column changes by `sign`), axis 1 a step
    /// along a column (the row changes by `sign`). `identity` and `mirrorRows` keep an axis-0 step, `halfTurn` and
    /// `mirrorColumns` reverse it; the four row-column swaps turn it into an axis-1 step (`quarterTurn` and
    /// `transpose` with the same sign, `threeQuarterTurn` and `antiTranspose` reversed). Axis 1: `identity` and
    /// `mirrorColumns` keep it, `halfTurn` and `mirrorRows` reverse it, `threeQuarterTurn` and `transpose` turn it into
    /// axis 0 with the same sign, `quarterTurn` and `antiTranspose` reversed.
    ///
    /// Range: nil unless `axis` is 0 or 1 and `sign` is +1 or −1; every symmetry is accepted on every grid, the
    /// row-column swaps included (they agree with ``image(of:under:)`` on a square and with
    /// ``transposedImage(of:under:)`` on a rectangle: stepping a cell then mapping it equals mapping it then stepping
    /// along the image). The result does not depend on the grid's size. Determinism: exact, no state. Cost: O(1).
    public func stepImage(axis: Int, sign: Int, under symmetry: GridSymmetry) -> (axis: Int, sign: Int)? {
        guard axis == 0 || axis == 1, sign == 1 || sign == -1 else { return nil }
        let alongRow: Bool = axis == 0
        switch symmetry {
        case .identity:
            return (axis: axis, sign: sign)
        case .halfTurn:
            return (axis: axis, sign: -sign)
        case .mirrorRows:
            return (axis: axis, sign: alongRow ? sign : -sign)
        case .mirrorColumns:
            return (axis: axis, sign: alongRow ? -sign : sign)
        case .quarterTurn:
            return alongRow ? (axis: 1, sign: sign) : (axis: 0, sign: -sign)
        case .threeQuarterTurn:
            return alongRow ? (axis: 1, sign: -sign) : (axis: 0, sign: sign)
        case .transpose:
            return alongRow ? (axis: 1, sign: sign) : (axis: 0, sign: sign)
        case .antiTranspose:
            return alongRow ? (axis: 1, sign: -sign) : (axis: 0, sign: -sign)
        }
    }
}
