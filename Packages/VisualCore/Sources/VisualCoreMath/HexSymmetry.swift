// HexSymmetry — feature R03-G24-03 (or R03-G25-03, whichever implements first; clarify Q2 of both) lift L1
// (contract specs/r03-g24-03-procedural-level-compiler-and-autho/contracts/hex-symmetry.md). The twelve symmetries
// of the axial hexagonal lattice about 0.0 — six sixth-turns, each with or without the mirror (q, r) → (r, q) — that
// Snowflake Foundry's and Geode Locksmith's level compilers key their levels by, lifted game-free into VisualCoreMath
// beside `HexCell` so neither game keeps a private copy (rule 13). Exact integer arithmetic only; standard library
// only.

/// One of the twelve symmetries of the axial hexagonal lattice about 0.0: the mirror (q, r) → (r, q) when
/// ``mirrored``, then ``turns`` sixth-turns counter-clockwise (`HexCell.rotated(by:)`).
///
/// Every symmetry maps neighbours to neighbours and keeps `HexCell.distance`, so a rule that counts neighbours (as
/// Snowflake Foundry's growth does) acts the same on a shape and on its image. Pure and deterministic.
public struct HexSymmetry: Sendable, Hashable {
    /// The sixth-turns applied after the optional mirror, 0 … 5.
    public let turns: Int

    /// Whether the mirror (q, r) → (r, q) is applied first.
    public let mirrored: Bool

    /// The symmetry of `turns` sixth-turns (wrapped to 0 … 5 by `RingTurns.wrapped(_:count:)`, so −1 equals 5)
    /// after the mirror when `mirrored`. Exact. Cost: O(1).
    public init(turns: Int, mirrored: Bool) {
        self.turns = RingTurns.wrapped(turns, count: 6)
        self.mirrored = mirrored
    }

    /// All twelve symmetries: unmirrored turns 0 … 5, then mirrored turns 0 … 5; the identity first. Cost: O(1).
    public static let all: [HexSymmetry] = (0..<12).map { (index: Int) -> HexSymmetry in
        HexSymmetry(turns: index % 6, mirrored: index >= 6)
    }

    /// The image of `cell`: (q, r) → (r, q) when mirrored, then `rotated(by: turns)`.
    ///
    /// Range: |q|, |r| ≤ `Int.max / 4` (as `HexCell`). Keeps `distance` and the neighbour relation. Exact. Cost: O(1).
    public func apply(_ cell: HexCell) -> HexCell {
        let mirroredCell: HexCell = mirrored ? HexCell(q: cell.r, r: cell.q) : cell
        return mirroredCell.rotated(by: turns)
    }

    /// The symmetry that undoes this one: `inverse.apply(apply(c)) == c` for every cell. A mirrored symmetry is its
    /// own inverse; an unmirrored one turns back by `turns`. Exact. Cost: O(1).
    public var inverse: HexSymmetry {
        HexSymmetry(turns: mirrored ? turns : -turns, mirrored: mirrored)
    }

    /// The index in `HexCell.directions` of the image of `HexCell.directions[index]`: (index + turns) mod 6, or
    /// (1 − index + turns) mod 6 when mirrored (the mirror swaps 1.0 and 0.1). `index` is wrapped to 0 … 5 first.
    /// Exact. Cost: O(1).
    public func directionIndex(_ index: Int) -> Int {
        let wrapped: Int = RingTurns.wrapped(index, count: 6)
        return RingTurns.wrapped(mirrored ? 1 - wrapped + turns : wrapped + turns, count: 6)
    }

    /// The coefficients of the image of the half plane a·q + b·r ≤ d: the pair (a′, b′) with a′·q′ + b′·r′ = a·q + b·r
    /// for every cell (q, r) and its image (q′, r′), so the cell lies in the half plane exactly when its image lies in
    /// a′·q + b′·r ≤ d (the bound d is unchanged). Computed on the images of 1.0 and 0.1 under ``inverse``.
    ///
    /// Range: |a|, |b| ≤ `Int.max / 4`. Exact. Cost: O(1).
    public func formImage(a: Int, b: Int) -> (a: Int, b: Int) {
        let back: HexSymmetry = inverse
        let first: HexCell = back.apply(HexCell(q: 1, r: 0))
        let second: HexCell = back.apply(HexCell(q: 0, r: 1))
        return (a: a * first.q + b * first.r, b: a * second.q + b * second.r)
    }
}
