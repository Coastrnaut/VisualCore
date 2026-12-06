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
// R03-G07-06 T-R03G0706-005 (agent B) (research D6, D8 lift L8; specs/r03-g07-06-touch-and-spatial-interaction/
// contracts/interaction.md) adds the code-range cases; the cases above are unchanged:
//   - the name `u_highlightCodeHigh`;
//   - `HighlightUniforms.set(_:strength:codes:)` on a fragment that reads all three uniforms through
//     `vc_highlightCoveredRange`: after an armed write (strength 1, codes 7 … 9) each strength reads back as above
//     with codes 2 … 4 written as 2 and 4; a lower bound −1 reads back −1; the single-code writer leaves
//     `u_highlightCodeHigh` as it was; the single-code program (no `u_highlightCodeHigh`) takes the range writer
//     without a GL error or a warning;
//   - GPU parity of `vc_highlightCoveredRange` on a 4 × 4 × 4 grid in an 8 × 8 target (cell i = 8y + x: strength
//     i / 16 of (−1, 0, 0.6, 2), (low, high) pair (i / 4) mod 4 of ((−1, 5) the whole part, (0.6, 2.4) codes 1 … 2,
//     (2.6, 2.6) code 3, (1.6, 0.4) empty), code i mod 4); every byte equals the CPU twin
//     `SelectionHighlight.covered(strength:low:high:code:)` of the Float-rounded inputs exactly; one
//     `PROBE highlight-range-parity <mismatches>` line.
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

    // MARK: Code range (R03-G07-06 lift L8)

    /// Declares all three highlight uniforms and uses each (through the shared include), so all stay active.
    static let rangeFragment: String = """
    precision highp float;
    #include "vc/highlight.glsl"
    uniform float u_highlight;
    uniform float u_highlightCode;
    uniform float u_highlightCodeHigh;
    in vec2 uv;
    out vec4 c;
    void main() {
        c = vec4(vc_highlightCoveredRange(u_highlight, u_highlightCode, u_highlightCodeHigh, 2), u_highlight,
                 u_highlightCode, u_highlightCodeHigh);
    }
    """

    /// The (low, high) pairs of the range parity grid: the whole part, codes 1 … 2, code 3, an empty range.
    static let gridRanges: [(low: Float, high: Float)] = [(-1, 5), (0.6, 2.4), (2.6, 2.6), (1.6, 0.4)]
    /// The codes of the range parity grid.
    static let gridCodes: [Int] = [0, 1, 2, 3]

    /// The CPU coverage of range grid cell i = 8y + x on the Float-rounded inputs.
    static func expectedRange(_ x: Int, _ y: Int) -> Double {
        let index: Int = y * 8 + x
        let range: (low: Float, high: Float) = gridRanges[(index / 4) % 4]
        return SelectionHighlight<Int>.covered(strength: Double(gridStrengths[index / 16]), low: Double(range.low),
                                               high: Double(range.high), code: gridCodes[index % 4])
    }

    /// The range parity fragment: cell i = 8y + x picks strength i / 16, pair (i / 4) mod 4 and code i mod 4.
    static func rangeParityFragment() -> String {
        """
        precision highp float;
        precision highp int;
        #include "vc/highlight.glsl"
        out vec4 color;
        const float strengths[4] = float[4](\(gridStrengths[0]), \(gridStrengths[1]), \(gridStrengths[2]),
            \(gridStrengths[3]));
        const float lows[4] = float[4](\(gridRanges[0].low), \(gridRanges[1].low), \(gridRanges[2].low),
            \(gridRanges[3].low));
        const float highs[4] = float[4](\(gridRanges[0].high), \(gridRanges[1].high), \(gridRanges[2].high),
            \(gridRanges[3].high));
        const int codes[4] = int[4](\(gridCodes[0]), \(gridCodes[1]), \(gridCodes[2]), \(gridCodes[3]));
        void main() {
            ivec2 cell = ivec2(floor(gl_FragCoord.xy));
            int i = cell.y * 8 + cell.x;
            int pair = (i / 4) % 4;
            float covered = vc_highlightCoveredRange(strengths[i / 16], lows[pair], highs[pair], codes[i % 4]);
            color = vec4(covered, covered > 0.0 ? 1.0 : 0.0, 0.0, 1.0);
        }
        """
    }

    @Test func codeHighNameMatchesTheContract() {
        #expect(HighlightUniforms.codeHigh == "u_highlightCodeHigh")
    }

    @Test func rangeWrittenValuesAreClampedAndOverwriteTheArmedDraw() throws {
        var allActive: Bool = false
        var read: [Float] = []
        var lows: [Float] = []
        var highs: [Float] = []
        var armed: [Float] = []
        var whole: (low: Float, high: Float) = (.nan, .nan)
        var kept: (low: Float, high: Float) = (.nan, .nan)
        try Self.inFrame { (context: RenderContext) in
            let program: ShaderProgram = try context.resources.program(
                vertex: Self.vertex, fragment: Self.rangeFragment, library: ShaderBundle.visualCoreIncludes,
                vertexName: "highlight.vert", fragmentName: "highlight-range-uniforms.frag")
            allActive = program.uniforms[HighlightUniforms.strength] != nil
                && program.uniforms[HighlightUniforms.code] != nil
                && program.uniforms[HighlightUniforms.codeHigh] != nil
            program.use()
            for strength in Self.strengths {
                HighlightUniforms.set(program, strength: 1, codes: 7...9)
                armed.append(Self.readFloat(program, HighlightUniforms.codeHigh))
                HighlightUniforms.set(program, strength: strength, codes: 2...4)
                read.append(Self.readFloat(program, HighlightUniforms.strength))
                lows.append(Self.readFloat(program, HighlightUniforms.code))
                highs.append(Self.readFloat(program, HighlightUniforms.codeHigh))
            }
            HighlightUniforms.set(program, strength: 0.3, codes: HighlightUniforms.wholePart...0)
            whole = (Self.readFloat(program, HighlightUniforms.code),
                     Self.readFloat(program, HighlightUniforms.codeHigh))
            HighlightUniforms.set(program, strength: 0.3, code: 6)
            kept = (Self.readFloat(program, HighlightUniforms.code),
                    Self.readFloat(program, HighlightUniforms.codeHigh))
            context.resources.release(program)
        }
        #expect(allActive, "the fragment keeps all three highlight uniforms active")
        #expect(armed == [Float](repeating: 9, count: Self.strengths.count), "\(armed)")
        #expect(read.count == Self.writtenStrengths.count)
        for (index, value) in read.enumerated() where index < Self.writtenStrengths.count {
            #expect(value == Self.writtenStrengths[index],
                    "strength \(Self.strengths[index]) writes \(Self.writtenStrengths[index]), read \(value)")
        }
        #expect(lows == [Float](repeating: 2, count: Self.strengths.count), "the first code is 2: \(lows)")
        #expect(highs == [Float](repeating: 4, count: Self.strengths.count), "the last code is 4: \(highs)")
        #expect(whole.low == -1 && whole.high == 0, "whole part reads back (-1, 0), read \(whole)")
        #expect(kept.low == 6 && kept.high == 0, "the single-code writer leaves u_highlightCodeHigh, read \(kept)")
    }

    @Test func singleCodeProgramTakesTheRangeWriter() throws {
        var error: GLenum = GLenum(GL_NO_ERROR)
        var warnings: [String] = ["unset"]
        var lacksHigh: Bool = false
        var strength: Float = .nan
        var code: Float = .nan
        try Self.inFrame { (context: RenderContext) in
            let program: ShaderProgram = try context.resources.program(
                vertex: Self.vertex, fragment: Self.highlightFragment, library: ShaderBundle.visualCoreIncludes,
                vertexName: "highlight.vert", fragmentName: "highlight-uniforms.frag")
            lacksHigh = program.uniforms[HighlightUniforms.codeHigh] == nil
            program.use()
            let before: [String] = context.resources.stats.warnings
            Self.drainErrors()
            HighlightUniforms.set(program, strength: 0.5, codes: 1...3)
            error = vcglGetError()
            warnings = context.resources.stats.warnings.filter { !before.contains($0) }
            strength = Self.readFloat(program, HighlightUniforms.strength)
            code = Self.readFloat(program, HighlightUniforms.code)
            context.resources.release(program)
        }
        #expect(lacksHigh, "the single-code program has no u_highlightCodeHigh")
        #expect(error == GLenum(GL_NO_ERROR), "no GL error: 0x\(String(error, radix: 16))")
        #expect(warnings == [], "no warning for the absent uniform")
        #expect(strength == 0.5 && code == 1, "strength and first code written: \(strength), \(code)")
    }

    @Test func coveredRangeMatchesTwinExactly() throws {
        let size: Int = 8
        var host: RenderHost?
        var error: GLenum = GLenum(1)
        var warnings: [String] = ["unset"]
        let pixels: [UInt8] = try DrawHarness.pixels(size: size, keep: &host) { (ctx: RenderContext) in
            let program: ShaderProgram = try ctx.resources.program(
                vertex: FullScreenShaderScene.vertexSource, fragment: Self.rangeParityFragment(),
                library: ShaderBundle.visualCoreIncludes, vertexName: "fullscreen.vert",
                fragmentName: "highlight-range-parity.frag")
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
                let cpu: Double = Self.expectedRange(x, y)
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
        print("HighlightUniformsTests highlight-range-parity: \(mismatches) mismatches; first \(first)")
        // Per covering strength (0.6 and 2): whole part 4 codes + codes 1 … 2 + code 3 + empty 0 = 7.
        #expect(coveredCells == 14, "two strengths cover 7 cells each: \(coveredCells)")
        #expect(mismatches == 0, "\(first)")
        print("PROBE highlight-range-parity \(mismatches)")
    }
}
#endif
