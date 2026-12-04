// SurfaceClueUniformsTests — feature R03-G04-07 T-R03G0407-005 (agent B) (research D2; data-model
// §SurfaceClueUniforms; contracts/guide.md §VisualCoreRendering). iOS simulator tests of the shared clue uniform
// writer on a real ANGLE program (a 16 × 16 field host from FieldTestSupport, one frame per test): a fragment that
// declares and uses the four clue uniforms; a clue (triangle, stripes, cell 0.3) reads back on 1, the raw values and
// 0.3 through glGetUniformfv/glGetUniformiv; a nil shape and a cell of 0, −1, NaN, +∞ or −∞, each written right after
// an active clue, read back 0, 0, 0, 0 (no inheritance); a program without the uniforms raises no GL error and records
// no warning. Explicit types, plain loops, no wall-clock asserts.
#if os(iOS)
import CVisualCoreGL
import Testing
import VisualCoreParameters
@testable import VisualCoreRendering

@Suite(.serialized) @MainActor struct SurfaceClueUniformsTests {
    static let vertex: String = """
    out vec2 uv;
    void main() {
        vec2 p = vec2(float((gl_VertexID << 1) & 2), float(gl_VertexID & 2));
        uv = p;
        gl_Position = vec4(p * 2.0 - 1.0, 0.0, 1.0);
    }
    """

    /// Declares the four clue uniforms and uses each in the output, so the compiler keeps them all active.
    static let clueFragment: String = """
    precision highp float;
    uniform float u_clueOn;
    uniform int u_clueShape;
    uniform int u_cluePattern;
    uniform float u_clueCell;
    in vec2 uv;
    out vec4 c;
    void main() { c = vec4(u_clueOn, float(u_clueShape) / 7.0, float(u_cluePattern) / 3.0, u_clueCell); }
    """

    /// Declares none of the clue uniforms.
    static let plainFragment: String = """
    precision highp float;
    uniform float u_gain;
    in vec2 uv;
    out vec4 c;
    void main() { c = vec4(u_gain, uv, 1.0); }
    """

    /// The four uniforms as read back: on, shape, pattern, cell.
    struct Readback: Equatable, CustomStringConvertible {
        var on: Float
        var shape: Int32
        var pattern: Int32
        var cell: Float
        var description: String { "(\(on), \(shape), \(pattern), \(cell))" }
    }

    static let off: Readback = Readback(on: 0, shape: 0, pattern: 0, cell: 0)

    static func readFloat(_ program: ShaderProgram, _ uniform: String) -> Float {
        var value: Float = .nan
        let location: GLint = program.uniforms[uniform]?.location ?? -1
        vcglGetUniformfv(program.name, location, &value)
        return value
    }

    static func readInt(_ program: ShaderProgram, _ uniform: String) -> Int32 {
        var value: GLint = -1
        let location: GLint = program.uniforms[uniform]?.location ?? -1
        vcglGetUniformiv(program.name, location, &value)
        return value
    }

    static func read(_ program: ShaderProgram) -> Readback {
        Readback(on: readFloat(program, SurfaceClueUniforms.on),
                 shape: readInt(program, SurfaceClueUniforms.shape),
                 pattern: readInt(program, SurfaceClueUniforms.pattern),
                 cell: readFloat(program, SurfaceClueUniforms.cell))
    }

    /// Clears pending GL errors (bounded: GL keeps at most one flag per error kind).
    static func drainErrors() {
        var drained: Int = 0
        while vcglGetError() != GLenum(GL_NO_ERROR) && drained < 16 { drained += 1 }
    }

    /// Runs `body` in one frame of a fresh field host with the context current, then destroys the host.
    static func inFrame(_ body: @escaping (RenderContext) throws -> Void) throws {
        let scene: ClosureScene = ClosureScene()
        let host: RenderHost = try makeFieldHost(scene)
        defer { host.destroy() }
        var failure: Error?
        scene.body = { (context: RenderContext) in
            do { try body(context) } catch { failure = error }
        }
        #expect(host.renderOneFrame(present: false), "the frame rendered")
        scene.body = nil
        if let failure { throw failure }
    }

    @Test func namesMatchTheGameShaders() {
        #expect(SurfaceClueUniforms.on == "u_clueOn")
        #expect(SurfaceClueUniforms.shape == "u_clueShape")
        #expect(SurfaceClueUniforms.pattern == "u_cluePattern")
        #expect(SurfaceClueUniforms.cell == "u_clueCell")
    }

