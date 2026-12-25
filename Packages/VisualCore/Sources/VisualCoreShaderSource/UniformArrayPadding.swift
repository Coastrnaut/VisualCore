// UniformArrayPadding.swift — R03-G10-05 T-R03G1005-003 (research D0): the float array a game hands to a GLSL
// `float` array uniform, sized to the declared array. Lifted from three identical round-three copies (Phase Prism,
// Polar Waveglass, Bessel Fountain).

/// Float arrays sized for a GLSL array uniform.
///
/// Pure and deterministic; no GL type is involved, so the rule is tested on the host.
public enum UniformArrayPadding {
    /// `values` cut or zero-filled to exactly `max(count, 0)` elements; a non-finite value becomes 0.
    ///
    /// Range: any `values`, any `count` (a negative count gives an empty array). Cost: O(max(count, 0)).
    /// Deterministic: finite values are copied bit-exact.
    public static func padded(_ values: [Float], count: Int) -> [Float] {
        var result: [Float] = Array(repeating: 0, count: max(count, 0))
        for (slot, value) in values.prefix(result.count).enumerated() { result[slot] = value.isFinite ? value : 0 }
        return result
    }
}
