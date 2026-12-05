// HueClueUniformsTests — feature R03-G05-07 T-R03G0507-003 (agent A) (research D2; contracts/guide.md
// §VisualCoreRendering). iOS simulator tests of the shared hue clue uniform writer on a real ANGLE program (a 16 × 16
// field host from FieldTestSupport, one frame per test): a fragment that declares and uses the six hue clue uniforms;
// `on` with cell 0.09, antialias 0.08, darkening 0.45 and no root reads back 1, 0.09, 0.08, 0.45, −1, −1 through
// glGetUniformfv/glGetUniformiv; a root clue reads back its shape and pattern raw values; `on` false reads back 0 plus
// the given values; a cell of 0, −1, NaN, +∞ or −∞ reads back the switch 0 (fail closed); a program without the
// uniforms raises no GL error and records no warning. Explicit types, plain loops, no wall-clock asserts.
#if os(iOS)
import CVisualCoreGL
import Testing
import VisualCoreMath
import VisualCoreParameters
@testable import VisualCoreRendering

@Suite(.serialized) @MainActor struct HueClueUniformsTests {
    static let vertex: String = """
    out vec2 uv;
    void main() {
        vec2 p = vec2(float((gl_VertexID << 1) & 2), float(gl_VertexID & 2));
        uv = p;
        gl_Position = vec4(p * 2.0 - 1.0, 0.0, 1.0);
    }
    """

    /// Declares the six hue clue uniforms and uses each in the output, so the compiler keeps them all active.
    static let clueFragment: String = """
    precision highp float;
    uniform float u_clues;
    uniform float u_clueCell;
    uniform float u_clueAA;
    uniform float u_clueDark;
    uniform int u_clueShape;
    uniform int u_cluePattern;
    in vec2 uv;
    out vec4 c;
    void main() {
        c = vec4(u_clues + u_clueCell, u_clueAA, u_clueDark, float(u_clueShape) / 7.0 + float(u_cluePattern) / 3.0);
    }
    """

    /// Declares none of the hue clue uniforms.
    static let plainFragment: String = """
    precision highp float;
    uniform float u_gain;
    in vec2 uv;
    out vec4 c;
    void main() { c = vec4(u_gain, uv, 1.0); }
    """

    /// The six uniforms as read back: on, cell, antialias, darkening, shape, pattern.
    struct Readback: Equatable, CustomStringConvertible {
        var on: Float
        var cell: Float
        var antialias: Float
        var darkening: Float
        var shape: Int32
        var pattern: Int32
        var description: String { "(\(on), \(cell), \(antialias), \(darkening), \(shape), \(pattern))" }
    }

    /// A non-zero start value, so a read that failed to happen cannot pass.
    static let unread: Readback = Readback(on: -7, cell: -7, antialias: -7, darkening: -7, shape: -7, pattern: -7)

    static func readFloat(_ program: ShaderProgram, _ uniform: String) -> Float {
        var value: Float = .nan
        let location: GLint = program.uniforms[uniform]?.location ?? -1
        vcglGetUniformfv(program.name, location, &value)
        return value
    }

    static func readInt(_ program: ShaderProgram, _ uniform: String) -> Int32 {
        var value: GLint = -7
        let location: GLint = program.uniforms[uniform]?.location ?? -1
        vcglGetUniformiv(program.name, location, &value)
        return value
    }

    static func read(_ program: ShaderProgram) -> Readback {
        Readback(on: readFloat(program, HueClueUniforms.on),
                 cell: readFloat(program, HueClueUniforms.cell),
                 antialias: readFloat(program, HueClueUniforms.antialias),
                 darkening: readFloat(program, HueClueUniforms.darkening),
                 shape: readInt(program, HueClueUniforms.rootShape),
                 pattern: readInt(program, HueClueUniforms.rootPattern))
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
        #expect(HueClueUniforms.on == "u_clues")
        #expect(HueClueUniforms.cell == "u_clueCell")
        #expect(HueClueUniforms.antialias == "u_clueAA")
        #expect(HueClueUniforms.darkening == "u_clueDark")
        #expect(HueClueUniforms.rootShape == "u_clueShape")
        #expect(HueClueUniforms.rootPattern == "u_cluePattern")
    }

