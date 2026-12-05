// VertexCodeParityTests — feature R03-G06-05 T-R03G0605-005 (agent A) (research D1; contracts/look.md):
// vc_vertexCode of vc/code.glsl equals the CPU twin VertexCode.code(uvx:scale:) (VisualCoreScenes). Following
// RadialParityTests, a 32 × 32 grid of cells derives each cell's uv.x and scale from its index k = 32 · y + x by a
// formula shared by the shader and the twin. Cells 0 … 263 hold every code c of scales 8, 16 and 64 at the offsets
// −0.49, 0 and +0.49 (uv.x = (c + offset) ÷ scale; three cells per code, scale 8 first). Cells 264 … 1023 cycle the
// three scales (m = k − 264, scale = (8, 16, 64)[m mod 3], t = m ÷ 3): t = 0 gives uv.x −0.3, t = 1 gives 1.2, and
// t ≥ 2 gives (t − 66 + 0.25) ÷ scale (−63.75 … 187.25 codes, far outside 0 … scale − 1 on both sides; the quarter
// offset keeps every value clear of a rounding boundary). One frame is drawn through FullScreenShaderScene; it
// writes code ÷ 255 into red (a byte equal to the code). Every GPU byte must equal VertexCode.code(uvx:scale:) of
// the same Float-rounded uv.x exactly, no GPU object is left after destroy, and the test prints one
// `PROBE code-parity <mismatches>` line.
import XCTest
import VisualCoreScenes
@testable import VisualCoreRendering

@MainActor
final class VertexCodeParityTests: XCTestCase {
    /// Cells per side.
    static let grid: Int = 32
    /// The scales of the code cells, in cell order.
    static let scales: [Int] = [8, 16, 64]
    /// The offsets around each code, in code units.
    static let offset: Float = 0.49
    /// The first cell after the code cells: 3 · (8 + 16 + 64).
    static let codeCells: Int = 264
    /// The code shift of the out-of-range cells (t − 66 for t ≥ 2).
    static let outShift: Int = 66

    /// The scale and Float uv.x of cell `k`, by the formula of the file header (computed in Float as the shader).
    static func cell(_ k: Int) -> (scale: Int, uvx: Float) {
        if k < codeCells {
            var local: Int = k
            for scale in scales {
                if local < 3 * scale {
                    let code: Int = local / 3
                    let shift: Float = Float(local % 3 - 1) * offset
                    return (scale, (Float(code) + shift) / Float(scale))
                }
                local -= 3 * scale
            }
        }
        let m: Int = k - codeCells
        let scale: Int = scales[m % 3]
        let t: Int = m / 3
        if t == 0 { return (scale, -0.3) }
        if t == 1 { return (scale, 1.2) }
        return (scale, (Float(t - outShift) + 0.25) / Float(scale))
    }

    /// The code of cell `k` by the CPU twin on the cell's Float uv.x.
    static func expected(_ k: Int) -> Int {
        let (scale, uvx) = cell(k)
        return VertexCode.code(uvx: Double(uvx), scale: scale)
    }

    /// A fragment that computes the cell's scale and uv.x and writes vc_vertexCode ÷ 255 into red.
    static func fragment() -> String {
        """
        precision highp float;
        precision highp int;
        #include "vc/code.glsl"
        uniform vec2 u_resolution;
        out vec4 color;
        void main() {
            ivec2 cell = ivec2(floor(gl_FragCoord.xy * \(Double(grid)) / u_resolution));
            int k = cell.y * \(grid) + cell.x;
            int scale;
            float uvx;
            if (k < \(codeCells)) {
                int local = k;
                if (local < 24) {
                    scale = 8;
                } else if (local < 72) {
                    scale = 16;
                    local -= 24;
                } else {
                    scale = 64;
                    local -= 72;
                }
                int code = local / 3;
                float shift = float(local - 3 * code - 1) * \(offset);
                uvx = (float(code) + shift) / float(scale);
            } else {
                int m = k - \(codeCells);
                int t = m / 3;
                int r = m - 3 * t;
                scale = r == 0 ? 8 : (r == 1 ? 16 : 64);
                if (t == 0) {
                    uvx = -0.3;
                } else if (t == 1) {
                    uvx = 1.2;
                } else {
                    uvx = (float(t - \(outShift)) + 0.25) / float(scale);
                }
            }
            color = vec4(float(vc_vertexCode(uvx, scale)) / 255.0, 0.0, 0.0, 1.0);
        }
        """
    }

    /// Renders `fragment` into a 32 × 32 point view, checks for no compile error and no leak after destroy, and returns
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

    /// The cell formula covers every code of the three scales at three offsets and both out-of-range sides.
    func testCellsCoverEveryCodeAndBothSides() {
        var seen: Set<String> = []
        var below: Int = 0
        var above: Int = 0
        for k in 0..<(Self.grid * Self.grid) {
            let (scale, uvx) = Self.cell(k)
            let code: Int = Self.expected(k)
            if k < Self.codeCells { seen.insert("\(scale) \(code)") }
            if uvx < 0 { below += 1 }
            if Double(uvx) > Double(scale - 1) / Double(scale) { above += 1 }
        }
        XCTAssertEqual(seen.count, 8 + 16 + 64)
        XCTAssertGreaterThan(below, 3)
        XCTAssertGreaterThan(above, 3)
    }

    /// The frame equals the twin exactly on every pixel; prints `PROBE code-parity <mismatches>`.
    func testVertexCodeMatchesTwin() throws {
        let name: String = "code-parity"
        let (pixels, w, h) = try render(Self.fragment(), name: name)
        guard w > 0, h > 0, pixels.count == w * h * 4 else {
            XCTFail("\(name): no pixels")
            return
        }
        var table: [Int] = [Int](repeating: 0, count: Self.grid * Self.grid)
        for k in 0..<(Self.grid * Self.grid) { table[k] = Self.expected(k) }
        var mismatches: Int = 0
        var first: String? = nil
        for y in 0..<h {
            let j: Int = Int(((Double(y) + 0.5) * Double(Self.grid) / Double(h)).rounded(.down))
            for x in 0..<w {
                let i: Int = Int(((Double(x) + 0.5) * Double(Self.grid) / Double(w)).rounded(.down))
                let k: Int = j * Self.grid + i
                let got: Int = Int(pixels[(y * w + x) * 4])
                if got != table[k] {
                    mismatches += 1
                    if first == nil { first = "cell \(k) \(Self.cell(k)): GPU \(got), CPU \(table[k])" }
                }
            }
        }
        let detail: String = first ?? "none"
        print("VertexCodeParityTests \(name): \(mismatches) mismatches; first \(detail)")
        XCTAssertEqual(mismatches, 0, first ?? name)
        print("PROBE code-parity \(mismatches)")
    }

    /// The include is part of the VisualCore library, guards itself, compiles alone and decodes 0.375 at scale 8 as 3.
    func testCodeIncludeIsBundled() throws {
        XCTAssertTrue(ShaderBundle.visualCoreIncludes.contains("vc/code.glsl"))
        let source: String = """
        precision highp float;
        #include "vc/code.glsl"
        #include "vc/code.glsl"
        out vec4 color;
        void main() {
            color = vec4(float(vc_vertexCode(0.375, 8)) / 255.0, 0.0, 0.0, 1.0);
        }
        """
        let (pixels, _, _) = try render(source, name: "code-include")
        XCTAssertFalse(pixels.isEmpty, "code-include")
        if let red = pixels.first { XCTAssertEqual(Int(red), 3, "0.375 at scale 8 gives code 3") }
    }
}
