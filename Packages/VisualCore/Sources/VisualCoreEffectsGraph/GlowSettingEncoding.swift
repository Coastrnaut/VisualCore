// GlowSettingEncoding — feature R03-G05-05 T-R03G0505-037 (agent K) (CLAUDE.md rule 13; contract
// specs/r03-g05-05-glsl-lighting-and-post-processing-v/contracts/look.md). The canonical look-encoding fields of a
// tier's glow and the look refusal of a glow refusal, lifted from the identical code of Color Alchemy Spires, Harmonic
// Archipelago, Prism Symphony and Ripple Clockwork: threshold, knee and intensity through `LookEncoding.number`, then
// radius and quality in decimal, or the single word "none" without a glow; a `GlowSettingError.range(field, value)`
// becomes the look's field "glow." + field with the same value.
import VisualCoreMath

extension GlowSetting {
    /// The word a look tier line holds when its tier has no glow: "none".
    public static let noneField: String = "none"

    /// The canonical look-encoding fields of a tier's glow: threshold, knee and intensity as `LookEncoding.number`
    /// (`%.17g`, C locale), then radius and quality in decimal; or `["none"]` when `glow` is nil.
    ///
    /// Range: exactly 5 fields for a glow, 1 for none. Cost: three number conversions. Deterministic: identical text
    /// on every platform.
    public static func encodingFields(_ glow: GlowSetting?) -> [String] {
        guard let glow else { return [noneField] }
        var fields: [String] = [glow.threshold, glow.knee, glow.intensity].map(LookEncoding.number)
        fields += [String(glow.radius), String(glow.quality)]
        return fields
    }
}

extension GlowSettingError {
    /// The prefix of a glow refusal's field in a look refusal: "glow.".
    public static let lookPrefix: String = "glow."

    /// This refusal as a look refusal: the field with `prefix` in front (default "glow.", for example
    /// "glow.intensity" or "glow.softStart") and the same value (a NaN stays NaN).
    ///
    /// - Parameter prefix: The text put in front of the field; any string.
    /// - Returns: The prefixed field and the value found.
    /// - Complexity: O(field length). Deterministic.
    public func prefixed(_ prefix: String = GlowSettingError.lookPrefix) -> (field: String, value: Double) {
        switch self {
        case let .range(field, value):
            return (prefix + field, value)
        }
    }
}
