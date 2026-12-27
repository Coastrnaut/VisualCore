// HexLayout — feature R03-G24-04 T-R03G2404-007 (contracts/lift.md L5). Where the cells of the axial hexagonal lattice
// (`HexCell`) stand in the world, written once for the scenes of Snowflake Foundry and Geode Locksmith: the ground
// plane y = origin.y, one unit between neighbouring cells, q to the east (+x) and r to the north-east, so a higher row
// lies farther from a camera in the south (lower z). Pure double arithmetic; no state.
import VisualCoreMath

/// The fixed world layout of the axial hexagonal lattice: one step is one world unit, q runs east, r north-east.
///
/// A namespace without state. Every member is pure and deterministic.
public enum HexLayout {
    /// The world distance of neighbouring rows: √3 ÷ 2.
    public static let rowStep: Double = 3.0.squareRoot() / 2

    /// The world point of `cell`: origin + (q + r ÷ 2, 0, −r · √3 ÷ 2).
    ///
    /// Range: |q|, |r| ≤ 2^51 for an exact x offset; any finite origin. Neighbouring cells lie 1 apart within rounding,
    /// and the cell 0.0 at the zero origin gives +0 in every component. Deterministic. Cost: O(1).
    public static func point(_ cell: HexCell, origin: Vec3) -> Vec3 {
        point(q: Double(cell.q), r: Double(cell.r), origin: origin)
    }

    /// The world point of the axial place (`q`, `r`), also between cells, by the same formula.
    ///
    /// Range: any finite numbers; a non-finite one gives a non-finite point. For whole `q` and `r` the result equals
    /// that of ``point(_:origin:)`` bit for bit. Deterministic. Cost: O(1).
    public static func point(q: Double, r: Double, origin: Vec3) -> Vec3 {
        Vec3(origin.x + (q + r / 2), origin.y, origin.z - r * rowStep)
    }

    /// The unit world direction of `HexCell.directions[index]`, `index` wrapped to 0 … 5.
    ///
    /// Index 0 is east (+x), and each further one turns 60° counter-clockwise seen from above. Range: any `index`.
    /// The length is 1 within rounding. Deterministic. Cost: O(1).
    public static func direction(_ index: Int) -> Vec3 {
        point(HexCell.directions[RingTurns.wrapped(index, count: HexCell.directions.count)], origin: Vec3.zero)
    }
}
