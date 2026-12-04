// ParityGeometry — feature R03-G04-09 T-R03G0409-006 (agent D) (research D9, lift L7). The angle grid of the games'
// shading-parity tests, lifted from the `normal` and `toViewer` that Harmonic Helix, Ripple Clockwork, Prism Symphony
// and Harmonic Archipelago each carried (Packages/ExperiencesRound03/*/ExperienceTests/*LookParityTests.swift): a
// `side` × `side` grid whose column x tilts the normal by π/2 · x/63 about the y axis and whose row y tilts the
// direction to the viewer by π/2 · y/63 about the x axis. Same operations in the same order, so every value is
// bit-identical to the copies. Test-only (rule R5). No clock, no random source.
import Foundation

extension ParityGrid {
    /// Cells per side of the games' parity grids (64; the games' `grid`).
    public static let side: Int = 64

    /// The normal of grid column `x`: angle a = π/2 · x/63 about the y axis, (sin a, 0, cos a). Range: x in
    /// 0 … 63 gives a in 0 … π/2; unit length. Cost: O(1). Deterministic.
    public static func normal(_ x: Int) -> SIMD3<Double> {
        let a: Double = Double.pi / 2 * Double(x) / 63
        return SIMD3<Double>(sin(a), 0, cos(a))
    }

    /// The direction to the viewer of grid row `y`: angle b = π/2 · y/63 about the x axis, (0, sin b, cos b).
    /// Range: y in 0 … 63 gives b in 0 … π/2; unit length. Cost: O(1). Deterministic.
    public static func toViewer(_ y: Int) -> SIMD3<Double> {
        let b: Double = Double.pi / 2 * Double(y) / 63
        return SIMD3<Double>(0, sin(b), cos(b))
    }
}
