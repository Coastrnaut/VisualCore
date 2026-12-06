// GlassParityTests — feature R03-G06-05 T-R03G0605-045 (convergence round 3; contracts/look.md). vc/glass.glsl and
// vc_radialBackdropQ of vc/radial.glsl equal their CPU twins on the GPU, through the real OpenGL ES → ANGLE → Metal
// path (`DrawHarness`, a black target, the full-screen triangle of `FullScreenShaderScene.vertexSource` compiled with
// `ShaderBundle.visualCoreIncludes`):
//   - glass: an 8 × 8 target, one cell per pixel; pixel (x, y) derives its white, hue, share, albedo, base, specular,
//     normal, view, rim and film from (x, y) and k = 8 · y + x by a formula shared by the shader and the twin (cell 0
//     has a zero normal, odd rows have film strength 0). The fragment writes clamp(vc_capLuminance(vc_glassColour(
//     vc_glassTint(…), …), 0.85), 0, 1); every byte is compared with round(clamp(LitShading.capLuminance(
//     GlassShading.colour(tint: GlassShading.tint(…), …), cap: 0.85), 0, 1) × 255) within 2;
//   - backdrop q: a 16 × 16 target; `RadialBackdropFrame.setFrame` writes u_centre and u_halfDiagonal and the fragment
//     writes 0.5 · vc_radialBackdropQ(gl_FragCoord.xy, u_centre, u_halfDiagonal) into red, compared with the CPU
//     distance ÷ max(halfDiagonal, 1e-6) at the pixel centre within 2;
//   - backdrop gradient: `RadialBackdropFrame.setGradient` writes u_inner, u_outer and u_shape and the fragment writes
//     vc_radialGradient(q, u_inner, u_outer, u_shape.x, u_shape.y), compared with RadialGradient.color(at: q) within 2.
// Each GPU test checks no GL error, no registry warning and no leaked GPU object after destroy, and prints one
// `PROBE <name> <maxError>` line. Explicit types, plain loops.
import Foundation
import Testing
import VisualCoreParameters
import VisualCoreShaderSource
@testable import VisualCoreRendering
#if os(iOS)
import CVisualCoreGL
#endif

/// The glass include is part of the VisualCore GLSL library.
@Suite struct GlassIncludeTests {
    @Test func glassIncludeIsBundled() {
        #expect(ShaderBundle.visualCoreIncludes.contains("vc/glass.glsl"))
        #expect(ShaderBundle.visualCoreIncludes.contains("vc/radial.glsl"))
    }
}

/// The per-pixel inputs of the glass parity frame and their CPU colour (see the file header).
enum GlassParityCells {
    /// Pixels per side of the glass frame.
    static let size: Int = 8
    /// The luminance cap applied on both sides.
    static let cap: Double = 0.85
    /// The white of the tint.
    static let white: Double = 0.95

    /// The CPU colour of pixel (x, y): capped, then clamped to 0 … 1.
    static func expected(_ x: Int, _ y: Int) -> SIMD3<Double> {
        let k: Int = y * size + x
        let hue: SIMD3<Double> = SIMD3<Double>(Double((k * 37) % 17) / 16, Double((k * 53) % 13) / 12,
                                               Double((k * 29) % 11) / 10)
        let share: Double = Double(k % 5) / 4
        let albedo: Double = 0.6 + 0.05 * Double(y % 4)
        let base: SIMD3<Double> = SIMD3<Double>(0.3 + 0.05 * Double(x), 0.25 + 0.04 * Double(y), 0.4)
        let specular: SIMD3<Double> = SIMD3<Double>(repeating: 0.1 * Double(x % 3))
        let a: Double = 1.4 * Double(x) / 7
        let b: Double = 1.2 * Double(y) / 7
        let normal: SIMD3<Double> = k == 0 ? .zero : SIMD3<Double>(sin(a), 0.2, cos(a))
        let view: SIMD3<Double> = SIMD3<Double>(0, 2 * sin(b), 2 * cos(b))
        let rimPower: Double = 1 + 0.5 * Double(y)
        let rimIntensity: Double = 0.3 + 0.1 * Double(x)
        let thickness: Double = 200 + 100 * Double(x)
        let filmIndex: Double = 1.3 + 0.1 * Double(y % 5)
        let strength: Double = y % 2 == 1 ? 0 : 0.4 + 0.05 * Double(x)
        let edgePower: Double = 1 + 0.25 * Double(x % 4)
        let tint: SIMD3<Double> = GlassShading.tint(white: SIMD3<Double>(repeating: white), colour: hue, share: share)
        let colour: SIMD3<Double> = GlassShading.colour(
            tint: tint, albedo: albedo, lit: base, specular: specular, normal: normal, toViewer: view,
            rimPower: rimPower, rimIntensity: rimIntensity, thicknessNm: thickness, filmIndex: filmIndex,
            filmStrength: strength, edgePower: edgePower)
        let capped: SIMD3<Double> = LitShading.capLuminance(colour, cap: cap)
        var out: SIMD3<Double> = .zero
        for c in 0..<3 { out[c] = min(max(capped[c], 0), 1) }
        return out
    }

