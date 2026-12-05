// LitLightEncoding — feature R03-G05-05 T-R03G0505-037 (agent K) (CLAUDE.md rule 13; contract
// specs/r03-g05-05-glsl-lighting-and-post-processing-v/contracts/look.md). The canonical look-encoding fields of a
// shared light, lifted from the identical tier-line code of Color Alchemy Spires, Harmonic Archipelago, Prism Symphony
// and Ripple Clockwork: keyLight x y z, keyIntensity, ambientSky r g b, ambientGround r g b, specularPower and
// specularIntensity, each through `LookEncoding.number`. Joined by `LookEncoding.line` the twelve fields give the same
// text as the three-number vectors of `LookEncoding.vector`, so every look digest stays the same.
import VisualCoreMath

extension LitLight {
    /// The twelve canonical look-encoding fields of this light, each `LookEncoding.number` (`%.17g`, C locale):
    /// keyLight x y z, keyIntensity, ambientSky r g b, ambientGround r g b, specularPower, specularIntensity.
    ///
    /// Range: exactly 12 fields of a checked light (finite values, so no field is "nan" or "inf"); joined with one
    /// space they equal the light's part of a look tier line written with `LookEncoding.vector` for the three vectors.
    /// Cost: 12 number conversions and one array of 12 strings. Deterministic: identical text on every platform.
    public var encodingFields: [String] {
        let values: [Double] = [
            keyLight.x, keyLight.y, keyLight.z, keyIntensity,
            ambientSky.x, ambientSky.y, ambientSky.z,
            ambientGround.x, ambientGround.y, ambientGround.z,
            specularPower, specularIntensity,
        ]
        return values.map(LookEncoding.number)
    }
}
