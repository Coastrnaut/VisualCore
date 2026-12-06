// RadialBackdropFrameVertexTests — feature R03-G06-05 T-R03G0605-037/038 (convergence round 2).
// RadialBackdropFrame.vertexSource declares `a_position` at location 0, passes its xy through as `gl_Position` and ends
// with "}\n\n". On the simulator, through the real OpenGL ES → ANGLE → Metal path (`DrawHarness`, a black 16 × 16
// target), the stage compiles with a fragment that writes `u_vals[0 … 3]`; `Mesh.screenQuad` drawn through
// `ShaderMeshRenderer` after `setIfPresent(_:floats:)` with (0.25, 0.5, 0.75, 1) reads back (64, 128, 191, 255) ± 1
// at every pixel; an absent name and an empty array are skipped without a GL error or a warning. Explicit types,
// plain loops.
import Testing
@testable import VisualCoreRendering
#if os(iOS)
import CVisualCoreGL
import VisualCoreScenes
#endif

/// The shared backdrop vertex stage and the float-array uniform writer.
@Suite struct RadialBackdropFrameVertexTests {
    @Test func vertexSourceDeclaresThePositionAndPassesItThrough() {
        let source: String = RadialBackdropFrame.vertexSource
        #expect(source.contains("layout(location = 0) in vec3 a_position;"))
        #expect(source.contains("gl_Position = vec4(a_position.xy, 0.0, 1.0);"))
        #expect(source.hasSuffix("}\n"))
    }
}

#if os(iOS)
/// `RadialBackdropFrame.vertexSource` on the GPU with `ShaderProgram.setIfPresent(_:floats:)`.
@Suite(.serialized) @MainActor struct RadialBackdropFrameGPUTests {
    /// The side of the square target in pixels.
    static let size: Int = 16

    /// A fragment that writes the four elements of the float array `u_vals` as RGBA.
    static let fragment: String = """
    precision highp float;
    uniform float u_vals[4];
    out vec4 color;
    void main() { color = vec4(u_vals[0], u_vals[1], u_vals[2], u_vals[3]); }
    """

    /// The values written.
    static let values: [Float] = [0.25, 0.5, 0.75, 1]
    /// Their expected bytes round(v · 255).
    static let bytes: SIMD4<Int> = SIMD4<Int>(64, 128, 191, 255)

    @Test func floatArrayUniformReachesEveryPixelOfTheScreenQuad() throws {
        var host: RenderHost?
        var error: GLenum = GLenum(1)
        var active: Bool = false
        var warnings: [String] = ["unset"]
        let pixels: [UInt8] = try DrawHarness.pixels(size: Self.size, keep: &host) { (ctx: RenderContext) in
            let renderer: ShaderMeshRenderer = try ShaderMeshRenderer(
                mesh: Mesh.screenQuad, vertex: RadialBackdropFrame.vertexSource, fragment: Self.fragment,
                registry: ctx.resources, vertexName: "backdrop-vertex", fragmentName: "float-array")
            try renderer.draw { (program: ShaderProgram) in
                active = program.uniforms["u_vals"] != nil
                program.setIfPresent("u_vals", floats: Self.values)
            }
            error = vcglGetError()
            warnings = ctx.resources.stats.warnings
            renderer.release()
        }
        #expect(active, "u_vals is an active uniform under its name without [0]")
        #expect(error == GLenum(GL_NO_ERROR))
        #expect(warnings == [], "no warning")
        #expect(pixels.count == Self.size * Self.size * 4)
        guard pixels.count == Self.size * Self.size * 4 else { return }
        var worst: Int = 0
        for y in 0..<Self.size {
            for x in 0..<Self.size {
                let p: SIMD4<Int> = DrawHarness.px(pixels, Self.size, x, y)
                for c in 0..<4 { worst = max(worst, abs(p[c] - Self.bytes[c])) }
            }
        }
        #expect(worst <= 1, "largest byte error \(worst)")
        if let host { host.destroy() }
    }

    @Test func absentNameAndEmptyArrayAreSkipped() throws {
        var host: RenderHost?
        var error: GLenum = GLenum(1)
        var warnings: [String] = ["unset"]
        let pixels: [UInt8] = try DrawHarness.pixels(size: Self.size, keep: &host) { (ctx: RenderContext) in
            let renderer: ShaderMeshRenderer = try ShaderMeshRenderer(
                mesh: Mesh.screenQuad, vertex: RadialBackdropFrame.vertexSource, fragment: Self.fragment,
                registry: ctx.resources, vertexName: "backdrop-vertex", fragmentName: "float-array")
            try renderer.draw { (program: ShaderProgram) in
                program.setIfPresent("u_vals", floats: Self.values)
                program.setIfPresent("u_absent", floats: [0.5, 0.5])
                program.setIfPresent("u_vals", floats: [])
            }
            error = vcglGetError()
            warnings = ctx.resources.stats.warnings
            renderer.release()
        }
        #expect(error == GLenum(GL_NO_ERROR))
        #expect(warnings == [], "skipped without a warning")
        #expect(pixels.count == Self.size * Self.size * 4)
        guard pixels.count >= 4 else { return }
        // The skipped calls leave the earlier values in place.
        let centre: SIMD4<Int> = DrawHarness.px(pixels, Self.size, Self.size / 2, Self.size / 2)
        for c in 0..<4 {
            #expect(abs(centre[c] - Self.bytes[c]) <= 1, "channel \(c)")
        }
        if let host { host.destroy() }
    }
}
#endif
