// RadialGradientEncoding — feature R03-G06-05 T-R03G0605-047 (convergence round 4; CLAUDE.md rule 13). The canonical
// look-encoding fields of a radial backdrop, lifted from the identical tier-line code of Color Alchemy Spires and
// Gradient Locksmith: `LookEncoding.vector(inner)`, `LookEncoding.vector(outer)`, then radius and falloff through
// `LookEncoding.number`. The text is the same as before, so every look digest stays the same.
import VisualCoreMath

extension RadialGradient {
    /// The four canonical look-encoding fields of this gradient: the inner and outer colours as
    /// `LookEncoding.vector` (three numbers each), then radius and falloff as `LookEncoding.number`.
    ///
    /// Range: exactly 4 fields of a checked gradient. Cost: 8 number conversions. Deterministic: identical text on
    /// every platform.
    public var encodingFields: [String] {
        [LookEncoding.vector(inner), LookEncoding.vector(outer)] + [radius, falloff].map(LookEncoding.number)
    }
}
