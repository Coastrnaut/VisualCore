// LitShading+Levelled.swift — R03-G17-05 lift (clarify Q1, research D0; CLAUDE.md rule 13). The hue-normalised
// emission that Color Vaults' pool wrote inline and Photon Orchard's crystals need: a colour scaled so that its
// relative luminance equals a given level, so twelve hues of unequal luminance glow equally. GPU twin
// `vc_litLevelled` of `vc/level.glsl` (VisualCoreRendering).
import Foundation

extension LitShading {
    /// The colour `colour` scaled to the relative luminance `luminance`: `colour / Y(colour) * luminance`, with Y the
    /// shared ``luminance(_:)``; the zero colour when Y ≤ 0. The hue (channel ratios) is kept.
    ///
    /// The operations and their order are those of the inline site it replaces (`h / y`, then `* k` with the level
    /// formed by the caller first), so an adopting twin's values stay bit for bit.
    ///
    /// - Parameters:
    ///   - colour: A linear RGB colour; channels ≥ 0 in practice (the hue wheel's colours have Y 0.347688 …
    ///     0.399212).
    ///   - luminance: The wanted relative luminance, ≥ 0 in practice (the callers' levels are 0 … 2.5).
    /// - Returns: Linear RGB whose ``luminance(_:)`` equals `luminance` within 1e-12 relative; `.zero` for Y ≤ 0;
    ///   a NaN or infinite input propagates (no refusal: the callers' looks are checked before shading).
    /// - Complexity: O(1), no allocation. Deterministic. GPU parity within 2/255 of `vc_litLevelled` after the fit
    ///   for colours with Y ≥ 1e-3 (the GPU guards Y with max(Y, 1e-5) instead of returning zero).
    public static func levelled(_ colour: SIMD3<Double>, luminance: Double) -> SIMD3<Double> {
        let y: Double = LitShading.luminance(colour)
        guard y > 0 else { return .zero }
        return colour / y * luminance
    }
}