    @Test func onWithoutRootAndWithRootAndOff() throws {
        let root: HueGlyphClue = HueGlyphClue(step: HueStep(wrapping: 5))
        var allActive: Bool = false
        var plain: Readback = Self.unread
        var rooted: Readback = Self.unread
        var off: Readback = Self.unread
        try Self.inFrame { (context: RenderContext) in
            let program: ShaderProgram = try context.resources.program(vertex: Self.vertex,
                                                                       fragment: Self.clueFragment)
            let names: [String] = [HueClueUniforms.on, HueClueUniforms.cell, HueClueUniforms.antialias,
                                   HueClueUniforms.darkening, HueClueUniforms.rootShape, HueClueUniforms.rootPattern]
            allActive = true
            for name in names where program.uniforms[name] == nil { allActive = false }
            program.use()
            HueClueUniforms.write(program, on: true, cell: 0.09, antialias: 0.08, darkening: 0.45, root: nil)
            plain = Self.read(program)
            HueClueUniforms.write(program, on: true, cell: 0.09, antialias: 0.08, darkening: 0.45, root: root)
            rooted = Self.read(program)
            HueClueUniforms.write(program, on: false, cell: 0.09, antialias: 0.08, darkening: 0.45, root: nil)
            off = Self.read(program)
            context.resources.release(program)
        }
        #expect(allActive, "the fragment keeps all six hue clue uniforms active")
        let expectedPlain: Readback = Readback(on: 1, cell: Float(0.09), antialias: Float(0.08),
                                               darkening: Float(0.45), shape: -1, pattern: -1)
        #expect(plain == expectedPlain, "\(plain)")
        let expectedRooted: Readback = Readback(on: 1, cell: Float(0.09), antialias: Float(0.08),
                                                darkening: Float(0.45), shape: Int32(root.shape.rawValue),
                                                pattern: Int32(root.pattern.rawValue))
        #expect(rooted == expectedRooted, "\(rooted)")
        let expectedOff: Readback = Readback(on: 0, cell: Float(0.09), antialias: Float(0.08),
                                             darkening: Float(0.45), shape: -1, pattern: -1)
        #expect(off == expectedOff, "\(off)")
    }

    @Test func badCellWritesTheSwitchZeroAfterAnActiveClue() throws {
        let badCells: [Double] = [0, -1, Double.nan, Double.infinity, -Double.infinity]
        var switches: [Float] = []
        var armed: [Float] = []
        try Self.inFrame { (context: RenderContext) in
            let program: ShaderProgram = try context.resources.program(vertex: Self.vertex,
                                                                       fragment: Self.clueFragment)
            program.use()
            for bad in badCells {
                HueClueUniforms.write(program, on: true, cell: 0.09, antialias: 0.08, darkening: 0.45, root: nil)
                armed.append(Self.readFloat(program, HueClueUniforms.on))
                HueClueUniforms.write(program, on: true, cell: bad, antialias: 0.08, darkening: 0.45, root: nil)
                switches.append(Self.readFloat(program, HueClueUniforms.on))
            }
            context.resources.release(program)
        }
        #expect(switches.count == badCells.count)
        #expect(armed == [Float](repeating: 1, count: badCells.count), "\(armed)")
        for (index, value) in switches.enumerated() {
            #expect(value == 0, "cell \(badCells[index]) writes the switch 0, read \(value)")
        }
    }

    @Test func programWithoutTheUniformsIsUnaffected() throws {
        let root: HueGlyphClue = HueGlyphClue(step: HueStep(wrapping: 5))
        var error: GLenum = GLenum(GL_NO_ERROR)
        var warnings: [String] = ["unset"]
        var gain: Float = .nan
        var declaresNone: Bool = false
        try Self.inFrame { (context: RenderContext) in
            let program: ShaderProgram = try context.resources.program(vertex: Self.vertex,
                                                                       fragment: Self.plainFragment)
            let names: [String] = [HueClueUniforms.on, HueClueUniforms.cell, HueClueUniforms.antialias,
                                   HueClueUniforms.darkening, HueClueUniforms.rootShape, HueClueUniforms.rootPattern]
            declaresNone = true
            for name in names where program.uniforms[name] != nil { declaresNone = false }
            program.use()
            program.set("u_gain", Float(0.75))
            let before: [String] = context.resources.stats.warnings
            Self.drainErrors()
            HueClueUniforms.write(program, on: true, cell: 0.09, antialias: 0.08, darkening: 0.45, root: root)
            HueClueUniforms.write(program, on: false, cell: 0, antialias: 0.08, darkening: 0.45, root: nil)
            error = vcglGetError()
            warnings = context.resources.stats.warnings.filter { !before.contains($0) }
            gain = Self.readFloat(program, "u_gain")
            context.resources.release(program)
        }
        #expect(declaresNone, "the plain program has no hue clue uniform")
        #expect(error == GLenum(GL_NO_ERROR), "no GL error: 0x\(String(error, radix: 16))")
        #expect(warnings == [], "no warning for the absent uniforms")
        #expect(gain == 0.75, "the program's own uniform is untouched")
    }
}
#endif