    /// The fragment that computes the same inputs from gl_FragCoord and writes the capped, clamped glass colour.
    static func fragment() -> String {
        """
        precision highp float;
        precision highp int;
        #include "vc/lighting.glsl"
        #include "vc/glass.glsl"
        out vec4 color;
        void main() {
            ivec2 cell = ivec2(floor(gl_FragCoord.xy));
            int x = cell.x;
            int y = cell.y;
            int k = y * \(size) + x;
            vec3 hue = vec3(float((k * 37) % 17) / 16.0, float((k * 53) % 13) / 12.0, float((k * 29) % 11) / 10.0);
            float share = float(k % 5) / 4.0;
            float albedo = 0.6 + 0.05 * float(y % 4);
            vec3 base = vec3(0.3 + 0.05 * float(x), 0.25 + 0.04 * float(y), 0.4);
            vec3 spec = vec3(0.1 * float(x % 3));
            float a = 1.4 * float(x) / 7.0;
            float b = 1.2 * float(y) / 7.0;
            vec3 n = k == 0 ? vec3(0.0) : vec3(sin(a), 0.2, cos(a));
            vec3 v = vec3(0.0, 2.0 * sin(b), 2.0 * cos(b));
            float rimPower = 1.0 + 0.5 * float(y);
            float rimIntensity = 0.3 + 0.1 * float(x);
            float strength = y % 2 == 1 ? 0.0 : 0.4 + 0.05 * float(x);
            vec3 film = vec3(200.0 + 100.0 * float(x), 1.3 + 0.1 * float(y % 5), strength);
            float edgePower = 1.0 + 0.25 * float(x % 4);
            vec3 tint = vc_glassTint(vec3(\(white)), hue, share);
            vec3 c = vc_glassColour(tint, albedo, base, spec, n, v, rimPower, rimIntensity, film, edgePower);
            color = vec4(clamp(vc_capLuminance(c, \(cap)), 0.0, 1.0), 1.0);
        }
        """
    }
}

/// The backdrop frame of the q and gradient parity frames (see the file header).
enum BackdropParityFrame {
    /// Pixels per side of the backdrop frames.
    static let size: Int = 16
    /// The backdrop centre in pixels, off the pixel grid.
    static let centre: SIMD2<Float> = SIMD2<Float>(5.25, 9.75)
    /// Uniform names of the gradient.
    static let inner: String = "u_inner"
    static let outer: String = "u_outer"
    static let shape: String = "u_shape"

    /// The half diagonal of the frame by the shared helper.
    static var halfDiagonal: Float { RadialBackdropFrame.halfDiagonal(width: size, height: size) }

    /// The gradient: radius 0.8 (below the largest q, so the clamp is covered) and falloff 1.7.
    static func gradient() throws -> RadialGradient {
        try RadialGradient(inner: SIMD3<Double>(0.9, 0.1, 0.5), outer: SIMD3<Double>(0.05, 0.8, 0.2), radius: 0.8,
                           falloff: 1.7)
    }

    /// The CPU q at the centre of pixel (x, y), in Float inputs as uploaded.
    static func q(_ x: Int, _ y: Int) -> Double {
        let dx: Double = Double(x) + 0.5 - Double(centre.x)
        let dy: Double = Double(y) + 0.5 - Double(centre.y)
        return (dx * dx + dy * dy).squareRoot() / max(Double(halfDiagonal), 1e-6)
    }

