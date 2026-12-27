// LitShading+Peak — feature R04-F05 T-R04F05-022 (agent C) (FR-R04F05-008; contracts/shaders.md §P5). The peak cap of a
// lit colour: the largest channel stays at or below a cap and the hue is kept. A look whose glow measures the peak
// (`GlowKey.peak`) caps its parts with this function, so no part reaches the soft start of the glow. The GPU twin is
// vc_capPeak of vc/peak.glsl (VisualCoreRendering). The order of the operations is part of the contract.

extension LitShading {
    /// `c · min(1, cap ÷ max(peak(c), 1e-5))`, peak the largest channel: keeps the hue.
    ///
    /// Range: finite linear RGB ≥ 0; cap 0 … 1e6. A cap that is negative or not finite counts as 0 (black). Cost: O(1).
    /// Deterministic. GPU twin `vc_capPeak` within 2/255.
    public static func capPeak(_ c: SIMD3<Double>, cap: Double) -> SIMD3<Double> {
        let limit: Double = cap.isFinite && cap > 0 ? cap : 0
        let peak: Double = max(c.x, max(c.y, c.z))
        return c * min(1, limit / max(peak, 1e-5))
    }
}
