// LevelledParityTests — R03-G17-05 lift T-R03G1705-007 (clarify Q1; contracts/level.md §Tests): vc/level.glsl's
// vc_litLevelled, then vc_fitLuminance, equals the CPU twin LitShading.fitted(LitShading.levelled(...)) on the GPU
// through the real OpenGL ES → ANGLE → Metal path. A 64 × 64 grid of cells derives each cell's inputs from its (x, y):
// colour (0.05 + 0.95 · x/63, 0.5 + 0.5 · y/63, 0.25), whose luminance is at least 0.38, far above the shader's 1e-5
// guard, and level 0.5 · (x + y)/126, so every result fits below 1 before the fit. The frame is drawn by the shared
// `ParityRun` on a `ParityScene`; every GPU byte is compared with round(twin × 255) within 2 per channel, no GPU object
// is left after destroy, and the test prints one `PROBE level-parity <maxError>` line. Plain loops, explicit types.
#if os(iOS)
import XCTest
import VisualCoreShaderSource
@testable import VisualCoreRendering

/// The GPU levelled colour against its CPU twin (see the file header).
@MainActor
final class LevelledParityTests: XCTestCase {
    /// Cells per side.
    static let grid: Int = 64
    /// The largest allowed difference between the GPU byte and the rounded CPU value.
    static let toleranceBytes: Int = 2

    /// The linear colour of cell (x, y).
    static func colour(_ x: Int, _ y: Int) -> SIMD3<Double> {
        let u: Double = Double(x) / 63
        let v: Double = Double(y) / 63
        return SIMD3<Double>(0.05 + 0.95 * u, 0.5 + 0.5 * v, 0.25)
    }

    /// The level of cell (x, y), 0 … 0.5.
    static func level(_ x: Int, _ y: Int) -> Double {
        0.5 * Double(x + y) / 126
    }

    /// The fitted twin colour of cell (x, y): `LitShading.fitted(LitShading.levelled(...))`.
    static func twin(_ x: Int, _ y: Int) -> SIMD3<Double> {
        LitShading.fitted(LitShading.levelled(colour(x, y), luminance: level(x, y)))
    }

    /// The fragment: the cell's inputs through `vc_litLevelled`, then `vc_fitLuminance`.
    static let fragment: String = """
        precision highp float;
        #include "vc/fit.glsl"
        #include "vc/level.glsl"
        uniform vec2 u_resolution;
        out vec4 color;
        void main() {
            vec2 cell = floor(gl_FragCoord.xy * \(Double(grid)) / u_resolution);
            float u = cell.x / 63.0;
            float v = cell.y / 63.0;
            vec3 colour = vec3(0.05 + 0.95 * u, 0.5 + 0.5 * v, 0.25);
            float level = 0.5 * (cell.x + cell.y) / 126.0;
            color = vec4(clamp(vc_fitLuminance(vc_litLevelled(colour, level)), 0.0, 1.0), 1.0);
        }
        """

    /// The GPU levelled colour equals the twin within 2/255; prints `PROBE level-parity <maxError>`.
    func testLevelledMatchesTheTwin() throws {
        XCTAssertTrue(ShaderBundle.visualCoreIncludes.contains("vc/level.glsl"), "vc/level.glsl is bundled")
        var worst: Int = 0
        var frames: Int = 0
        let leaked: Int = try ParityRun.draw([0], side: Self.grid, scene: { (_: Int) -> ParityScene in
            ParityScene(fragment: Self.fragment, name: "level-parity.frag",
                        setUniforms: { (_: ShaderProgram) -> Void in })
        }, inspect: { (_: Int, frame: ParityFrame) -> Void in
            frames += 1
            XCTAssertTrue(frame.issues.isEmpty, "\(frame.issues)")
            let w: Int = frame.width
            let h: Int = frame.height
            XCTAssertGreaterThan(w * h, 0)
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
        print("PROBE level-parity \(worst)")
        XCTAssertLessThanOrEqual(worst, Self.toleranceBytes)
    }
}
#endif
