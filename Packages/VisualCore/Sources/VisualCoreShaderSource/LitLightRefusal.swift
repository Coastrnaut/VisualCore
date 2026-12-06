// LitLightRefusal — feature R03-G06-05 T-R03G0605-030 (convergence round 1; CLAUDE.md rule 13). The field and value a
// lit game reports when `LitLight` refuses its settings, lifted from Color Alchemy Spires and Gradient Locksmith, which
// each mapped `LitShadingError` the same way: "light.keyLight" with the squared length of the direction (NaN when not
// finite), "light.keyIntensity", "light.ambient" with the first refused channel (sky r, g, b, then ground r, g, b; NaN
// when none is out of range), "light.specularPower" and "light.specularIntensity" with the refused value.
// Pure and deterministic.

extension LitLight {
    /// The field and value that name `error`, the refusal of `LitLight(keyLight:keyIntensity:ambientSky:
    /// ambientGround:specularPower:specularIntensity:)` for these arguments (see the file header).
    ///
    /// - Parameters:
    ///   - error: The refusal.
    ///   - keyLight: The direction that was refused or accepted.
    ///   - ambientSky: The ambient sky colour that was passed.
    ///   - ambientGround: The ambient ground colour that was passed.
    /// - Returns: The field, prefixed "light.", and its value.
    /// - Complexity: O(1). Deterministic.
    public static func refusal(_ error: LitShadingError, keyLight: SIMD3<Double>, ambientSky: SIMD3<Double>,
                               ambientGround: SIMD3<Double>) -> (field: String, value: Double) {
        switch error {
        case .keyLight:
            let lengthSquared: Double = (keyLight * keyLight).sum()
            return ("light.keyLight", lengthSquared.isFinite ? lengthSquared : .nan)
        case let .keyIntensity(value):
            return ("light.keyIntensity", value)
        case .ambient:
            var found: Double = .nan
            for channel in [ambientSky.x, ambientSky.y, ambientSky.z, ambientGround.x, ambientGround.y, ambientGround.z]
            where !(channel >= 0 && channel <= 1) {
                found = channel
                break
            }
            return ("light.ambient", found)
        case let .specularPower(value):
            return ("light.specularPower", value)
        case let .specularIntensity(value):
            return ("light.specularIntensity", value)
        }
    }
}
