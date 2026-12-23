// LatticeAxis — feature R03-G17-01 T-R03G1701-005 (contract
// specs/r03-g17-01-domain-rules-normalized-action-cont/contracts/photon-orchard-core.md, section "VisualCoreMath").
// The six axis directions of the integer lattice, their unit steps, opposites, ring turns and ASCII names: the beam
// directions Photon Orchard turns, shared and game-free (owner reuse ruling 2026-12-03) so a later lattice game does
// not write them again. Exact integer arithmetic only; standard library only (no Foundation).

/// One of the six axis directions of the integer lattice, numbered 0 … 5 as +x, +y, +z, −x, −y, −z.
///
/// The raw value r is the stored form (synthesized `Codable` encodes the bare integer r); the opposite direction has
/// raw value (r + 3) mod 6, and a turn moves round the ring of six raw values. Every member is pure and deterministic,
/// with no allocation. Cost: O(1).
public enum LatticeAxis: Int, Sendable, Hashable, Codable, CaseIterable {
    /// The +x direction, raw value 0.
    case plusX = 0
    /// The +y direction, raw value 1.
    case plusY
    /// The +z direction, raw value 2.
    case plusZ
    /// The −x direction, raw value 3.
    case minusX
    /// The −y direction, raw value 4.
    case minusY
    /// The −z direction, raw value 5.
    case minusZ

    /// The unit step of the axis: (1,0,0), (0,1,0), (0,0,1), (−1,0,0), (0,−1,0) or (0,0,−1).
    ///
    /// Range: exactly one coordinate is ±1, the others 0; the unit of ``opposite`` is the negated unit.
    /// Deterministic; cost O(1).
    public var unit: GridPoint {
        switch self {
        case .plusX: return GridPoint(x: 1, y: 0, z: 0)
        case .plusY: return GridPoint(x: 0, y: 1, z: 0)
        case .plusZ: return GridPoint(x: 0, y: 0, z: 1)
        case .minusX: return GridPoint(x: -1, y: 0, z: 0)
        case .minusY: return GridPoint(x: 0, y: -1, z: 0)
        case .minusZ: return GridPoint(x: 0, y: 0, z: -1)
        }
    }

    /// The reverse direction, raw value (r + 3) mod 6; `opposite.opposite` is self.
    ///
    /// Range: every axis; never self. Deterministic; cost O(1).
    public var opposite: LatticeAxis {
        turned(by: 3)
    }

    /// The axis `direction` places round the ring of six raw values:
    /// `RingTurns.stepped(rawValue, direction: direction, count: 6)`, so −z turned by +1 is +x and +x turned by −1 is
    /// −z.
    ///
    /// Range: any `direction` whose sum with the raw value fits an `Int` (normally ±1); the result's raw value is
    /// ((r + direction) mod 6 + 6) mod 6. Exact and deterministic; cost O(1).
    public func turned(by direction: Int) -> LatticeAxis {
        let raw: Int = RingTurns.stepped(rawValue, direction: direction, count: 6)
        guard let axis: LatticeAxis = LatticeAxis(rawValue: raw) else {
            preconditionFailure("a wrapped raw value \(raw) lies in 0 … 5")
        }
        return axis
    }

    /// The ASCII name of the axis: "+x", "+y", "+z", "-x", "-y" or "-z" (a hyphen-minus, never U+2212).
    ///
    /// Range: two ASCII characters, sign then letter. Deterministic; cost O(1), a string literal.
    public var name: String {
        switch self {
        case .plusX: return "+x"
        case .plusY: return "+y"
        case .plusZ: return "+z"
        case .minusX: return "-x"
        case .minusY: return "-y"
        case .minusZ: return "-z"
        }
    }
}
