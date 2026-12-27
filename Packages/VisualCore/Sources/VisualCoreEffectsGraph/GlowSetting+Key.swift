// GlowSetting+Key — feature R04-F05 T-R04F05-022 (agent C) (FR-R04F05-007; contracts/shaders.md §P5; research D6). What
// the threshold of the glow measures, and the graph of a glow setting with that choice. The setting itself gains no
// field, so its encoding and every recorded look stay as they are.

/// What the glow's threshold measures; the raw value is the `key` parameter of the `emissive` pass.
///
/// Range: only two values exist. Cost: O(1). Deterministic.
public enum GlowKey: Int, Sendable, Equatable, CaseIterable {
    /// Rec. 709 luminance, the default: saturated red, blue and magenta seldom glow.
    case luminance = 0
    /// The largest channel: every hue glows alike.
    case peak = 1
}

extension GlowSetting {
    /// The graph of ``graph(reduceFlashing:)`` with the threshold measured by `key`.
    ///
    /// Range: `.luminance` returns the existing graph unchanged, without a `key` parameter; `.peak` adds `key` 1 to the
    /// `emissive` pass and changes nothing else. With `.peak` the caller's part cap must be a peak cap
    /// (`LitShading.capPeak`) below the soft start, and the setting must have been made with that cap as
    /// `softStartAbove`: a check against a luminance cap says nothing about the peak. `encodingFields` does not hold
    /// the key; a look that uses `.peak` adds the raw value to its own encoding. Cost: O(1). Deterministic.
    public func graph(reduceFlashing: Bool, key: GlowKey) -> EffectGraphDescription {
        let plain: EffectGraphDescription = graph(reduceFlashing: reduceFlashing)
        guard key == .peak else { return plain }
        var keyed: EffectGraphDescription = plain
        for index in keyed.passes.indices where keyed.passes[index].id == Self.passID {
            keyed.passes[index].params["key"] = [Double(key.rawValue)]
        }
        return keyed
    }
}
