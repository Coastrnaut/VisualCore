// R03-G04-05 T-R03G0405-031: the GLSL literal text every experience interpolates into its shader sources.

/// GLSL literal text for numbers a shader source interpolates from Swift constants.
///
/// One shared form (lifted from four round-three experiences, R03-G04-05): Swift's shortest round-trip text of the
/// value, with ".0" appended when it has neither a decimal point nor an exponent, so the literal is a GLSL float and
/// the CPU twin and the shader read the same number. Deterministic; no locale is involved.
public enum GLSLLiteral {
    /// `value` as a GLSL float literal; a non-finite value gives "0.0".
    ///
    /// Cost: O(1). Deterministic.
    public static func float(_ value: Double) -> String {
        guard value.isFinite else { return "0.0" }
        let text: String = "\(value)"
        return text.contains(".") || text.contains("e") ? text : text + ".0"
    }

    /// `vec3(x, y, z)` of `value` with ``float(_:)`` components.
    ///
    /// Cost: O(1). Deterministic.
    public static func vec3(_ value: SIMD3<Double>) -> String {
        "vec3(\(float(value.x)), \(float(value.y)), \(float(value.z)))"
    }
}
