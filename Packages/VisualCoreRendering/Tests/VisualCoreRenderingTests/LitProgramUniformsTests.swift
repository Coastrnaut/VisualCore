// LitProgramUniformsTests — feature R03-G05-05 T-R03G0505-033: the shared lit vertex stage and light declarations
// compile with a fragment that reads every light uniform, the program exposes all eight names, the writers run
// without a GL error, and the camera frame equals projection · view with the eye as Float.
import CVisualCoreGL
import VisualCoreMath
import VisualCoreShaderSource
import XCTest
@testable import VisualCoreRendering

@MainActor
final class LitProgramUniformsTests: XCTestCase {
    private static let fragment: String = "precision highp float;\n" + LitProgramUniforms.lightDeclarations + """
    in vec3 v_normal;
    in vec3 v_toViewer;
    in vec2 v_uv;
    in vec3 v_world;
    out vec4 color;
    void main() {
        float k = max(dot(normalize(v_normal), u_key), 0.0) * u_keyI;
        float s = pow(max(dot(normalize(v_toViewer), u_key), 0.0), u_specPow) * u_specI;
        color = vec4(u_sky + u_ground + vec3(k + s) + vec3(v_uv, v_world.x) * 0.0, 1.0);
    }
    """

    func testTheSharedTextsCompileAndTheWritersSetEveryUniform() throws {
        let light: LitLight = try LitLight(keyLight: SIMD3<Double>(0.35, -0.45, 0.82), keyIntensity: 0.9,
                                           ambientSky: SIMD3<Double>(0.10, 0.11, 0.14),
                                           ambientGround: SIMD3<Double>(0.03, 0.03, 0.04), specularPower: 48,
                                           specularIntensity: 0.35)
        var names: [String] = []
        var glError: GLenum = GLenum(GL_NO_ERROR)
        let scene: ProbeScene = ProbeScene(setup: { ctx in
            let program: ShaderProgram = try ctx.resources.program(vertex: LitProgramUniforms.vertex,
                                                                   fragment: Self.fragment)
            names = program.uniforms.keys.sorted()
            program.use()
            LitProgramUniforms.setLight(program, light)
            let frame: LitCameraFrame = LitProgramUniforms.frame(OrbitCamera(), width: 8, height: 8)
            LitProgramUniforms.setCamera(program, mvp: frame.mvp, eye: frame.eye)
            glError = vcglGetError()
        })
        let host: RenderHost = try RenderHost(scene: scene)
        defer { host.destroy() }
        host.view.frame = CGRect(x: 0, y: 0, width: 8, height: 8)
        host.view.layoutIfNeeded()
        XCTAssertTrue(host.renderOneFrame(present: false))
        let expected: [String] = [LitProgramUniforms.keyUniform, LitProgramUniforms.keyIntensityUniform,
                                  LitProgramUniforms.skyUniform, LitProgramUniforms.groundUniform,
                                  LitProgramUniforms.specularPowerUniform, LitProgramUniforms.specularIntensityUniform,
                                  LitProgramUniforms.mvpUniform, LitProgramUniforms.eyeUniform].sorted()
        XCTAssertEqual(names, expected)
        XCTAssertEqual(glError, GLenum(GL_NO_ERROR))
    }

    func testTheLightDeclarationsNameEachUniformOnce() {
        let lines: [Substring] = LitProgramUniforms.lightDeclarations.split(separator: "\n")
        XCTAssertEqual(lines.count, 6)
        XCTAssertTrue(LitProgramUniforms.lightDeclarations.hasSuffix("\n"))
        let names: [String] = [LitProgramUniforms.keyUniform, LitProgramUniforms.keyIntensityUniform,
                               LitProgramUniforms.skyUniform, LitProgramUniforms.groundUniform,
                               LitProgramUniforms.specularPowerUniform, LitProgramUniforms.specularIntensityUniform]
        for (line, name) in zip(lines, names) { XCTAssertTrue(line.hasSuffix(" \(name);"), String(line)) }
    }

    func testTheFrameIsProjectionTimesView() {
        let camera: OrbitCamera = OrbitCamera(target: Vec3(0.5, 0.2, -0.1), distance: 4, yaw: 0.6, pitch: 0.4)
        let frame: LitCameraFrame = LitProgramUniforms.frame(camera, width: 300, height: 200)
        let expected: Mat4 = camera.projection(aspect: 1.5) * camera.view()
        XCTAssertEqual(frame.viewProjection, expected)
        XCTAssertEqual(frame.mvp, expected.floats)
        XCTAssertEqual(frame.mvp.count, 16)
        let eye: Vec3 = camera.eye
        XCTAssertEqual(frame.eye, SIMD3<Float>(Float(eye.x), Float(eye.y), Float(eye.z)))
        XCTAssertEqual(frame, LitProgramUniforms.frame(camera, width: 300, height: 200), "deterministic")
    }
}
