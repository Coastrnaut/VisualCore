// LitProgramTableTests — feature R03-G10-05 T-R03G1005-028 … -030 (convergence round 1; FR-R03G1005-012). The three
// lifts of Standing Wave Garden's convergence round 1:
//   - `LitProgramSource.table` expands one source per part class and the backdrop once, keyed by class, equal to
//     `LitProgramSource.expanded` called per class; `lookup` returns a table entry or a `#error` fragment naming the
//     game;
//   - `RadialBackdropFrame.fragmentSource(prefix:colour:)` is the prefix, the two frame uniforms, `out vec4 color` and
//     the q main, and on the GPU writes the CPU q within 2 bytes;
//   - `vc_glassFilmFlat` of vc/glassfilm.glsl equals `GlassShading.colour(…, edgePower: 0)` within 2 bytes on an 8 × 8
//     frame (the glass cells of `GlassParityCells`, with film share per cell and face-on cells included).
// Explicit types, plain loops; GPU tests check no GL error, no warning and no leaked object.
import Foundation
import Testing
import VisualCoreShaderSource
@testable import VisualCoreRendering
#if os(iOS)
import CVisualCoreGL
#endif

@Suite struct LitProgramTableTests {
    static let vertex: String = "precision highp float;\nvoid main() { gl_Position = vec4(0.0); }\n"

    static func fragment(_ program: Int) -> String {
        "precision highp float;\n#include \"vc/fit.glsl\"\nout vec4 color;\nvoid main() { color = vec4(\(program)); }\n"
    }

    @Test func tableExpandsEachClassAndTheBackdrop() {
        let backdrop: LitBackdropProgram = LitBackdropProgram(
            program: 6, vertex: RadialBackdropFrame.vertexSource, vertexName: "b.vert",
            fragment: RadialBackdropFrame.fragmentSource(
                prefix: "precision highp float;\n#include \"vc/radial.glsl\"\n", colour: "vec3(q)"),
            fragmentName: "b.frag")
        let table: [Int: LitProgramSource] = LitProgramSource.table(
            programs: [0, 1, 2], vertex: Self.vertex, vertexName: "p.vert", fragment: Self.fragment,
            fragmentName: { (program: Int) -> String in "p\(program).frag" }, backdrop: backdrop)
        #expect(table.count == 4)
        for program in [0, 1, 2] {
            let want: LitProgramSource = LitProgramSource.expanded(
                vertex: Self.vertex, fragment: Self.fragment(program), vertexName: "p.vert",
                fragmentName: "p\(program).frag")
            #expect(table[program] == want, "class \(program)")
            #expect(!(table[program]?.fragment.contains("#include") ?? true), "class \(program) expanded")
        }
        let wantBackdrop: LitProgramSource = LitProgramSource.expanded(
            vertex: backdrop.vertex, fragment: backdrop.fragment, vertexName: "b.vert", fragmentName: "b.frag")
        #expect(table[6] == wantBackdrop)
        let plain: [Int: LitProgramSource] = LitProgramSource.table(
            programs: [3], vertex: Self.vertex, vertexName: "p.vert", fragment: Self.fragment,
            fragmentName: { (_: Int) -> String in "x.frag" })
        #expect(plain.count == 1)
    }

    @Test func lookupAnswersAnUnknownClassWithAnError() {
        let table: [Int: LitProgramSource] = LitProgramSource.table(
            programs: [0], vertex: Self.vertex, vertexName: "p.vert", fragment: Self.fragment,
            fragmentName: { (_: Int) -> String in "p.frag" })
        let known: LitProgramSource = LitProgramSource.lookup(table, classIndex: 0, game: "Test Game",
                                                              vertex: Self.vertex, vertexName: "p.vert",
                                                              fragmentName: "q.frag")
        #expect(known == table[0])
        let unknown: LitProgramSource = LitProgramSource.lookup(table, classIndex: 7, game: "Test Game",
                                                                vertex: Self.vertex, vertexName: "p.vert",
                                                                fragmentName: "q.frag")
        #expect(unknown.fragment == "#error unknown Test Game program class 7\n")
        #expect(unknown.vertex == Self.vertex && unknown.vertexName == "p.vert" && unknown.fragmentName == "q.frag")
    }

    @Test func backdropFragmentSourceHasTheFrameUniformsAndTheQMain() {
        let text: String = RadialBackdropFrame.fragmentSource(prefix: "PREFIX\n", colour: "game_backdrop(q)")
        let want: String = "PREFIX\nuniform vec2 u_centre;\nuniform float u_halfDiagonal;\nout vec4 color;\n"
            + "void main() {\n    float q = vc_radialBackdropQ(gl_FragCoord.xy, u_centre, u_halfDiagonal);\n"
            + "    color = vec4(game_backdrop(q), 1.0);\n}\n"
        #expect(text == want)
    }

    @Test func glassFilmIncludeIsBundled() {
        #expect(ShaderBundle.visualCoreIncludes.contains("vc/glassfilm.glsl"))
    }
}

/// The per-pixel inputs of the flat-film glass frame and their CPU colour (edge power 0).
enum GlassFilmCells {
    static let size: Int = 8
    static let cap: Double = 0.85

