// LitPieceSceneTests — feature R04-F05 T-R04F05-005 (agent D) (FR-R04F05-012; contract
// specs/r04-f05-shader-variant-compilation-and-emis/contracts/shaders.md §Lift for the tests). iOS simulator tests of
// the shared scene of vertex-stage and still tests, off screen at 64 × 64:
//   - two cubes of two classes through the lit vertex stage and `LitPieceScene.whiteFragment` light pixels on both
//     sides of the picture, the uniforms closure sees each piece with its class, `gpuParts` is 2, then 0 after the
//     teardown, and no GPU object leaks;
//   - a class whose fragment does not compile makes `render` throw, and the part built before it is released.
// Explicit types, plain loops, no clock.
#if os(iOS)
import Testing
import VisualCoreMath
import VisualCoreScenes
@testable import VisualCoreRendering

@Suite("LitPieceSceneTests", .serialized) @MainActor
struct LitPieceSceneTests {
    /// The picture's edge in pixels.
    static let size: Int = 64
    /// A fragment that names something undeclared, so the compiler refuses it.
    static let brokenFragment: String = """
    precision highp float;
    out vec4 color;
    void main() { color = vec4(undeclaredTone); }

    """

    /// The lit vertex stage with the white fragment; class 1 gets `second` instead.
    static func program(_ programClass: Int, second: String) -> LitProgramSource {
        LitProgramSource(vertex: LitProgramUniforms.vertex,
                         fragment: programClass == 1 ? second : LitPieceScene.whiteFragment,
                         vertexName: "piece-test.vert", fragmentName: "piece-test-\(programClass).frag")
    }

    /// A unit cube moved to x = −1.2 (key 0, class 0) and one at x = 1.2 (key 1, class 1).
    static func pieces() -> [LitPart<Int>] {
        var out: [LitPart<Int>] = []
        for index in 0..<2 {
            var cube: Mesh = Mesh.cube()
            let x: Double = index == 0 ? -1.2 : 1.2
            for i in 0..<cube.positions.count { cube.positions[i] = cube.positions[i] + Vec3(x, 0, 0) }
            out.append(LitPart<Int>(key: index, mesh: cube, programClass: index))
        }
        return out
    }

    @Test func piecesAreDrawnAndReleased() throws {
        var calls: [String] = []
        let scene: LitPieceScene = LitPieceScene(
            label: "piece-test", camera: OrbitCamera(target: Vec3(0, 0, 0), distance: 5), order: [0, 1],
            programs: { (programClass: Int) -> LitProgramSource in
                Self.program(programClass, second: LitPieceScene.whiteFragment)
            },
            uniforms: { (key: Int, programClass: Int, _: ShaderProgram) in calls.append("\(key):\(programClass)") })
        scene.show(Self.pieces())
        #expect(scene.gpuParts == 0, "nothing is built before the first frame")
        let host: RenderHost = try RenderHost(scene: scene)
        let image: StillImage = try host.renderOffscreen(width: Self.size, height: Self.size, time: 0)
        #expect(scene.gpuParts == 2)
        #expect(calls == ["0:0", "1:1"], "\(calls)")
        var left: Int = 0
        var right: Int = 0
        for y in 0..<Self.size {
            for x in 0..<Self.size {
                let pixel: SIMD4<UInt8> = image.pixel(x: x, y: y)
                guard pixel.x == 255, pixel.y == 255, pixel.z == 255 else {
                    #expect(pixel.x == 0 && pixel.y == 0 && pixel.z == 0, "black around the pieces: \(pixel)")
                    continue
                }
                if x < Self.size / 2 { left += 1 } else { right += 1 }
            }
        }
        #expect(left > 20, "the first piece is drawn: \(left) pixels")
        #expect(right > 20, "the second piece is drawn: \(right) pixels")

        // A turned camera moves the picture without a build.
        scene.camera.yaw = 1
        let turned: StillImage = try host.renderOffscreen(width: Self.size, height: Self.size, time: 0)
        #expect(turned != image, "the camera of the next frame is used")
        #expect(scene.gpuParts == 2)

        host.destroy()
        #expect(scene.gpuParts == 0, "teardown released the parts")
        #expect(host.resources.stats.leaked == 0, "leaked GPU objects")
    }

    @Test func failedBuildIsThrownAndLeavesNoPart() throws {
        let scene: LitPieceScene = LitPieceScene(
            label: "piece-broken", camera: OrbitCamera(target: Vec3(0, 0, 0), distance: 5), order: [0, 1],
            programs: { (programClass: Int) -> LitProgramSource in
                Self.program(programClass, second: Self.brokenFragment)
            },
            uniforms: { (_: Int, _: Int, _: ShaderProgram) in })
        let host: RenderHost = try RenderHost(scene: scene)
        let baseline: Int = host.resources.stats.liveTotal
        scene.show(Self.pieces())
        var message: String?
        do {
            _ = try host.renderOffscreen(width: Self.size, height: Self.size, time: 0)
        } catch {
            message = "\(error)"
        }
        #expect(message?.contains("undeclaredTone") == true, "render throws the compile error: \(message ?? "nil")")
        #expect(scene.gpuParts == 0, "the part of class 0 built before the failure is released")
        #expect(host.resources.stats.liveTotal == baseline, "no GPU object survives the failure")

        scene.show([Self.pieces()[0]])
        let image: StillImage = try host.renderOffscreen(width: Self.size, height: Self.size, time: 0)
        #expect(StillProbe.litPixels(image) > 20, "a good piece draws after the failure")
        #expect(scene.gpuParts == 1)
        host.destroy()
        #expect(scene.gpuParts == 0)
        #expect(host.resources.stats.leaked == 0, "leaked GPU objects")
    }
}
#endif
