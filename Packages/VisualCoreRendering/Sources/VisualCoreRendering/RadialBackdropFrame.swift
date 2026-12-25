// RadialBackdropFrame — feature R03-G06-05 T-R03G0605-033 (convergence round 1; CLAUDE.md rule 13). The two framebuffer
// values of the shared radial backdrop (`vc/radial.glsl`) that Color Alchemy Spires and Gradient Locksmith each
// computed privately: the centre `u_centre`, a world point projected into pixels (origin bottom left, as
// `gl_FragCoord`; the frame's centre when the point lies at or behind the eye, clip w ≤ 1e-9), and `u_halfDiagonal`.
// Pure and deterministic. Convergence round 3 (T-R03G0605-041) adds the two uniform writers both games held:
// `setFrame(_:centre:halfDiagonal:)` and `setGradient(_:_:inner:outer:shape:)`; the fragment's q is
// `vc_radialBackdropQ` in `vc/radial.glsl`.
import VisualCoreMath
import VisualCoreParameters

/// The framebuffer centre and half diagonal of the radial backdrop (see the file header).
public enum RadialBackdropFrame {
    /// `centre` projected by `viewProjection` into a `width` × `height` framebuffer in pixels (origin bottom left);
    /// the frame's centre when clip w ≤ 1e-9. Cost: O(1). Deterministic.
    public static func centre(_ centre: Vec3, viewProjection: Mat4, width: Int, height: Int) -> SIMD2<Float> {
        let clip: Vec4 = viewProjection * Vec4(centre, 1)
        guard clip.w > 1e-9 else { return SIMD2<Float>(Float(width) / 2, Float(height) / 2) }
        let x: Double = (clip.x / clip.w * 0.5 + 0.5) * Double(width)
        let y: Double = (clip.y / clip.w * 0.5 + 0.5) * Double(height)
        return SIMD2<Float>(Float(x), Float(y))
    }

    /// The backdrop vertex stage: `a_position` (location 0) is already in normalised device coordinates (the quad
    /// `Mesh.screenQuad`, z 0) and passes through as `gl_Position`; no varyings (R03-G06-05 T-R03G0605-038).
    public static let vertexSource: String = """
    precision highp float;
    layout(location = 0) in vec3 a_position;
    void main() {
        gl_Position = vec4(a_position.xy, 0.0, 1.0);
    }

    """

    /// The backdrop fragment stage: `prefix` (the game's header and functions), then the uniforms `u_centre` and
    /// `u_halfDiagonal`, `out vec4 color`, and a `main` that sets `float q = vc_radialBackdropQ(gl_FragCoord.xy,
    /// u_centre, u_halfDiagonal)` and writes `vec4(<colour>, 1.0)`, where `colour` is a GLSL expression of `q` (for
    /// example the game's sRGB backdrop call). `prefix` must include `vc/radial.glsl`. Lifted from seven round-three
    /// games (R03-G10-05 T-R03G1005-029). Cost: O(text). Deterministic.
    public static func fragmentSource(prefix: String, colour: String) -> String {
        prefix + """
        uniform vec2 u_centre;
        uniform float u_halfDiagonal;
        out vec4 color;
        void main() {
            float q = vc_radialBackdropQ(gl_FragCoord.xy, u_centre, u_halfDiagonal);
            color = vec4(\(colour), 1.0);
        }

        """
    }

    /// Half the diagonal of a `width` × `height` framebuffer in pixels. Cost: O(1). Deterministic.
    public static func halfDiagonal(width: Int, height: Int) -> Float {
        Float(0.5 * (Double(width) * Double(width) + Double(height) * Double(height)).squareRoot())
    }

    /// The uniform of the backdrop centre in pixels (`vec2`).
    public static let centreUniform: String = "u_centre"

    /// The uniform of the framebuffer's half diagonal in pixels (`float`).
    public static let halfDiagonalUniform: String = "u_halfDiagonal"

    /// Writes `centre` to `u_centre` and `halfDiagonal` to `u_halfDiagonal` of the bound `program` (call after
    /// `use()`); a uniform the compiler removed is skipped. Cost: O(1).
    @MainActor
    public static func setFrame(_ program: ShaderProgram, centre: SIMD2<Float>, halfDiagonal: Float) {
        program.setIfPresent(centreUniform, centre)
        program.setIfPresent(halfDiagonalUniform, halfDiagonal)
    }

    /// Writes `gradient.uniforms` (inner, outer, shape = (radius, falloff)) to the uniforms named `inner`, `outer`
    /// and `shape` of the bound `program` (call after `use()`); a uniform the compiler removed is skipped.
    /// Cost: O(1).
    @MainActor
    public static func setGradient(_ program: ShaderProgram, _ gradient: RadialGradient, inner: String,
                                   outer: String, shape: String) {
        let values: (inner: SIMD3<Float>, outer: SIMD3<Float>, shape: SIMD2<Float>) = gradient.uniforms
        program.setIfPresent(inner, values.inner)
        program.setIfPresent(outer, values.outer)
        program.setIfPresent(shape, values.shape)
    }
}
