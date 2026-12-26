// ShaderProgramVectorArrayTests — feature R03-G16-05 (rule 13 lift: Color Vaults' game-local `setVectors`).
// `ShaderProgram.setIfPresent(_:vec2Floats:)` and `setIfPresent(_:vec4Floats:)` on the simulator, through the real
// OpenGL ES → ANGLE → Metal path (`DrawHarness`, a black 16 × 16 target, `Mesh.screenQuad` drawn by
// `ShaderMeshRenderer`). A fragment reads one component of a later element of each array, so the element order of
// the flat (x, y[, z, w]) layout shows in the pixels: (0.25, 0.5, 0.75, 1) reads back (64, 128, 191, 255) ± 1 at
// every pixel. Longer input is clamped to the active size; a mistyped, absent, too short or empty write is skipped
// without a GL error or a warning and leaves the earlier values in place. Explicit types, plain loops.
import CVisualCoreGL
import VisualCoreScenes
import XCTest
@testable import VisualCoreRendering

/// The shared vec2 and vec4 float-array uniform writers of `ShaderProgram`.
@MainActor
final class ShaderProgramVectorArrayTests: XCTestCase {
    /// The side of the square target in pixels.
    static let size: Int = 16

    /// A fragment whose RGBA is (u_quad[1].y, u_quad[0].w, u_pair[2].x, u_pair[1].y).
    static let fragment: String = """
    precision highp float;
    uniform vec4 u_quad[2];
    uniform vec2 u_pair[3];
    out vec4 color;
    void main() { color = vec4(u_quad[1].y, u_quad[0].w, u_pair[2].x, u_pair[1].y); }
    """

    /// u_quad as flat floats: element 0 = (0, 0, 0, 0.5), element 1 = (0, 0.25, 0, 0).
    static let quads: [Float] = [0, 0, 0, 0.5, 0, 0.25, 0, 0]
    /// u_pair as flat floats: (0, 0), (0, 1), (0.75, 0), one element past the size and a trailing odd float.
    static let pairs: [Float] = [0, 0, 0, 1, 0.75, 0, 0.9, 0.9, 0.9]
    /// The expected bytes round(v · 255) of (0.25, 0.5, 0.75, 1).
    static let bytes: SIMD4<Int> = SIMD4<Int>(64, 128, 191, 255)

    /// Draws the screen quad with `write` run on the bound program; returns the pixels, the GL error after the draw,
    /// the warnings and the active (type, size) of both arrays.
    private func draw(_ write: @escaping (ShaderProgram) -> Void) throws
        -> (pixels: [UInt8], error: GLenum, warnings: [String], quad: ShaderProgram.Uniform?,
            pair: ShaderProgram.Uniform?) {
        var host: RenderHost?
        var error: GLenum = GLenum(1)
        var warnings: [String] = ["unset"]
        var quad: ShaderProgram.Uniform?
        var pair: ShaderProgram.Uniform?
        let pixels: [UInt8] = try DrawHarness.pixels(size: Self.size, keep: &host) { (ctx: RenderContext) in
            let renderer: ShaderMeshRenderer = try ShaderMeshRenderer(
                mesh: Mesh.screenQuad, vertex: RadialBackdropFrame.vertexSource, fragment: Self.fragment,
                registry: ctx.resources, vertexName: "backdrop-vertex", fragmentName: "vector-arrays")
            try renderer.draw { (program: ShaderProgram) in
                quad = program.uniforms["u_quad"]
                pair = program.uniforms["u_pair"]
                write(program)
            }
            error = vcglGetError()
            warnings = ctx.resources.stats.warnings
            renderer.release()
        }
        if let host { host.destroy() }
        return (pixels, error, warnings, quad, pair)
    }

    /// The largest byte difference of every pixel from `bytes`.
    private func worst(_ pixels: [UInt8]) -> Int {
        var worst: Int = 0
        for y in 0..<Self.size {
            for x in 0..<Self.size {
                let p: SIMD4<Int> = DrawHarness.px(pixels, Self.size, x, y)
                for c in 0..<4 { worst = max(worst, abs(p[c] - Self.bytes[c])) }
            }
        }
        return worst
    }

    func testVec2AndVec4ArraysReachEveryPixelInElementOrder() throws {
        let result = try draw { (program: ShaderProgram) in
            program.setIfPresent("u_quad", vec4Floats: Self.quads)
            program.setIfPresent("u_pair", vec2Floats: Self.pairs)
        }
        XCTAssertEqual(result.quad?.type, GLenum(GL_FLOAT_VEC4), "u_quad is active under its name without [0]")
        XCTAssertEqual(result.pair?.type, GLenum(GL_FLOAT_VEC2), "u_pair is active under its name without [0]")
        print("PROBE vector-arrays u_quad size \(result.quad?.size ?? -1) u_pair size \(result.pair?.size ?? -1)")
        XCTAssertEqual(result.error, GLenum(GL_NO_ERROR), "the longer pair input is clamped to the active size")
        XCTAssertEqual(result.warnings, [], "no warning")
        XCTAssertEqual(result.pixels.count, Self.size * Self.size * 4)
        guard result.pixels.count == Self.size * Self.size * 4 else { return }
        XCTAssertLessThanOrEqual(worst(result.pixels), 1, "largest byte error")
    }

    func testMistypedAbsentShortAndEmptyWritesAreSkipped() throws {
        let result = try draw { (program: ShaderProgram) in
            program.setIfPresent("u_quad", vec4Floats: Self.quads)
            program.setIfPresent("u_pair", vec2Floats: Self.pairs)
            program.setIfPresent("u_quad", vec2Floats: [1, 1, 1, 1, 1, 1, 1, 1])
            program.setIfPresent("u_pair", vec4Floats: [1, 1, 1, 1, 1, 1, 1, 1])
            program.setIfPresent("u_quad", vec4Floats: [1, 1, 1])
            program.setIfPresent("u_pair", vec2Floats: [1])
            program.setIfPresent("u_absent", vec4Floats: [1, 1, 1, 1])
            program.setIfPresent("u_absent", vec2Floats: [1, 1])
            program.setIfPresent("u_quad", vec4Floats: [])
            program.setIfPresent("u_pair", vec2Floats: [])
        }
        XCTAssertEqual(result.error, GLenum(GL_NO_ERROR))
        XCTAssertEqual(result.warnings, [], "skipped without a warning")
        XCTAssertEqual(result.pixels.count, Self.size * Self.size * 4)
        guard result.pixels.count == Self.size * Self.size * 4 else { return }
        XCTAssertLessThanOrEqual(worst(result.pixels), 1, "the skipped writes leave the earlier values in place")
    }
}
