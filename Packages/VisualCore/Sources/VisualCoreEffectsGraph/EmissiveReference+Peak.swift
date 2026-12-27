// EmissiveReference+Peak — feature R04-F05 T-R04F05-022 (agent C) (FR-R04F05-007; contracts/shaders.md §P5). The CPU
// reference of the glow's prefilter with a choice of its level: Rec. 709 luminance as before, or the largest channel.
// The GPU text of the second choice is `EffectShaders.emissivePrefilterPeak` (VisualCoreEffects). The order of the
// operations is part of the contract.

extension EmissiveReference {
    /// The largest channel of `rgb`. Cost: O(1). Deterministic.
    ///
    /// Range: finite linear light; the result is one of the three channels.
    public static func peak(_ rgb: SIMD3<Double>) -> Double {
        max(rgb.x, max(rgb.y, rgb.z))
    }

    /// ``prefilter(_:threshold:knee:)`` with its level L measured by `key`; `.luminance` calls it.
    ///
    /// Range: linear light, channels ≥ 0; threshold 0 … 16; knee 0 … 1. Cost: O(1). Deterministic.
    public static func prefilter(_ rgb: SIMD3<Double>, threshold: Double, knee: Double,
                                 key: GlowKey) -> SIMD3<Double> {
        guard key == .peak else { return prefilter(rgb, threshold: threshold, knee: knee) }
        let k: Double = knee * threshold
        let l: Double = peak(rgb)
        var soft: Double = min(max(l - threshold + k, 0), 2 * k)
        soft = soft * soft / (4 * k + 1e-5)
        let contribution: Double = max(soft, l - threshold) / max(l, 1e-5)
        return rgb * contribution
    }
}
