// RadialParityTests — feature R03-G05-05 T-R03G0505-005 (agent A) (research D1; contracts/look.md): vc_radialGradient
// of vc/radial.glsl equals the CPU twin RadialGradient.color(at:) (VisualCoreParameters). Following WaveParityTests, a
// 64 × 64 grid of cells derives each cell's inputs from its (i, j) by a formula shared by the shader and the twin:
// distance q = 1.5 · i ÷ 63 (0 … 1.5, past the radius 1 so the clamp is covered) and falloff = 0.25 + 3.75 · j ÷ 63
// (0.25 … 4). One frame is drawn through FullScreenShaderScene with inner (0.9, 0.1, 0.5) and outer (0.05, 0.8, 0.2),
// chosen so every channel spans most of 0 … 1 in both directions; it writes the gradient colour into red, green and
// blue with alpha 1. Every GPU byte is compared with round(RadialGradient.color(at:) × 255) within 2 per channel, no
// GPU object is left after destroy, and the test prints one `PROBE radial-parity <maxError>` line (the error in 1/255
// units).
import XCTest
import VisualCoreParameters
@testable import VisualCoreRendering

@MainActor
final class RadialParityTests: XCTestCase {
    /// Cells per side.
    static let grid: Int = 64
    /// The largest allowed difference between the GPU byte and the rounded CPU value.
    static let toleranceBytes: Int = 2
    /// The centre colour of the frame.
    static let inner: SIMD3<Double> = SIMD3<Double>(0.9, 0.1, 0.5)
    /// The outer colour of the frame.
    static let outer: SIMD3<Double> = SIMD3<Double>(0.05, 0.8, 0.2)
    /// The radius of the frame.
    static let radius: Double = 1
    /// The largest distance, at the last column.
    static let maxDistance: Double = 1.5
    /// The falloff of the first row.
    static let minFalloff: Double = 0.25
    /// The falloff of the last row.
    static let maxFalloff: Double = 4

    /// The distance of column `i`: 1.5 · i ÷ 63.
    static func distance(_ i: Int) -> Double { maxDistance * Double(i) / Double(grid - 1) }

    /// The falloff of row `j`: 0.25 + 3.75 · j ÷ 63.
    static func falloff(_ j: Int) -> Double { minFalloff + (maxFalloff - minFalloff) * Double(j) / Double(grid - 1) }

    /// The colour of cell (i, j) by the CPU twin.
    static func expected(_ i: Int, _ j: Int) throws -> SIMD3<Double> {
        try RadialGradient(inner: inner, outer: outer, radius: radius, falloff: falloff(j)).color(at: distance(i))
    }

    /// A fragment that computes the cell's distance and falloff and writes vc_radialGradient into r, g and b.
    static func fragment() -> String {
        """
        precision highp float;
        #include "vc/radial.glsl"
        uniform vec2 u_resolution;
        out vec4 color;
        void main() {
            vec2 cell = floor(gl_FragCoord.xy * \(Double(grid)) / u_resolution);
            float q = \(maxDistance) * cell.x / \(Double(grid - 1));
            float falloff = \(minFalloff) + \(maxFalloff - minFalloff) * cell.y / \(Double(grid - 1));
            vec3 c = vc_radialGradient(q, vec3(\(inner.x), \(inner.y), \(inner.z)),
                                       vec3(\(outer.x), \(outer.y), \(outer.z)), \(radius), falloff);
            color = vec4(clamp(c, 0.0, 1.0), 1.0);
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

    /// The frame equals the twin within 2/255 on every pixel and colour channel; prints `PROBE radial-parity
    /// <maxError>`.
    func testRadialGradientMatchesTwin() throws {
        let name: String = "radial-parity"
        let (pixels, w, h) = try render(Self.fragment(), name: name)
        guard w > 0, h > 0, pixels.count == w * h * 4 else {
            XCTFail("\(name): no pixels")
            return
        }
        var table: [SIMD3<Int>] = [SIMD3<Int>](repeating: .zero, count: Self.grid * Self.grid)
        for j in 0..<Self.grid {
            for i in 0..<Self.grid {
                let v: SIMD3<Double> = try Self.expected(i, j)
                var bytes: SIMD3<Int> = .zero
                for c in 0..<3 { bytes[c] = Int((min(max(v[c], 0), 1) * 255).rounded()) }
                table[j * Self.grid + i] = bytes
            }
        }
        var worst: Int = 0
        for y in 0..<h {
            let j: Int = Int(((Double(y) + 0.5) * Double(Self.grid) / Double(h)).rounded(.down))
            for x in 0..<w {
                let i: Int = Int(((Double(x) + 0.5) * Double(Self.grid) / Double(w)).rounded(.down))
                let want: SIMD3<Int> = table[j * Self.grid + i]
                let p: Int = (y * w + x) * 4
                for c in 0..<3 { worst = max(worst, abs(Int(pixels[p + c]) - want[c])) }
            }
        }
        print("RadialParityTests \(name): max error \(worst)/255")
        XCTAssertLessThanOrEqual(worst, Self.toleranceBytes, name)
        print("PROBE radial-parity \(worst)")
    }

    /// The include is part of the VisualCore library, guards itself, compiles alone and gives the inner colour at the
    /// centre.
    func testRadialIncludeIsBundled() throws {
        XCTAssertTrue(ShaderBundle.visualCoreIncludes.contains("vc/radial.glsl"))
        let source: String = """
        precision highp float;
        #include "vc/radial.glsl"
        #include "vc/radial.glsl"
        out vec4 color;
        void main() {
            color = vec4(vc_radialGradient(0.0, vec3(0.5), vec3(0.0), 1.0, 1.5), 1.0);
        }
        """
        let (pixels, _, _) = try render(source, name: "radial-include")
        XCTAssertFalse(pixels.isEmpty, "radial-include")
        if let red = pixels.first { XCTAssertLessThanOrEqual(abs(Int(red) - 128), 1, "q = 0 gives inner") }
    }
}
