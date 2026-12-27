// EffectShaders+EmissivePeak — feature R04-F05 T-R04F05-025 (agent C) (FR-R04F05-007; contracts/shaders.md §P5;
// research D7). The bright extraction of the emissive pass with the largest channel as its level. The text is made from
// the existing one by replacing its one level line, so the shared tap and knee code cannot drift apart.
import Foundation

extension EffectShaders {
    /// The level line of `emissivePrefilter`: Rec. 709 luminance. It occurs there exactly once. Deterministic.
    static let emissiveLuminanceLine: String = "float l = dot(s, vec3(0.2126, 0.7152, 0.0722));"

    /// The level line of `emissivePrefilterPeak`: the largest channel. Deterministic.
    static let emissivePeakLine: String = "float l = max(s.r, max(s.g, s.b));"

    /// `emissivePrefilter` with its level line replaced by the largest channel, so every hue passes the threshold
    /// alike; the GPU twin of `EmissiveReference.prefilter(_:threshold:knee:key:)` with `.peak`.
    ///
    /// Range: the uniforms of `emissivePrefilter`. It is in none of the shader lists (`fragments`,
    /// `emissiveFragments`), because the pass builds it only when a graph asks for the peak key. Cost: one text
    /// replacement, once per process. Deterministic.
    static let emissivePrefilterPeak: String = emissivePrefilter
        .replacingOccurrences(of: emissiveLuminanceLine, with: emissivePeakLine)
}
