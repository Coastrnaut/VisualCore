// HexCell — feature R03-G25-01 T-R03G2501-003 (contract
// specs/r03-g25-01-domain-rules-normalized-action-cont/contracts/geode-locksmith-core.md §Shared, research S1).
// The axial hexagonal cell that Snowflake Foundry wrote as `SnowflakeFoundryCell` (R03-G24), lifted game-free into
// VisualCoreMath so Geode Locksmith shares it instead of copying it (owner reuse ruling 2026-12-03). `init(q:r:)`,
// `text`, `rotated()` (one sixth-turn, (q, r) → (−r, q + r)) and the row-major `<` keep exactly the meaning they had
// there, and `Codable` stays synthesized with the keys `q` and `r`, so `SnowflakeFoundryCell` becomes an alias and its
// pins do not change. Added for the lift: `origin`, `directions`, `distance`, `rotated(by:)` (turns wrapped with
// RingTurns.wrapped), `neighbours()` and `ring(_:)`. Exact integer arithmetic only; standard library only.

/// One cell of the axial hexagonal lattice: column `q` and row `r`, game-free (the lattice of Snowflake Foundry and
/// Geode Locksmith).
///
/// Order (`<`) is row-major: by `r`, then by `q`. The initializer does not check. Encodes as {"q": …, "r": …}.
/// Range: |q|, |r| ≤ `Int.max / 4`, so q + r, the distance and every turn stay exact (outside it the integer
/// arithmetic may trap). Every member is pure and deterministic.
public struct HexCell: Sendable, Hashable, Codable, Comparable {
    /// The axial column.
    public let q: Int
    /// The axial row.
    public let r: Int

    /// The cell (`q`, `r`), unchecked.
    ///
    /// Range: any `Int` values are stored; the other members are exact for |q|, |r| ≤ `Int.max / 4`. Cost: O(1).
    public init(q: Int, r: Int) {
        self.q = q
        self.r = r
    }

    /// The centre cell 0.0, the pivot of every turn and the cell at distance 0. Exact. Cost: O(1).
    public static let origin: HexCell = HexCell(q: 0, r: 0)

    /// The six unit steps, 60° apart counter-clockwise: 1.0, 0.1, -1.1, -1.0, 0.-1, 1.-1 — each one the previous
    /// turned by ``rotated(by:)`` once. Exact. Cost: O(1).
    public static let directions: [HexCell] = [
        HexCell(q: 1, r: 0), HexCell(q: 0, r: 1), HexCell(q: -1, r: 1),
        HexCell(q: -1, r: 0), HexCell(q: 0, r: -1), HexCell(q: 1, r: -1),
    ]

    /// The canonical text "<q>.<r>" (for example "1.-2", "0.0"). Range: any cell. Exact. Cost: O(digits).
    public var text: String {
        String(q) + "." + String(r)
    }

    /// The hexagonal distance from 0.0: max(|q|, |r|, |q + r|), the ring the cell lies on (0 for 0.0 only).
    ///
    /// Range: |q|, |r| ≤ `Int.max / 4`. The result is ≥ 0 and unchanged by every turn. Exact. Cost: O(1).
    public var distance: Int {
        max(abs(q), abs(r), abs(q + r))
    }

    /// The cell turned `turns` sixth-turns (60° each, counter-clockwise) about 0.0: each turn maps (q, r) to
    /// (−r, q + r) (1.0 → 0.1 → -1.1). `turns` may be any `Int`; it is wrapped to 0 … 5 by
    /// `RingTurns.wrapped(turns, count: 6)` first, so six turns, and −1 against 5, give the same cell. With the
    /// default of one turn this is Snowflake Foundry's `rotated()`.
    ///
    /// Range: |q|, |r| ≤ `Int.max / 4` (every intermediate stays in range). Keeps ``distance``. Exact. Cost: O(1)
    /// (at most five single turns).
    public func rotated(by turns: Int = 1) -> HexCell {
        let count: Int = RingTurns.wrapped(turns, count: 6)
        var cell: HexCell = self
        for _ in 0..<count {
            cell = HexCell(q: -cell.r, r: cell.q + cell.r)
        }
        return cell
    }

    /// The six cells next to this one: self + each of ``directions``, in direction order.
    ///
    /// Range: |q|, |r| ≤ `Int.max / 4`. Each result lies at hexagonal distance 1 from this cell. Exact. Cost: O(1)
    /// (six cells).
    public func neighbours() -> [HexCell] {
        var cells: [HexCell] = []
        cells.reserveCapacity(HexCell.directions.count)
        for step in HexCell.directions {
            cells.append(HexCell(q: q + step.q, r: r + step.r))
        }
        return cells
    }

    /// The cells at hexagonal distance `radius` from 0.0, in row-major order: [0.0] for 0, 6 · radius cells above,
    /// [] below 0.
    ///
    /// Range: any `radius`; defined for radius ≤ 1,000 — the cells are built by walking the (2 · radius + 1)² box, so
    /// a larger radius is a caller error (documented, not trapped) that costs time and memory. Exact. Cost:
    /// O(radius²) time, O(radius) memory.
    public static func ring(_ radius: Int) -> [HexCell] {
        if radius < 0 { return [] }
        if radius == 0 { return [origin] }
        var cells: [HexCell] = []
        cells.reserveCapacity(6 * radius)
        for row in -radius...radius {
            for column in -radius...radius {
                let cell: HexCell = HexCell(q: column, r: row)
                if cell.distance == radius { cells.append(cell) }
            }
        }
        return cells
    }

    /// Row-major order: `lhs` before `rhs` when its row is lower, or the rows are equal and its column is lower.
    /// Range: any cells. Exact. Cost: O(1).
    public static func < (lhs: HexCell, rhs: HexCell) -> Bool {
        if lhs.r != rhs.r { return lhs.r < rhs.r }
        return lhs.q < rhs.q
    }
}
