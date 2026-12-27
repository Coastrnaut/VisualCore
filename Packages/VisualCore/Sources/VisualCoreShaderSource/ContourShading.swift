// ContourShading.swift — CPU twin of vc/contour.glsl (feature R04-F05 T-R04F05-019; FR-R04F05-005; contract
// specs/r04-f05-shader-variant-compilation-and-emis/contracts/shaders.md §P3).
//
// An even line at every multiple of a spacing. Its edge is as wide as the footprint of one pixel, given by the caller
// in value units; between a quarter and half a spacing the line fades to its mean, so a line that is thinner than a
// pixel becomes one even tone and never noise. The edge stops growing at half a spacing (amendment A1): without that
// bound the tone would rise to 1 for large footprints.
//
// The operations and their order are those of the shader and of the contract; an equal formula in another order is a
// defect (twin digest). The shader clamps where this twin throws.

/// Why a contour was refused; the associated value is the input given.
public enum ContourError: Error, Sendable, Equatable {
    /// The value is not finite or beyond ±1e12.
    case value(Double)
    /// The spacing is outside 1e-6 … 1e6.
    case spacing(Double)
    /// The half width is outside 0 … spacing ÷ 4.
    case halfWidth(Double)
    /// The footprint is negative or not finite.
    case footprint(Double)
}

/// The CPU twin of `vc/contour.glsl`: an even line at every multiple of a spacing that fades to one tone.
public enum ContourShading {
    /// The brightness 0 … 1 of the repeated line at `value`; 1 on a multiple of `spacing`.
    ///
    /// Range: see `ContourError`; all lengths in value units. The caller gives the footprint of one pixel in value
    /// units. Up to a quarter spacing the line is drawn, from half a spacing on every point has the one tone
    /// 2 · halfWidth ÷ spacing + ½. Order of checks: value, spacing, half width, footprint. Cost: O(1), no power, no
    /// square root. Deterministic. A footprint below 1e-4 spacings counts as that. On the GPU keep |value| within 512
    /// spacings and the footprint at 0.02 spacings or more; outside, the 2/255 is not promised.
    public static func value(_ value: Double, spacing: Double, halfWidth: Double,
                             footprint: Double) throws(ContourError) -> Double {
        guard value.isFinite, abs(value) <= 1e12 else { throw .value(value) }
        guard spacing >= 1e-6, spacing <= 1e6 else { throw .spacing(spacing) }
        guard halfWidth >= 0, halfWidth <= spacing * 0.25 else { throw .halfWidth(halfWidth) }
        guard footprint.isFinite, footprint >= 0 else { throw .footprint(footprint) }
        let t: Double = value / spacing + 0.5
        let distance: Double = abs(t - t.rounded(.down) - 0.5) * spacing
        let edge: Double = min(max(footprint, spacing * 1e-4), spacing * 0.5)
        let line: Double = 1 - smoothstep(halfWidth, halfWidth + edge, distance)
        let mean: Double = min((2 * halfWidth + edge) / spacing, 1)
        let flat: Double = smoothstep(0.25, 0.5, footprint / spacing)
        return line * (1 - flat) + mean * flat
    }

    /// GLSL's smoothstep: t = clamp((x − low) ÷ (high − low), 0, 1); t · t · (3 − 2 · t).
    ///
    /// Range: low < high, not checked; the result is 0 … 1. Cost: O(1). Deterministic.
    private static func smoothstep(_ low: Double, _ high: Double, _ x: Double) -> Double {
        let t: Double = min(max((x - low) / (high - low), 0), 1)
        return t * t * (3 - 2 * t)
    }
}