    /// The CPU colour of pixel (x, y): glass with the film at edge factor 1, capped, clamped to 0 … 1.
    static func expected(_ x: Int, _ y: Int) -> SIMD3<Double> {
        let k: Int = y * size + x
        let tint: SIMD3<Double> = SIMD3<Double>(0.9 - 0.02 * Double(x), 0.92, 0.95 - 0.03 * Double(y % 3))
        let albedo: Double = 0.3
        let base: SIMD3<Double> = SIMD3<Double>(0.3 + 0.05 * Double(x), 0.25 + 0.04 * Double(y), 0.4)
        let specular: SIMD3<Double> = SIMD3<Double>(repeating: 0.05 * Double(x % 3))
        let a: Double = 1.4 * Double(x) / 7
        let normal: SIMD3<Double> = SIMD3<Double>(sin(a), 0, cos(a))
        let view: SIMD3<Double> = x % 3 == 0 ? normal * 2 : SIMD3<Double>(0, 0.6, 0.8)
        let thickness: Double = 250 + 40 * Double(k % 8)
        let filmIndex: Double = 1.45
        let share: Double = y % 4 == 3 ? 0 : 0.2 * Double(y % 4 + 1)
        let colour: SIMD3<Double> = GlassShading.colour(
            tint: tint, albedo: albedo, lit: base, specular: specular, normal: normal, toViewer: view, rimPower: 2.5,
            rimIntensity: 0.35, thicknessNm: thickness, filmIndex: filmIndex, filmStrength: share, edgePower: 0)
        let capped: SIMD3<Double> = LitShading.capLuminance(colour, cap: cap)
        var out: SIMD3<Double> = .zero
        for c in 0..<3 { out[c] = min(max(capped[c], 0), 1) }
        return out
    }

    /// The fragment computing the same inputs and writing the capped flat-film glass.
    static func fragment() -> String {
        """
        precision highp float;
        precision highp int;
        #include "vc/lighting.glsl"
        #include "vc/glassfilm.glsl"
        out vec4 color;
        void main() {
            ivec2 cell = ivec2(floor(gl_FragCoord.xy));
            int x = cell.x;
            int y = cell.y;
            int k = y * \(size) + x;
            vec3 tint = vec3(0.9 - 0.02 * float(x), 0.92, 0.95 - 0.03 * float(y % 3));
            vec3 base = vec3(0.3 + 0.05 * float(x), 0.25 + 0.04 * float(y), 0.4);
            vec3 spec = vec3(0.05 * float(x % 3));
            float a = 1.4 * float(x) / 7.0;
            vec3 n = vec3(sin(a), 0.0, cos(a));
            vec3 v = x % 3 == 0 ? n * 2.0 : vec3(0.0, 0.6, 0.8);
            vec2 film = vec2(250.0 + 40.0 * float(k % 8), 1.45);
            float share = y % 4 == 3 ? 0.0 : 0.2 * float(y % 4 + 1);
            vec3 c = vc_glassFilmFlat(tint, 0.3, base, spec, n, v, 2.5, 0.35, film, share);
            color = vec4(clamp(vc_capLuminance(c, \(cap)), 0.0, 1.0), 1.0);
        }
        """
    }
}

#if os(iOS)
/// The flat-film glass and the shared backdrop fragment on the GPU.
@Suite(.serialized) @MainActor struct LitProgramTableGPUTests {
    @Test func glassFilmFlatMatchesTwin() throws {
        let size: Int = GlassFilmCells.size
        let draw: GlassParityGPUTests.Draw = try GlassParityGPUTests.draw(
            GlassFilmCells.fragment(), name: "glassfilm-parity", size: size, names: []) { (_: ShaderProgram) in }
        #expect(draw.error == GLenum(GL_NO_ERROR))
        #expect(draw.warnings == [], "no warning")
        #expect(draw.leaked == 0, "no leaked GPU object")
        #expect(draw.pixels.count == size * size * 4)
        guard draw.pixels.count == size * size * 4 else { return }
        let (error, first) = GlassParityGPUTests.worst(draw.pixels, size: size, channels: 3) { (x: Int, y: Int) in
            GlassFilmCells.expected(x, y)
        }
        #expect(error <= GlassParityGPUTests.toleranceBytes, "\(first)")
        print("PROBE glassfilm-parity \(error)")
    }

    @Test func backdropFragmentSourceWritesQ() throws {
        let size: Int = BackdropParityFrame.size
        let names: [String] = [RadialBackdropFrame.centreUniform, RadialBackdropFrame.halfDiagonalUniform]
        let fragment: String = RadialBackdropFrame.fragmentSource(
            prefix: "precision highp float;\n#include \"vc/radial.glsl\"\n",
            colour: "vec3(clamp(0.5 * q, 0.0, 1.0), 0.0, 0.0)")
        let draw: GlassParityGPUTests.Draw = try GlassParityGPUTests.draw(
            fragment, name: "backdrop-fragment", size: size, names: names) { (program: ShaderProgram) in
            RadialBackdropFrame.setFrame(program, centre: BackdropParityFrame.centre,
                                         halfDiagonal: BackdropParityFrame.halfDiagonal)
        }
        #expect(draw.active == names)
        #expect(draw.error == GLenum(GL_NO_ERROR))
        #expect(draw.warnings == [], "no warning")
        #expect(draw.leaked == 0, "no leaked GPU object")
        guard draw.pixels.count == size * size * 4 else { return }
        let (error, first) = GlassParityGPUTests.worst(draw.pixels, size: size, channels: 1) { (x: Int, y: Int) in
            SIMD3<Double>(min(max(0.5 * BackdropParityFrame.q(x, y), 0), 1), 0, 0)
        }
        #expect(error <= GlassParityGPUTests.toleranceBytes, "\(first)")
        print("PROBE backdrop-fragment-parity \(error)")
    }
}
#endif
