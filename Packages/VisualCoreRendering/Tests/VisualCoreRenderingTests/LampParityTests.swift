// LampParityTests — R03-G16-05 lift T-R03G1605-007 (clarify Q6; contracts/lamp.md §Tests): vc/lamp.glsl's
// vc_litLamp, then vc_fitLuminance, equals the CPU twin LitShading.fitted(LitShading.lamp(...)) on the GPU through the
// real OpenGL ES → ANGLE → Metal path. A 64 × 64 grid of cells derives each cell's inputs from its (x, y): colour
// (x/63, 0.5 + 0.5 · y/63, 0.25), albedo 0.15 for even x and 0.30 for odd x, base 0.03 + 0.97 · y/63 on every
// channel, specular 0.35 · x/63 on every channel and core 1.6 · (x + y)/126, which covers lamps below 1 and lamps the
// fit must bring back into range. The frame is drawn by the shared `ParityRun` on a `ParityScene`; every GPU byte is
// compared with round(twin × 255) within 2 per channel, no GPU object is left after destroy, and the test prints one
// `PROBE lamp-parity <maxError>` line. Plain loops, explicit types.
#if os(iOS)
import XCTest
import VisualCoreShaderSource
@testable import VisualCoreRendering

/// The GPU lamp against its CPU twin (see the file header).
@MainActor
final class LampParityTests: XCTestCase {
    /// Cells per side.
    static let grid: Int = 64
    /// The largest allowed difference between the GPU byte and the rounded CPU value.
    static let toleranceBytes: Int = 2

    /// The linear surface colour of cell (x, y).
    static func colour(_ x: Int, _ y: Int) -> SIMD3<Double> {
        let u: Double = Double(x) / 63
        let v: Double = Double(y) / 63
        return SIMD3<Double>(u, 0.5 + 0.5 * v, 0.25)
    }

    /// The albedo of cell (x, y): 0.15 for even x, 0.30 for odd x.
    static func albedo(_ x: Int, _ y: Int) -> Double {
        x % 2 == 0 ? 0.15 : 0.30
    }

    /// The base term of cell (x, y), equal on every channel.
    static func base(_ x: Int, _ y: Int) -> SIMD3<Double> {
        let v: Double = Double(y) / 63
        return SIMD3<Double>(repeating: 0.03 + 0.97 * v)
    }

    /// The specular of cell (x, y), equal on every channel.
    static func specular(_ x: Int, _ y: Int) -> SIMD3<Double> {
        let u: Double = Double(x) / 63
        return SIMD3<Double>(repeating: 0.35 * u)
    }

    /// The core of cell (x, y).
    static func core(_ x: Int, _ y: Int) -> Double {
        1.6 * Double(x + y) / 126
    }

    /// The fitted twin colour of cell (x, y): `LitShading.fitted(LitShading.lamp(...))`.
    static func twin(_ x: Int, _ y: Int) -> SIMD3<Double> {
        LitShading.fitted(LitShading.lamp(colour: colour(x, y), albedo: albedo(x, y), base: base(x, y),
                                          specular: specular(x, y), core: core(x, y)))
    }

    /// The fragment: the cell's inputs through `vc_litLamp`, then `vc_fitLuminance`.
    static let fragment: String = """
        precision highp float;
        #include "vc/fit.glsl"
        #include "vc/lamp.glsl"
        uniform vec2 u_resolution;
        out vec4 color;
        void main() {
            vec2 cell = floor(gl_FragCoord.xy * \(Double(grid)) / u_resolution);
            float u = cell.x / 63.0;
            float v = cell.y / 63.0;
            vec3 colour = vec3(u, 0.5 + 0.5 * v, 0.25);
            float albedo = mod(cell.x, 2.0) < 0.5 ? 0.15 : 0.30;
            vec3 base = vec3(0.03 + 0.97 * v);
            vec3 spec = vec3(0.35 * u);
            float core = 1.6 * (cell.x + cell.y) / 126.0;
            color = vec4(clamp(vc_fitLuminance(vc_litLamp(colour, albedo, base, spec, core)), 0.0, 1.0), 1.0);
        }
        """

    /// The GPU lamp equals the twin within 2/255; prints `PROBE lamp-parity <maxError>`.
    func testLampMatchesTheTwin() throws {
        XCTAssertTrue(ShaderBundle.visualCoreIncludes.contains("vc/lamp.glsl"), "vc/lamp.glsl is bundled")
        var worst: Int = 0
        var frames: Int = 0
        let leaked: Int = try ParityRun.draw([0], side: Self.grid, scene: { (_: Int) -> ParityScene in
            ParityScene(fragment: Self.fragment, name: "lamp-parity.frag",
                        setUniforms: { (_: ShaderProgram) -> Void in })
        }, inspect: { (_: Int, frame: ParityFrame) -> Void in
            frames += 1
            XCTAssertTrue(frame.issues.isEmpty, "\(frame.issues)")
            let w: Int = frame.width
            let h: Int = frame.height
            XCTAssertEqual(frame.pixels.count, w * h * 4)
            guard frame.pixels.count == w * h * 4 else { return }
            for y in 0..<h {
                let cy: Int = Int(((Double(y) + 0.5) * Double(Self.grid) / Double(h)).rounded(.down))
                for x in 0..<w {
                    let cx: Int = Int(((Double(x) + 0.5) * Double(Self.grid) / Double(w)).rounded(.down))
                    let want: SIMD3<Double> = Self.twin(cx, cy)
                    let i: Int = (y * w + x) * 4
                    for c in 0..<3 {
                        let byte: Int = Int((min(max(want[c], 0), 1) * 255).rounded())
                        worst = max(worst, abs(Int(frame.pixels[i + c]) - byte))
                    }
                }
            }
        })
        XCTAssertEqual(frames, 1)
        XCTAssertEqual(leaked, 0, "leaked GPU objects")
        print("PROBE lamp-parity \(worst)")
        XCTAssertLessThanOrEqual(worst, Self.toleranceBytes)
    }
}
#endif
