// GridPoint — feature R03-G04-01 T-R03G0401-004 (FR-R03G0401-005; research D3; analysis A1; contract
// specs/r03-g04-01-domain-rules-normalized-action-cont/contracts/harmonic-archipelago-core.md). The integer grid point
// that Harmonic Helix and Ripple Clockwork each declared, moved here unchanged: the stored properties x, y, z, the
// unchecked memberwise initializer and the synthesized Codable with the keys x, y and z, so every stored byte stays the
// same. It adds the exact `Double` vector both games computed privately and the integer division rounded half away from
// zero that Helix uses for Q30 sums (n / 2³⁰) and for means (analysis A1). Pure, deterministic, no allocation.
import Foundation

/// A point of the integer grid, in grid units.
///
/// Encodes as the JSON object {"x": …, "y": …, "z": …} (synthesized `Codable`, keys x, y, z). The initializer does
/// not check its values; callers (levels) check their own ranges. Every `Int` is accepted; ``vector`` is exact for
/// |coordinate| ≤ 2⁵³. Cost: O(1); exact.
public struct GridPoint: Sendable, Hashable, Codable {
    /// The x coordinate in grid units.
    public let x: Int
    /// The y coordinate in grid units.
    public let y: Int
    /// The z coordinate in grid units.
    public let z: Int

    /// The point (x, y, z), unchecked (levels check it). Cost: O(1).
    public init(x: Int, y: Int, z: Int) {
        self.x = x
        self.y = y
        self.z = z
    }

    /// The point as a `Vec3` of `Double` components.
    ///
    /// Range: exact for |coordinate| ≤ 2⁵³ (every grid level stays within ±1,000,000, the `Segment3` range); larger
    /// magnitudes round to the nearest `Double`. Deterministic; cost O(1), three conversions.
    public var vector: Vec3 { Vec3(Double(x), Double(y), Double(z)) }

    /// `value` / `divisor` rounded half away from zero: ±0.5 goes to ±1, ±1.5 to ±2.
    ///
    /// Range: `divisor` > 0 (a precondition); every `value`, except `Int64.min` with divisor 1 (its quotient 2⁶³
    /// has no `Int64`). Equal on every input to Harmonic Helix's `HarmonicHelixField.rounded(n)` (divisor 2³⁰) and
    /// `HarmonicHelixCompiler.roundedQuotient(v, d)` (which compute ⌊(|v| · 2 + d) / (2d)⌋ with the sign of v); here
    /// the magnitude is split as q · d + r and rounded up when 2r ≥ d, which never overflows. Exact integer
    /// arithmetic; deterministic; cost O(1), one division.
    public static func roundedQuotient(_ value: Int64, _ divisor: Int64) -> Int64 {
        precondition(divisor > 0, "divisor \(divisor) must be positive")
        let magnitude: UInt64 = value.magnitude
        let unsignedDivisor: UInt64 = UInt64(divisor)
        let quotient: UInt64 = magnitude / unsignedDivisor
        let remainder: UInt64 = magnitude % unsignedDivisor
        let rounded: UInt64 = remainder >= unsignedDivisor - remainder ? quotient + 1 : quotient
        let signedMagnitude: Int64 = Int64(rounded)
        return value < 0 ? -signedMagnitude : signedMagnitude
    }
}
