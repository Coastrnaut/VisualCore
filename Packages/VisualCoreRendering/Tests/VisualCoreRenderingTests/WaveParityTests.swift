// WaveParityTests — feature R03-G04-05 T-R03G0405-006 (agent B) (research D2; contracts/look.md): vc_travellingGain
// of vc/wave.glsl equals the CPU twin TravellingWave.gain (VisualCoreParameters). Following HueParityTests, a 64 × 64
// grid of cells derives each cell's inputs from its (i, j) by a formula shared by the shader and the twin: position
// x = 4 · i ÷ 63 (0 … 4, sixteen wave lengths of 0.25) and beat = 7 · j (0 … 441, one whole period of 420 and the
// wrap past it). One frame is drawn through FullScreenShaderScene with core 0.9, wave 0.30, length 0.25, rhythm 0.12
// and period 420; it writes gain ÷ 4 (0.13 … 0.32) into red, green and blue with alpha 1. Every GPU byte is compared
// with round(TravellingWave.gain ÷ 4 × 255) within 2, no GPU object is left after destroy, and the test prints one
// `PROBE wave-parity <maxError>` line (the error in 1/255 units).
import XCTest
import VisualCoreParameters
@testable import VisualCoreRendering

@MainActor
final class WaveParityTests: XCTestCase {
    /// Cells per side.
    static let grid: Int = 64
    /// The largest allowed difference between the GPU byte and the rounded CPU value.
    static let toleranceBytes: Int = 2
    /// The core gain of the frame.
    static let core: Double = 0.9
    /// The travelling-wave amplitude of the frame.
    static let wave: Double = 0.30
    /// The wave length of the frame along x.
    static let length: Double = 0.25
    /// The rhythm amplitude of the frame.
    static let rhythm: Double = 0.12
    /// The beat period of the frame.
    static let period: Int = 420
    /// The beats between two rows.
    static let beatStride: Int = 7

    /// The position of column `i`: 4 · i ÷ 63.
    static func position(_ i: Int) -> Double { 4 * Double(i) / Double(grid - 1) }

    /// The gain ÷ 4 of cell (i, j) by the CPU twin.
    static func expected(_ i: Int, _ j: Int) -> Double {
        TravellingWave.gain(core: core, wave: wave, length: length, rhythm: rhythm, position: position(i),
                            beat: beatStride * j, period: period) / 4
    }

    /// A fragment that computes the cell's position and beat and writes vc_travellingGain ÷ 4 into r, g and b.
    static func fragment() -> String {
        """
        precision highp float;
        #include "vc/wave.glsl"
        uniform vec2 u_resolution;
        out vec4 color;
        void main() {
            vec2 cell = floor(gl_FragCoord.xy * \(Double(grid)) / u_resolution);
            float x = 4.0 * cell.x / \(Double(grid - 1));
            float beat = cell.y * \(Double(beatStride));
            float g = vc_travellingGain(\(core), \(wave), \(length), \(rhythm), x, beat, \(Double(period))) / 4.0;
            color = vec4(vec3(clamp(g, 0.0, 1.0)), 1.0);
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

    /// The frame equals the twin within 2/255 on every pixel and colour channel; prints `PROBE wave-parity
    /// <maxError>`.
    func testTravellingGainMatchesTwin() throws {
        let name: String = "wave-parity"
        let (pixels, w, h) = try render(Self.fragment(), name: name)
        guard w > 0, h > 0, pixels.count == w * h * 4 else {
            XCTFail("\(name): no pixels")
            return
        }
        var table: [Int] = [Int](repeating: 0, count: Self.grid * Self.grid)
        for j in 0..<Self.grid {
            for i in 0..<Self.grid {
                table[j * Self.grid + i] = Int((min(max(Self.expected(i, j), 0), 1) * 255).rounded())
            }
        }
        var worst: Int = 0
        for y in 0..<h {
            let j: Int = Int(((Double(y) + 0.5) * Double(Self.grid) / Double(h)).rounded(.down))
            for x in 0..<w {
                let i: Int = Int(((Double(x) + 0.5) * Double(Self.grid) / Double(w)).rounded(.down))
                let want: Int = table[j * Self.grid + i]
                let p: Int = (y * w + x) * 4
                for c in 0..<3 { worst = max(worst, abs(Int(pixels[p + c]) - want)) }
            }
        }
        print("WaveParityTests \(name): max error \(worst)/255")
        XCTAssertLessThanOrEqual(worst, Self.toleranceBytes, name)
        print("PROBE wave-parity \(worst)")
    }

    /// The include is part of the VisualCore library, guards itself, compiles alone and passes a degenerate period
    /// through as core.
    func testWaveIncludeIsBundled() throws {
        XCTAssertTrue(ShaderBundle.visualCoreIncludes.contains("vc/wave.glsl"))
        let source: String = """
        precision highp float;
        #include "vc/wave.glsl"
        #include "vc/wave.glsl"
        out vec4 color;
        void main() {
            color = vec4(vec3(vc_travellingGain(0.5, 0.3, 0.25, 0.12, 1.0, 3.0, 0.0)), 1.0);
        }
        """
        let (pixels, _, _) = try render(source, name: "wave-include")
        XCTAssertFalse(pixels.isEmpty, "wave-include")
        if let red = pixels.first { XCTAssertLessThanOrEqual(abs(Int(red) - 128), 1, "degenerate period gives core") }
    }
}
