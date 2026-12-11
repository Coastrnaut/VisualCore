// SaturateParityTests — R03-G08-06 lift M7: vc/saturate.glsl's vc_saturatedIfWhite, then vc_fitLuminance, equals the
// CPU twin LitShading.fitted(LitShading.saturatedIfWhite(c, role:)). A 64 × 64 grid of cells derives each cell's
// colour c = (2 · x/63, 1.6 · y/63, 0.8) and role ((x mod 4) / 3, 0.8, 0.35) from its (x, y), which covers colours
// below and above luminance 1 and a role without red. Every GPU byte is compared with round(twin × 255) within 2 per
// channel, no GPU object is left after destroy, and the test prints one `PROBE saturate-parity <maxError>` line.
import XCTest
import VisualCoreShaderSource
@testable import VisualCoreRendering

@MainActor
final class SaturateParityTests: XCTestCase {
    /// Cells per side.
    static let grid: Int = 64
    /// The largest allowed difference between the GPU byte and the rounded CPU value.
    static let toleranceBytes: Int = 2

    /// The linear colour of cell (x, y).
    static func colour(_ x: Int, _ y: Int) -> SIMD3<Double> {
        let u: Double = Double(x) / 63
        let v: Double = Double(y) / 63
        return SIMD3<Double>(2 * u, 1.6 * v, 0.8)
    }

    /// The role colour of cell (x, y).
    static func role(_ x: Int, _ y: Int) -> SIMD3<Double> {
        SIMD3<Double>(Double(x % 4) / 3, 0.8, 0.35)
    }

    /// The fragment: the cell's colour through `vc_saturatedIfWhite`, then `vc_fitLuminance`.
    static let fragment: String = """
        precision highp float;
        #include "vc/fit.glsl"
        #include "vc/saturate.glsl"
        uniform vec2 u_resolution;
        out vec4 color;
        void main() {
            vec2 cell = floor(gl_FragCoord.xy * \(Double(grid)) / u_resolution);
            float u = cell.x / 63.0;
            float v = cell.y / 63.0;
            vec3 c = vec3(2.0 * u, 1.6 * v, 0.8);
            vec3 role = vec3(mod(cell.x, 4.0) / 3.0, 0.8, 0.35);
            color = vec4(clamp(vc_fitLuminance(vc_saturatedIfWhite(c, role)), 0.0, 1.0), 1.0);
        }
        """

    /// The GPU saturation equals the twin within 2/255; prints `PROBE saturate-parity <maxError>`.
    func testSaturateMatchesTwin() throws {
        XCTAssertTrue(ShaderBundle.visualCoreIncludes.contains("vc/saturate.glsl"), "vc/saturate.glsl is bundled")
        let scene: FullScreenShaderScene = FullScreenShaderScene(fragment: Self.fragment,
                                                                 fragmentName: "saturate-parity",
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
                let want: SIMD3<Double> = LitShading.fitted(LitShading.saturatedIfWhite(Self.colour(cx, cy),
                                                                                       role: Self.role(cx, cy)))
                let i: Int = (y * w + x) * 4
                for c in 0..<3 {
                    let byte: Int = Int((min(max(want[c], 0), 1) * 255).rounded())
                    worst = max(worst, abs(Int(pixels[i + c]) - byte))
                }
            }
        }
        print("PROBE saturate-parity \(worst)")
        XCTAssertLessThanOrEqual(worst, Self.toleranceBytes)
    }
}