    @Test func activeClueWritesOnShapePatternAndCell() throws {
        var allActive: Bool = false
        var written: Readback = Self.off
        var stars: Readback = Self.off
        try Self.inFrame { (context: RenderContext) in
            let program: ShaderProgram = try context.resources.program(vertex: Self.vertex,
                                                                       fragment: Self.clueFragment)
            let names: [String] = [SurfaceClueUniforms.on, SurfaceClueUniforms.shape,
                                   SurfaceClueUniforms.pattern, SurfaceClueUniforms.cell]
            allActive = true
            for name in names where program.uniforms[name] == nil { allActive = false }
            program.use()
            SurfaceClueUniforms.write(program, shape: .triangle, pattern: .stripes, cell: 0.3)
            written = Self.read(program)
            SurfaceClueUniforms.write(program, shape: .star, pattern: .crosshatch, cell: 2.5)
            stars = Self.read(program)
            context.resources.release(program)
        }
        #expect(allActive, "the fragment keeps all four clue uniforms active")
        let expected: Readback = Readback(on: 1, shape: Int32(ClueShape.triangle.rawValue),
                                          pattern: Int32(CluePattern.stripes.rawValue), cell: Float(0.3))
        #expect(written == expected, "\(written)")
        let expectedStars: Readback = Readback(on: 1, shape: Int32(ClueShape.star.rawValue),
                                               pattern: Int32(CluePattern.crosshatch.rawValue), cell: 2.5)
        #expect(stars == expectedStars, "\(stars)")
    }

    @Test func noShapeOrABadCellWritesZerosAfterAnActiveClue() throws {
        let badCells: [Double] = [0, -1, Double.nan, Double.infinity, -Double.infinity]
        var nilShape: Readback = Self.unread
        var badResults: [Readback] = []
        try Self.inFrame { (context: RenderContext) in
            let program: ShaderProgram = try context.resources.program(vertex: Self.vertex,
                                                                       fragment: Self.clueFragment)
            program.use()
            SurfaceClueUniforms.write(program, shape: .triangle, pattern: .stripes, cell: 0.3)
            SurfaceClueUniforms.write(program, shape: nil, pattern: .dots, cell: 0.3)
            nilShape = Self.read(program)
            for bad in badCells {
                SurfaceClueUniforms.write(program, shape: .hexagon, pattern: .dots, cell: 0.3)
                SurfaceClueUniforms.write(program, shape: .hexagon, pattern: .dots, cell: bad)
                badResults.append(Self.read(program))
            }
            context.resources.release(program)
        }
        #expect(nilShape == Self.off, "a nil shape writes 0, 0, 0, 0: \(nilShape)")
        #expect(badResults.count == badCells.count)
        for (index, result) in badResults.enumerated() {
            #expect(result == Self.off, "cell \(badCells[index]) writes 0, 0, 0, 0: \(result)")
        }
    }

    @Test func programWithoutTheUniformsIsUnaffected() throws {
        var error: GLenum = GLenum(GL_NO_ERROR)
        var warnings: [String] = ["unset"]
        var gain: Float = .nan
        var declaresNone: Bool = false
        try Self.inFrame { (context: RenderContext) in
            let program: ShaderProgram = try context.resources.program(vertex: Self.vertex,
                                                                       fragment: Self.plainFragment)
            declaresNone = program.uniforms[SurfaceClueUniforms.on] == nil
                && program.uniforms[SurfaceClueUniforms.shape] == nil
                && program.uniforms[SurfaceClueUniforms.pattern] == nil
                && program.uniforms[SurfaceClueUniforms.cell] == nil
            program.use()
            program.set("u_gain", Float(0.75))
            let before: [String] = context.resources.stats.warnings
            Self.drainErrors()
            SurfaceClueUniforms.write(program, shape: .square, pattern: .solid, cell: 0.3)
            SurfaceClueUniforms.write(program, shape: nil, pattern: .solid, cell: 0)
            error = vcglGetError()
            warnings = context.resources.stats.warnings.filter { !before.contains($0) }
            gain = Self.readFloat(program, "u_gain")
            context.resources.release(program)
        }
        #expect(declaresNone, "the plain program has no clue uniform")
        #expect(error == GLenum(GL_NO_ERROR), "no GL error: 0x\(String(error, radix: 16))")
        #expect(warnings == [], "no warning for the absent uniforms")
        #expect(gain == 0.75, "the program's own uniform is untouched")
    }

    /// A non-zero start value, so a read that failed to happen cannot pass as zeros.
    static let unread: Readback = Readback(on: -1, shape: -1, pattern: -1, cell: -1)
}
#endif