    /// A fragment writing 0.5 · q into red.
    static let qFragment: String = """
    precision highp float;
    #include "vc/radial.glsl"
    uniform vec2 u_centre;
    uniform float u_halfDiagonal;
    out vec4 color;
    void main() {
        float q = vc_radialBackdropQ(gl_FragCoord.xy, u_centre, u_halfDiagonal);
        color = vec4(clamp(0.5 * q, 0.0, 1.0), 0.0, 0.0, 1.0);
    }
    """

    /// A fragment writing the radial gradient at q.
    static let gradientFragment: String = """
    precision highp float;
    #include "vc/radial.glsl"
    uniform vec2 u_centre;
    uniform float u_halfDiagonal;
    uniform vec3 u_inner;
    uniform vec3 u_outer;
    uniform vec2 u_shape;
    out vec4 color;
    void main() {
        float q = vc_radialBackdropQ(gl_FragCoord.xy, u_centre, u_halfDiagonal);
        color = vec4(vc_radialGradient(q, u_inner, u_outer, u_shape.x, u_shape.y), 1.0);
    }
    """
}

#if os(iOS)
/// `vc_glassTint`/`vc_glassColour` and `vc_radialBackdropQ` with the `RadialBackdropFrame` writers on the GPU.
@Suite(.serialized) @MainActor struct GlassParityGPUTests {
    /// The largest allowed difference between a GPU byte and the rounded CPU value.
    static let toleranceBytes: Int = 2

    /// The result of one draw: pixels, GL error, registry warnings and the active uniform names checked.
    struct Draw {
        var pixels: [UInt8] = []
        var error: GLenum = GLenum(1)
        var warnings: [String] = ["unset"]
        var active: [String] = []
        var leaked: Int = -1
    }

    /// Draws the full-screen triangle with `fragment` (includes from `ShaderBundle.visualCoreIncludes`) into a black
    /// `size` × `size` target, calling `uniforms` on the bound program; records which of `names` are active.
    static func draw(_ fragment: String, name: String, size: Int, names: [String],
                     uniforms: @escaping (ShaderProgram) -> Void) throws -> Draw {
        var result: Draw = Draw()
        var host: RenderHost?
        var error: GLenum = GLenum(1)
        var warnings: [String] = ["unset"]
        var active: [String] = []
        let pixels: [UInt8] = try DrawHarness.pixels(size: size, keep: &host) { (ctx: RenderContext) in
            let program: ShaderProgram = try ctx.resources.program(
                vertex: FullScreenShaderScene.vertexSource, fragment: fragment,
                library: ShaderBundle.visualCoreIncludes, vertexName: "fullscreen.vert", fragmentName: name)
            program.use()
            for uniform in names where program.uniforms[uniform] != nil { active.append(uniform) }
            uniforms(program)
            vcglDrawArrays(GLenum(GL_TRIANGLES), 0, 3)
            error = vcglGetError()
            warnings = ctx.resources.stats.warnings
            ctx.resources.release(program)
        }
        result.pixels = pixels
        result.error = error
        result.warnings = warnings
        result.active = active
        if let host {
            host.destroy()
            result.leaked = host.resources.stats.leaked
        }
        return result
    }

    /// The largest byte error of `pixels` against `expected(x, y)` over the first `channels` channels.
    static func worst(_ pixels: [UInt8], size: Int, channels: Int,
                      expected: (Int, Int) -> SIMD3<Double>) -> (error: Int, first: String) {
        var worst: Int = 0
        var first: String = "none"
        for y in 0..<size {
            for x in 0..<size {
                let p: SIMD4<Int> = DrawHarness.px(pixels, size, x, y)
                let e: SIMD3<Double> = expected(x, y)
                for c in 0..<channels {
                    let want: Int = Int((e[c] * 255).rounded())
                    let error: Int = abs(p[c] - want)
                    if error > toleranceBytes, first == "none" {
                        first = "pixel (\(x), \(y)) channel \(c): GPU \(p[c]), CPU \(want)"
                    }
                    worst = max(worst, error)
                }
            }
        }
        return (worst, first)
    }

