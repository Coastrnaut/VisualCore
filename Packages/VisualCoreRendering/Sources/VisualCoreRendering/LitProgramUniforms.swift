// LitProgramUniforms.swift — feature R03-G05-05 T-R03G0505-033 (CLAUDE.md rule 13): the lit vertex stage, the
// `LitLight` uniform block and the camera uniforms that the shaders and lit drawings of Color Alchemy Spires,
// Harmonic Archipelago, Prism Symphony and Ripple Clockwork each repeated (and Harmonic Helix's camera preamble),
// lifted so that every lit game declares, writes and frames them the same way. The texts are byte-identical to the
// copies, so every expanded shader source and shader pin stays unchanged.
import VisualCoreMath
import VisualCoreShaderSource

/// The camera of one lit frame: the view-projection matrix, its column-major floats for `u_mvp` and the eye for
/// `u_eye`. Deterministic.
public struct LitCameraFrame: Equatable, Sendable {
    /// projection(aspect) · view of the camera.
    public let viewProjection: Mat4
    /// `viewProjection.floats` (16 column-major values).
    public let mvp: [Float]
    /// The camera's eye in world space, as Float.
    public let eye: SIMD3<Float>
}

/// The shared names, GLSL texts and writers of a lit program's light and camera uniforms (`vc/lighting.glsl` takes the
/// light as `u_key`, `u_keyI`, `u_sky`, `u_ground`, `u_specPow`, `u_specI`). Main actor for the writers only.
public enum LitProgramUniforms {
    /// The world-space direction towards the key light (`LitLight.keyLight`).
    public static let keyUniform: String = "u_key"
    /// The key light's intensity (`LitLight.keyIntensity`).
    public static let keyIntensityUniform: String = "u_keyI"
    /// The sky ambient colour (`LitLight.ambientSky`).
    public static let skyUniform: String = "u_sky"
    /// The ground ambient colour (`LitLight.ambientGround`).
    public static let groundUniform: String = "u_ground"
    /// The specular exponent (`LitLight.specularPower`).
    public static let specularPowerUniform: String = "u_specPow"
    /// The specular intensity (`LitLight.specularIntensity`).
    public static let specularIntensityUniform: String = "u_specI"
    /// The model-view-projection matrix of the vertex stage.
    public static let mvpUniform: String = "u_mvp"
    /// The eye position of the vertex stage.
    public static let eyeUniform: String = "u_eye"

    /// The lit vertex stage: `a_position` (location 0), `a_normal` (location 1) and `a_uv` (location 2) in world space;
    /// outputs `v_normal`, `v_toViewer` (`u_eye` − position), `v_uv` and `v_world`. Neither direction is normalised
    /// here; the shading normalises with the shared guard.
    public static let vertex: String = """
    precision highp float;
    layout(location = 0) in vec3 a_position;
    layout(location = 1) in vec3 a_normal;
    layout(location = 2) in vec2 a_uv;
    uniform mat4 u_mvp;
    uniform vec3 u_eye;
    out vec3 v_normal;
    out vec3 v_toViewer;
    out vec2 v_uv;
    out vec3 v_world;
    void main() {
        v_normal = a_normal;
        v_toViewer = u_eye - a_position;
        v_uv = a_uv;
        v_world = a_position;
        gl_Position = u_mvp * vec4(a_position, 1.0);
    }

    """

    /// The six light uniform declarations, one per line, each line ending in a newline; a fragment interpolates them
    /// where it declares its light.
    public static let lightDeclarations: String = """
    uniform vec3 u_key;
    uniform float u_keyI;
    uniform vec3 u_sky;
    uniform vec3 u_ground;
    uniform float u_specPow;
    uniform float u_specI;

    """

    /// Writes `light` to the bound `program`'s six light uniforms (each skipped when the program does not use it).
    /// Call after `use()`. Cost: O(1).
    @MainActor
    public static func setLight(_ program: ShaderProgram, _ light: LitLight) {
        program.setIfPresent(keyUniform, light.keyLight)
        program.setIfPresent(keyIntensityUniform, light.keyIntensity)
        program.setIfPresent(skyUniform, light.ambientSky)
        program.setIfPresent(groundUniform, light.ambientGround)
        program.setIfPresent(specularPowerUniform, light.specularPower)
        program.setIfPresent(specularIntensityUniform, light.specularIntensity)
    }

    /// Writes the camera uniforms `u_mvp` and `u_eye` of the bound `program` (each skipped when unused). Cost: O(1).
    @MainActor
    public static func setCamera(_ program: ShaderProgram, mvp: [Float], eye: SIMD3<Float>) {
        program.setIfPresent(mvpUniform, matrix4: mvp)
        program.setIfPresent(eyeUniform, eye)
    }

    /// The frame of `camera` for a `width` × `height` framebuffer: projection at aspect width ÷ height times view,
    /// its floats and the eye. Range: width, height > 0. Cost: O(1). Deterministic.
    public static func frame(_ camera: OrbitCamera, width: Int, height: Int) -> LitCameraFrame {
        let aspect: Double = Double(width) / Double(height)
        let viewProjection: Mat4 = camera.projection(aspect: aspect) * camera.view()
        let eye: Vec3 = camera.eye
        return LitCameraFrame(viewProjection: viewProjection, mvp: viewProjection.floats,
                              eye: SIMD3<Float>(Float(eye.x), Float(eye.y), Float(eye.z)))
    }
}
