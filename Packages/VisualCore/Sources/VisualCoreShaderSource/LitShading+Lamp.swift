// LitShading+Lamp.swift — R03-G16-05 lift (clarify Q6, research D0; CLAUDE.md rule 13). The lamp term that six
// round-three games wrote inline (Bessel Fountain, Color Alchemy Spires, Gradient Locksmith, Phase Prism, Polar
// Waveglass, Standing Wave Garden): a surface colour lit by the shared base term plus an emitted core, with the grey
// specular added. GPU twin `vc_litLamp` of `vc/lamp.glsl` (VisualCoreRendering).
import Foundation

extension LitShading {
    /// The lamp term `colour · (albedo · base + core) + specular`: a colour lit by `base` at `albedo`, plus an
    /// emitted `core` in the same colour, plus the specular highlight. Uncapped: the caller caps it
    /// (``capLuminance(_:cap:)``) or lets the glow take it, then fits and encodes.
    ///
    /// The operations and their order are those of the inline sites it replaces (`albedo * base`, then `+ core` on
    /// every channel, then `colour *`, then `+ specular`), so an adopting twin's values stay bit for bit.
    ///
    /// - Parameters:
    ///   - colour: The linear RGB colour of the surface and of its emission; channels ≥ 0 in practice.
    ///   - albedo: The share of the base light the surface reflects, ≥ 0 in practice.
    ///   - base: The base term ``base(normal:toViewer:light:)`` (linear RGB, 0 … 5).
    ///   - specular: The specular colour, usually ``specular(normal:toViewer:light:)`` on every channel.
    ///   - core: The emitted gain added to every channel of the lit term before the colour is applied.
    /// - Returns: Linear RGB, unbounded above; a NaN or infinite input propagates (no refusal: the callers' looks are
    ///   checked before shading).
    /// - Complexity: O(1), no allocation. Deterministic. GPU parity within 2/255 of `vc_litLamp` after the fit.
    public static func lamp(colour: SIMD3<Double>, albedo: Double, base: SIMD3<Double>, specular: SIMD3<Double>,
                            core: Double) -> SIMD3<Double> {
        colour * (albedo * base + SIMD3<Double>(repeating: core)) + specular
    }
}