    @Test func glassColourMatchesTwin() throws {
        let size: Int = GlassParityCells.size
        let draw: Draw = try Self.draw(GlassParityCells.fragment(), name: "glass-parity", size: size, names: []) {
            (_: ShaderProgram) in
        }
        #expect(draw.error == GLenum(GL_NO_ERROR))
        #expect(draw.warnings == [], "no warning")
        #expect(draw.leaked == 0, "no leaked GPU object")
        #expect(draw.pixels.count == size * size * 4)
        guard draw.pixels.count == size * size * 4 else { return }
        let (error, first) = Self.worst(draw.pixels, size: size, channels: 3) { (x: Int, y: Int) in
            GlassParityCells.expected(x, y)
        }
        print("GlassParityGPUTests glass-parity: largest error \(error); first \(first)")
        #expect(error <= Self.toleranceBytes, "\(first)")
        print("PROBE glass-parity \(error)")
    }

    @Test func backdropQMatchesTwin() throws {
        let size: Int = BackdropParityFrame.size
        let names: [String] = [RadialBackdropFrame.centreUniform, RadialBackdropFrame.halfDiagonalUniform]
        let draw: Draw = try Self.draw(BackdropParityFrame.qFragment, name: "backdrop-q", size: size,
                                       names: names) { (program: ShaderProgram) in
            RadialBackdropFrame.setFrame(program, centre: BackdropParityFrame.centre,
                                         halfDiagonal: BackdropParityFrame.halfDiagonal)
        }
        #expect(draw.active == names, "u_centre and u_halfDiagonal are active")
        #expect(draw.error == GLenum(GL_NO_ERROR))
        #expect(draw.warnings == [], "no warning")
        #expect(draw.leaked == 0, "no leaked GPU object")
        #expect(draw.pixels.count == size * size * 4)
        guard draw.pixels.count == size * size * 4 else { return }
        let (error, first) = Self.worst(draw.pixels, size: size, channels: 1) { (x: Int, y: Int) in
            SIMD3<Double>(min(max(0.5 * BackdropParityFrame.q(x, y), 0), 1), 0, 0)
        }
        print("GlassParityGPUTests backdrop-q: largest error \(error); first \(first)")
        #expect(error <= Self.toleranceBytes, "\(first)")
        print("PROBE backdrop-q-parity \(error)")
    }

    @Test func backdropGradientMatchesTwin() throws {
        let size: Int = BackdropParityFrame.size
        let gradient: RadialGradient = try BackdropParityFrame.gradient()
        let names: [String] = [RadialBackdropFrame.centreUniform, RadialBackdropFrame.halfDiagonalUniform,
                               BackdropParityFrame.inner, BackdropParityFrame.outer, BackdropParityFrame.shape]
        let draw: Draw = try Self.draw(BackdropParityFrame.gradientFragment, name: "backdrop-gradient", size: size,
                                       names: names) { (program: ShaderProgram) in
            RadialBackdropFrame.setFrame(program, centre: BackdropParityFrame.centre,
                                         halfDiagonal: BackdropParityFrame.halfDiagonal)
            RadialBackdropFrame.setGradient(program, gradient, inner: BackdropParityFrame.inner,
                                            outer: BackdropParityFrame.outer, shape: BackdropParityFrame.shape)
        }
        #expect(draw.active == names, "every backdrop uniform is active")
        #expect(draw.error == GLenum(GL_NO_ERROR))
        #expect(draw.warnings == [], "no warning")
        #expect(draw.leaked == 0, "no leaked GPU object")
        #expect(draw.pixels.count == size * size * 4)
        guard draw.pixels.count == size * size * 4 else { return }
        var clamped: Int = 0
        for y in 0..<size {
            for x in 0..<size where BackdropParityFrame.q(x, y) >= gradient.radius { clamped += 1 }
        }
        #expect(clamped > 0, "some pixels lie past the radius")
        let (error, first) = Self.worst(draw.pixels, size: size, channels: 3) { (x: Int, y: Int) in
            gradient.color(at: BackdropParityFrame.q(x, y))
        }
        print("GlassParityGPUTests backdrop-gradient: largest error \(error); first \(first)")
        #expect(error <= Self.toleranceBytes, "\(first)")
        print("PROBE backdrop-gradient-parity \(error)")
    }
}
#endif
