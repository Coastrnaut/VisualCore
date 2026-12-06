// HighlightUniformsTests — feature R03-G06-06 T-R03G0606-007 (agent C) (research D6, D8 lift L8;
// contracts/interaction.md §VisualCoreRendering). iOS simulator tests of the shared selection highlight uniforms and
// of vc/highlight.glsl on the real OpenGL ES → ANGLE → Metal path:
//   - the names `u_highlight` and `u_highlightCode` (Color Alchemy Spires' own) and `wholePart` −1;
//   - `HighlightUniforms.set` on a fragment that reads both uniforms through `vc_highlightCovered` (a 16 × 16 field
//     host from FieldTestSupport, one frame): after an armed write (strength 1, code 5) each strength −1, 0, 0.3, 1, 2
//     and NaN reads back 0, 0, Float(0.3), 1, 1 and 0 with the default code −1 (glGetUniformfv); code 3 reads back 3;
//   - a program without the uniforms raises no GL error and records no warning;
//   - GPU parity: a 4 × 4 target (`DrawHarness`, one cell per pixel), column x the strength (−1, 0, 0.6, 2), row y the
//     (want, code) pair ((−1, 0), (−0.25, 3), (−0.25, 0), (2.6, 3): whole part; a negative want that rounds to 0,
//     so a miss of code 3 and a match of code 0, not the whole part; a rounded match). The fragment writes
//     vc_highlightCovered into red and its sign into green; every byte equals
//     round(SelectionHighlight.covered(strength:want:code:) × 255) of the same Float-rounded inputs exactly
//     (strengths chosen so no value sits on a byte half). No GL error, no warning, no leaked GPU object; the
//     parity test prints one `PROBE highlight-parity <mismatches>` line.
// Explicit types, plain loops, no wall-clock asserts.
#if os(iOS)
import CVisualCoreGL
import Testing
import VisualCoreScenes
@testable import VisualCoreRendering

@Suite(.serialized) @MainActor struct HighlightUniformsTests {
    static let vertex: String = """
    out vec2 uv;
    void main() {
        vec2 p = vec2(float((gl_VertexID << 1) & 2), float(gl_VertexID & 2));
        uv = p;
        gl_Position = vec4(p * 2.0 - 1.0, 0.0, 1.0);
    }
    """

    /// Declares both highlight uniforms and uses each (through the shared include), so the compiler keeps them active.
    static let highlightFragment: String = """
    precision highp float;
    #include "vc/highlight.glsl"
    uniform float u_highlight;
    uniform float u_highlightCode;
    in vec2 uv;
    out vec4 c;
    void main() {
        c = vec4(vc_highlightCovered(u_highlight, u_highlightCode, 2), u_highlight, u_highlightCode, 1.0);
    }
    """

    /// Declares neither highlight uniform.
    static let plainFragment: String = """
    precision highp float;
    uniform float u_gain;
    in vec2 uv;
    out vec4 c;
    void main() { c = vec4(u_gain, uv, 1.0); }
    """

    /// The strengths of the written-values test and the `u_highlight` each must read back.
    static let strengths: [Double] = [-1, 0, 0.3, 1, 2, Double.nan]
    static let writtenStrengths: [Float] = [0, 0, Float(0.3), 1, 1, 0]

    /// The strengths of the parity grid's columns (0.6 · 255 = 153 exactly; no value on a byte half).
    static let gridStrengths: [Float] = [-1, 0, 0.6, 2]
    /// The (want, code) pairs of the parity grid's rows.
    static let gridWants: [(want: Float, code: Int)] = [(-1, 0), (-0.25, 3), (-0.25, 0), (2.6, 3)]

