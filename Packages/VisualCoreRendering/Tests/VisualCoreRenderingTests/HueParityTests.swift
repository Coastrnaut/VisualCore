// HueParityTests — feature R03-G03-05 T-R03G0305-006 (agent B) (FR-R03G0305-003; research D2; contracts/look.md):
// vc_hueWheel of vc/hue.glsl equals the CPU twin HueWheel (VisualCoreParameters). Following LightingParityTests, a
// 64 × 64 grid of cells derives each cell's step from its (x, y) by a formula shared by the shader and the twin:
// k = 64 · y + x and step = 12 · k ÷ 4096 + offset, so the 4,096 cells cover 0 … 12 in steps of 12 ÷ 4096 (every
// one of the 12 wheel steps with 341 or 342 fractional steps after it, more than the 12 × 64 of research D2; the
// values are exact in float). Two frames are drawn through FullScreenShaderScene with HueWheel.z12's numbers: offset
// 0 and offset −36 (negative steps, the modulo wrap). Each frame writes vc_srgbEncode(vc_hueWheel(…)); every GPU byte
// is compared with round(sRGB(fromLinear: z12.linear(step:)) × 255) within 2 per channel, no GPU object is left
// after destroy, and the test prints one `PROBE hue-parity <maxError>` line with the larger error of the two frames.
import XCTest
import VisualCoreParameters
@testable import VisualCoreRendering

@MainActor
final class HueParityTests: XCTestCase {
    /// Cells per side.
    static let grid: Int = 64
    /// The largest allowed difference between the GPU byte and the rounded CPU value.
    static let toleranceBytes: Int = 2
    /// The offsets of the two frames.
    static let offsets: [Double] = [0, -36]

    /// The step of cell (x, y) in the frame with `offset`: 12 · (64 · y + x) ÷ 4096 + offset.
    static func step(_ x: Int, _ y: Int, offset: Double) -> Double {
        12 * Double(grid * y + x) / Double(grid * grid) + offset
    }

    /// A fragment that computes the cell's step with `offset` and writes the encoded wheel colour of `wheel`.
    static func fragment(wheel: HueWheel, offset: Double) -> String {
        """
        precision highp float;
        #include "vc/color.glsl"
        #include "vc/hue.glsl"
        uniform vec2 u_resolution;
        out vec4 color;
        void main() {
            vec2 cell = floor(gl_FragCoord.xy * \(Double(grid)) / u_resolution);
            float k = cell.y * \(Double(grid)) + cell.x;
            float s = 12.0 * k / \(Double(grid * grid)) + \(offset);
            vec3 c = vc_hueWheel(s, \(Double(wheel.steps)), \(wheel.lightness), \(wheel.chroma),
                                 \(wheel.startDegrees * Double.pi / 180));
            color = vec4(clamp(vc_srgbEncode(c), 0.0, 1.0), 1.0);
        }
        """
    }

    /// Renders `fragment` into a 64 × 64 point view, checks for no compile error and no leak after destroy, and returns
    /// the RGBA8 pixels (bottom row first) with the surface size.
    func render(_ fragment: String, name: String) throws -> (pixels: [UInt8], width: Int, height: Int) {
        let scene: FullScreenShaderScene = FullScreenShaderScene(fragment: fragment, fragmentName: name,
                                                                 bundle: ShaderBundle(files: [:]))
        let host: RenderHost = try RenderHost(scene: scene)
        host.view.frame = CGRect(x: 0, y: 0, width: Self.grid, height: Self.grid)
        host.view.layoutIfNeeded()
        XCTAssertTrue(host.renderOneFrame(present: false), name)
        XCTAssertNil(scene.errorMessage, name)
        let pixels: [UInt8] = host.readPixels()
        let (w, h) = host.pixelSize
        host.destroy()
        XCTAssertEqual(host.resources.stats.leaked, 0, "\(name): leaked GPU objects")
        XCTAssertGreaterThanOrEqual(w * h, Self.grid * Self.grid, name)
        XCTAssertEqual(pixels.count, w * h * 4, name)
        return (pixels, w, h)
    }

    /// Renders `fragment` and returns the largest |GPU byte − round(expected × 255)| over every pixel and channel,
    /// `expected` evaluated for each cell (x, y).
    func maxError(fragment: String, name: String, expected: (Int, Int) -> SIMD3<Double>) throws -> Int {
        let (pixels, w, h) = try render(fragment, name: name)
        guard w > 0, h > 0, pixels.count == w * h * 4 else { return Int.max }
        var table: [SIMD3<Int>] = [SIMD3<Int>](repeating: .zero, count: Self.grid * Self.grid)
        for cy in 0..<Self.grid {
            for cx in 0..<Self.grid {
                let v: SIMD3<Double> = expected(cx, cy)
                var bytes: SIMD3<Int> = .zero
                for c in 0..<3 { bytes[c] = Int((min(max(v[c], 0), 1) * 255).rounded()) }
                table[cy * Self.grid + cx] = bytes
            }
        }
        var worst: Int = 0
        for y in 0..<h {
            let cy: Int = Int(((Double(y) + 0.5) * Double(Self.grid) / Double(h)).rounded(.down))
            for x in 0..<w {
                let cx: Int = Int(((Double(x) + 0.5) * Double(Self.grid) / Double(w)).rounded(.down))
                let want: SIMD3<Int> = table[cy * Self.grid + cx]
                let i: Int = (y * w + x) * 4
                for c in 0..<3 { worst = max(worst, abs(Int(pixels[i + c]) - want[c])) }
            }
        }
        print("HueParityTests \(name): max error \(worst)/255")
        return worst
    }

    /// Both frames equal the twin within 2/255; prints `PROBE hue-parity <maxError>`.
    func testHueWheelMatchesTwin() throws {
        let wheel: HueWheel = HueWheel.z12
        var worst: Int = 0
        for (index, offset) in Self.offsets.enumerated() {
            let name: String = "hue-wheel-\(index)"
            let error: Int = try maxError(fragment: Self.fragment(wheel: wheel, offset: offset), name: name) { x, y in
                PerceptualColor.sRGB(fromLinear: wheel.linear(step: Self.step(x, y, offset: offset)))
            }
            XCTAssertLessThanOrEqual(error, Self.toleranceBytes, name)
            worst = max(worst, error)
        }
        print("PROBE hue-parity \(worst)")
    }

    /// The include is part of the VisualCore library, guards itself and its spectral include, and compiles alone.
    func testHueIncludeIsBundled() throws {
        XCTAssertTrue(ShaderBundle.visualCoreIncludes.contains("vc/hue.glsl"))
        let source: String = """
        precision highp float;
        #include "vc/spectral.glsl"
        #include "vc/hue.glsl"
        #include "vc/hue.glsl"
        out vec4 color;
        void main() {
            color = vec4(vc_hueWheel(6.0, 12.0, 0.72, 0.13, 0.5061454830783556), 1.0);
        }
        """
        _ = try render(source, name: "hue-include")
    }
}
