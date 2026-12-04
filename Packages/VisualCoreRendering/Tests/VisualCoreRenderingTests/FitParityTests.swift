// FitParityTests — R03-G04-05 T-R03G0405-034: vc/fit.glsl's vc_fitLuminance equals the CPU twin LitShading.fitted.
// A 64 × 64 grid of cells derives each cell's linear colour from its (x, y) by a formula shared by the shader and the
// twin: c = (3 · x/63 − 0.5, 2 · y/63, 1.6 − 1.2 · x/63), which covers negative channels, in-range colours, fitted
// colours and white. Every GPU byte is compared with round(twin × 255) within 2 per channel, no GPU object is left
// after destroy, and the test prints one `PROBE fit-parity <maxError>` line.
import XCTest
import VisualCoreShaderSource
@testable import VisualCoreRendering

@MainActor
final class FitParityTests: XCTestCase {
    /// Cells per side.
    static let grid: Int = 64
    /// The largest allowed difference between the GPU byte and the rounded CPU value.
    static let toleranceBytes: Int = 2

    /// The linear colour of cell (x, y).
    static func colour(_ x: Int, _ y: Int) -> SIMD3<Double> {
        let u: Double = Double(x) / 63
        let v: Double = Double(y) / 63
        return SIMD3<Double>(3 * u - 0.5, 2 * v, 1.6 - 1.2 * u)
    }

    /// The fragment: the cell's colour through `vc_fitLuminance`.
    static let fragment: String = """
        precision highp float;
        #include "vc/fit.glsl"
        uniform vec2 u_resolution;
        out vec4 color;
        void main() {
            vec2 cell = floor(gl_FragCoord.xy * \(Double(grid)) / u_resolution);
            float u = cell.x / 63.0;
            float v = cell.y / 63.0;
            vec3 c = vec3(3.0 * u - 0.5, 2.0 * v, 1.6 - 1.2 * u);
            color = vec4(clamp(vc_fitLuminance(c), 0.0, 1.0), 1.0);
        }
        """

    /// The GPU fit equals the twin within 2/255; prints `PROBE fit-parity <maxError>`.
    func testFitMatchesTwin() throws {
        XCTAssertTrue(ShaderBundle.visualCoreIncludes.contains("vc/fit.glsl"), "vc/fit.glsl is bundled")
        let scene: FullScreenShaderScene = FullScreenShaderScene(fragment: Self.fragment, fragmentName: "fit-parity",
                                                                 bundle: ShaderBundle(files: [:]))
        let host: RenderHost = try RenderHost(scene: scene)
        host.view.frame = CGRect(x: 0, y: 0, width: Self.grid, height: Self.grid)
        host.view.layoutIfNeeded()
        XCTAssertTrue(host.renderOneFrame(present: false))
        XCTAssertNil(scene.errorMessage)
        let pixels: [UInt8] = host.readPixels()
        let (w, h) = host.pixelSize
        host.destroy()
        XCTAssertEqual(host.resources.stats.leaked, 0, "leaked GPU objects")
        XCTAssertEqual(pixels.count, w * h * 4)
        var worst: Int = 0
        for y in 0..<h {
            let cy: Int = Int(((Double(y) + 0.5) * Double(Self.grid) / Double(h)).rounded(.down))
            for x in 0..<w {
                let cx: Int = Int(((Double(x) + 0.5) * Double(Self.grid) / Double(w)).rounded(.down))
                let want: SIMD3<Double> = LitShading.fitted(Self.colour(cx, cy))
                let i: Int = (y * w + x) * 4
                for c in 0..<3 {
                    let byte: Int = Int((min(max(want[c], 0), 1) * 255).rounded())
                    worst = max(worst, abs(Int(pixels[i + c]) - byte))
                }
            }
        }
        print("PROBE fit-parity \(worst)")
        XCTAssertLessThanOrEqual(worst, Self.toleranceBytes)
    }
}