    static func readFloat(_ program: ShaderProgram, _ uniform: String) -> Float {
        var value: Float = .nan
        let location: GLint = program.uniforms[uniform]?.location ?? -1
        vcglGetUniformfv(program.name, location, &value)
        return value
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

    /// The CPU coverage of grid cell (x, y) on the Float-rounded inputs.
    static func expected(_ x: Int, _ y: Int) -> Double {
        let row: (want: Float, code: Int) = gridWants[y]
        return SelectionHighlight<Int>.covered(strength: Double(gridStrengths[x]), want: Double(row.want),
                                               code: row.code)
    }

    /// The parity fragment: column x picks the strength, row y the (want, code) pair, by the tables above.
    static func parityFragment() -> String {
        """
        precision highp float;
        precision highp int;
        #include "vc/highlight.glsl"
        out vec4 color;
        void main() {
            ivec2 cell = ivec2(floor(gl_FragCoord.xy));
            float s = cell.x == 0 ? \(gridStrengths[0]) : (cell.x == 1 ? \(gridStrengths[1])
                : (cell.x == 2 ? \(gridStrengths[2]) : \(gridStrengths[3])));
            float want = cell.y == 0 ? \(gridWants[0].want) : (cell.y == 1 ? \(gridWants[1].want)
                : (cell.y == 2 ? \(gridWants[2].want) : \(gridWants[3].want)));
            int code = cell.y == 0 ? \(gridWants[0].code) : (cell.y == 1 ? \(gridWants[1].code)
                : (cell.y == 2 ? \(gridWants[2].code) : \(gridWants[3].code)));
            float covered = vc_highlightCovered(s, want, code);
            color = vec4(covered, covered > 0.0 ? 1.0 : 0.0, 0.0, 1.0);
        }
        """
    }

    @Test func namesMatchTheGameShaders() {
        #expect(HighlightUniforms.strength == "u_highlight")
        #expect(HighlightUniforms.code == "u_highlightCode")
        #expect(HighlightUniforms.wholePart == -1)
    }

    @Test func highlightIncludeIsBundled() {
        #expect(ShaderBundle.visualCoreIncludes.contains("vc/highlight.glsl"))
    }

    @Test func writtenValuesAreClampedAndOverwriteTheArmedDraw() throws {
        var allActive: Bool = false
        var read: [Float] = []
        var codes: [Float] = []
        var armed: [Float] = []
        var coded: Float = .nan
        try Self.inFrame { (context: RenderContext) in
            let program: ShaderProgram = try context.resources.program(
                vertex: Self.vertex, fragment: Self.highlightFragment, library: ShaderBundle.visualCoreIncludes,
                vertexName: "highlight.vert", fragmentName: "highlight-uniforms.frag")
            allActive = program.uniforms[HighlightUniforms.strength] != nil
                && program.uniforms[HighlightUniforms.code] != nil
            program.use()
            for strength in Self.strengths {
                HighlightUniforms.set(program, strength: 1, code: 5)
                armed.append(Self.readFloat(program, HighlightUniforms.code))
                HighlightUniforms.set(program, strength: strength)
                read.append(Self.readFloat(program, HighlightUniforms.strength))
                codes.append(Self.readFloat(program, HighlightUniforms.code))
            }
            HighlightUniforms.set(program, strength: 0.3, code: 3)
            coded = Self.readFloat(program, HighlightUniforms.code)
            context.resources.release(program)
        }
        #expect(allActive, "the fragment keeps both highlight uniforms active")
        #expect(armed == [Float](repeating: 5, count: Self.strengths.count), "\(armed)")
        #expect(read.count == Self.writtenStrengths.count)
        for (index, value) in read.enumerated() where index < Self.writtenStrengths.count {
            #expect(value == Self.writtenStrengths[index],
                    "strength \(Self.strengths[index]) writes \(Self.writtenStrengths[index]), read \(value)")
        }
        #expect(codes == [Float](repeating: -1, count: Self.strengths.count), "the default code is -1: \(codes)")
        #expect(coded == 3, "code 3 reads back 3, read \(coded)")
    }

    @Test func programWithoutTheUniformsIsUnaffected() throws {
        var error: GLenum = GLenum(GL_NO_ERROR)
        var warnings: [String] = ["unset"]
        var gain: Float = .nan
        var declaresNone: Bool = false
        try Self.inFrame { (context: RenderContext) in
            let program: ShaderProgram = try context.resources.program(vertex: Self.vertex,
                                                                       fragment: Self.plainFragment)
            declaresNone = program.uniforms[HighlightUniforms.strength] == nil
                && program.uniforms[HighlightUniforms.code] == nil
            program.use()
            program.set("u_gain", Float(0.75))
            let before: [String] = context.resources.stats.warnings
            Self.drainErrors()
            HighlightUniforms.set(program, strength: 0.5, code: 2)
            HighlightUniforms.set(program, strength: 0)
            error = vcglGetError()
            warnings = context.resources.stats.warnings.filter { !before.contains($0) }
            gain = Self.readFloat(program, "u_gain")
            context.resources.release(program)
        }
        #expect(declaresNone, "the plain program has no highlight uniform")
        #expect(error == GLenum(GL_NO_ERROR), "no GL error: 0x\(String(error, radix: 16))")
        #expect(warnings == [], "no warning for the absent uniforms")
        #expect(gain == 0.75, "the program's own uniform is untouched")
    }

    @Test func coveredMatchesTwinExactly() throws {
        let size: Int = 4
        var host: RenderHost?
        var error: GLenum = GLenum(1)
        var warnings: [String] = ["unset"]
        let pixels: [UInt8] = try DrawHarness.pixels(size: size, keep: &host) { (ctx: RenderContext) in
            let program: ShaderProgram = try ctx.resources.program(
                vertex: FullScreenShaderScene.vertexSource, fragment: Self.parityFragment(),
                library: ShaderBundle.visualCoreIncludes, vertexName: "fullscreen.vert",
                fragmentName: "highlight-parity.frag")
            program.use()
            vcglDrawArrays(GLenum(GL_TRIANGLES), 0, 3)
            error = vcglGetError()
            warnings = ctx.resources.stats.warnings
            ctx.resources.release(program)
        }
        var leaked: Int = -1
        if let host {
            host.destroy()
            leaked = host.resources.stats.leaked
        }
        #expect(error == GLenum(GL_NO_ERROR))
        #expect(warnings == [], "no warning")
        #expect(leaked == 0, "no leaked GPU object")
        #expect(pixels.count == size * size * 4)
        guard pixels.count == size * size * 4 else { return }
        var mismatches: Int = 0
        var first: String = "none"
        var coveredCells: Int = 0
        for y in 0..<size {
            for x in 0..<size {
                let p: SIMD4<Int> = DrawHarness.px(pixels, size, x, y)
                let cpu: Double = Self.expected(x, y)
                let red: Int = Int((cpu * 255).rounded())
                let green: Int = cpu > 0 ? 255 : 0
                if cpu > 0 { coveredCells += 1 }
                if p[0] != red || p[1] != green {
                    mismatches += 1
                    if first == "none" {
                        first = "cell (\(x), \(y)): GPU (\(p[0]), \(p[1])), CPU (\(red), \(green))"
                    }
                }
            }
        }
        print("HighlightUniformsTests highlight-parity: \(mismatches) mismatches; first \(first)")
        #expect(coveredCells == 6, "two strengths cover rows 0, 2 and 3: \(coveredCells)")
        #expect(mismatches == 0, "\(first)")
        print("PROBE highlight-parity \(mismatches)")
    }
}
#endif
