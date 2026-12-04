// HueClueParityTests — feature R03-G03-07 T-R03G0307-005 (agent C) (FR-R03G0307-008; research D2;
// contracts/guide.md §VisualCoreRendering): vc/hueclue.glsl equals the CPU twin HueGlyphClue (VisualCoreParameters).
// Following SurfaceClueParityTests, a 64 × 64 grid of cells derives each cell's object-space position, normal and
// wheel step from its (x, y) by formulas shared by the shader and the twin. The step depends on the column only:
// s = 49 · (2x + 1) ÷ 512 + offset sweeps 0.096 … 12.15 (every hue step 0 … 11 and the wrap of 12 to 0; s + 0.5 is
// never an integer and every value is exact in float); the rows split into thirds with an x-, y- and z-dominant
// normal. Two frames are drawn, offset 0 and offset −24 (negative steps, the modulo wrap); every GPU byte is compared
// with round(HueGlyphClue.coverage × 255) within 2. A code frame writes vc_hueClueStep, vc_hueClueShape and
// vc_hueCluePattern of a sweep −13.97 … 13.59 as colour and every cell equals HueGlyphClue.step(wheelStep:) and
// HueGlyphClue(step:). No GPU object is left after destroy; the parity test prints one `PROBE hue-clue <maxError>`.
import Foundation
import VisualCoreMath
import VisualCoreParameters
import XCTest
@testable import VisualCoreRendering

@MainActor
final class HueClueParityTests: XCTestCase {
    /// Cells per side.
    static let grid: Int = 64
    /// The largest allowed difference between the GPU byte and the rounded CPU value.
    static let toleranceBytes: Int = 2
    /// The clue cell size in object-space units (the one SurfaceClueParityTests proves free of wrap ambiguity).
    static let cellSize: Double = 0.5
    /// The soft-edge half width in clue-cell units (plan "Numeric stability").
    static let antialias: Double = 0.08
    /// The object-space scale of the parity positions; no sample's q / cell lies within 0.003 of an integer.
    static let positionScale: Double = 1.23
    /// The wheel-step offsets of the two parity frames.
    static let offsets: [Double] = [0, -24]

    // MARK: - Shared formulas

    /// The wheel step of column x: 49 · (2x + 1) ÷ 512 + offset.
    static func wheelStep(_ x: Int, offset: Double) -> Double {
        49 * Double(2 * x + 1) / 512 + offset
    }

    /// The wheel step of column x in the code frame: (14 · (x − 32) + 1) ÷ 32, −13.97 … 13.59; s + 0.5 is never an
    /// integer.
    static func codeStep(_ x: Int) -> Double {
        Double(14 * (x - 32) + 1) / 32
    }

    /// The object-space position of cell (x, y): scale · (u, v, 0.37 + 0.6 u − 0.4 v), u and v the cell centre in
    /// −1…1.
    static func position(_ x: Int, _ y: Int) -> SIMD3<Double> {
        let u: Double = (Double(x) + 0.5) / Double(grid) * 2 - 1
        let v: Double = (Double(y) + 0.5) / Double(grid) * 2 - 1
        return positionScale * SIMD3<Double>(u, v, 0.37 + 0.6 * u - 0.4 * v)
    }

    /// The normal of row y: rows 0 … 20 x dominant, 21 … 42 y dominant, 43 … 63 z dominant.
    static func normal(_ y: Int) -> SIMD3<Double> {
        if y < 21 { return SIMD3<Double>(1, 0.2, 0.1) }
        if y < 43 { return SIMD3<Double>(0.1, 1, 0.2) }
        return SIMD3<Double>(0.2, 0.1, 1)
    }

    /// The parity fragment: the GLSL form of `wheelStep`, `position` and `normal`, coverage written to every channel.
    static func parityFragment(offset: Double) -> String {
        """
        precision highp float;
        #include "vc/hueclue.glsl"
        uniform vec2 u_resolution;
        out vec4 color;
        void main() {
            vec2 cell = floor(gl_FragCoord.xy * \(Double(grid)) / u_resolution);
            vec2 uv = (cell + 0.5) / \(Double(grid)) * 2.0 - 1.0;
            vec3 pos = \(positionScale) * vec3(uv, 0.37 + 0.6 * uv.x - 0.4 * uv.y);
            vec3 n;
            if (cell.y < 21.0) {
                n = vec3(1.0, 0.2, 0.1);
            } else if (cell.y < 43.0) {
                n = vec3(0.1, 1.0, 0.2);
            } else {
                n = vec3(0.2, 0.1, 1.0);
            }
            float s = 49.0 * (2.0 * cell.x + 1.0) / 512.0 + \(offset);
            float c = vc_hueClueSurface(pos, n, \(cellSize), s, \(antialias));
            color = vec4(c, c, c, 1.0);
        }
        """
    }

    /// The code fragment: the step ÷ 11, the shape rawValue ÷ 3 and the pattern rawValue ÷ 3 of column x's
    /// `codeStep`, written to red, green and blue.
    static func codeFragment() -> String {
        """
        precision highp float;
        #include "vc/hueclue.glsl"
        #include "vc/hueclue.glsl"
        uniform vec2 u_resolution;
        out vec4 color;
        void main() {
            vec2 cell = floor(gl_FragCoord.xy * \(Double(grid)) / u_resolution);
            float s = (14.0 * (cell.x - 32.0) + 1.0) / 32.0;
            int step = vc_hueClueStep(s);
            color = vec4(float(step) / 11.0, float(vc_hueClueShape(step)) / 3.0,
                         float(vc_hueCluePattern(step)) / 3.0, 1.0);
        }
        """
    }

    // MARK: - Rendering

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

    /// Renders `fragment` and returns the largest |GPU byte − expected byte| over every pixel and channel, the
    /// expected bytes evaluated for each cell (x, y); Int.max when no pixels came back.
    func maxError(fragment: String, name: String, expected: (Int, Int) -> SIMD3<Int>) throws -> Int {
        let (pixels, w, h) = try render(fragment, name: name)
        guard w > 0, h > 0, pixels.count == w * h * 4 else { return Int.max }
        var table: [SIMD3<Int>] = [SIMD3<Int>](repeating: .zero, count: Self.grid * Self.grid)
        for cy in 0..<Self.grid {
            for cx in 0..<Self.grid {
                table[cy * Self.grid + cx] = expected(cx, cy)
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
        print("HueClueParityTests \(name): max error \(worst)/255")
        return worst
    }

    /// The byte round(clamp(v, 0, 1) × 255).
    static func byte(_ v: Double) -> Int { Int((min(max(v, 0), 1) * 255).rounded()) }

    // MARK: - Parity

    /// Both frames (wheel steps 0.096 … 12.15 and the same minus 24, on all three dominant axes) equal
    /// round(HueGlyphClue.coverage × 255) within 2; prints `PROBE hue-clue <maxError>`.
    func testHueClueMatchesTwin() throws {
        var worst: Int = 0
        for (index, offset) in Self.offsets.enumerated() {
            let name: String = "hue-clue-\(index)"
            let error: Int = try maxError(fragment: Self.parityFragment(offset: offset), name: name) { x, y in
                let c: Double = HueGlyphClue.coverage(position: Self.position(x, y), normal: Self.normal(y),
                                                      cell: Self.cellSize,
                                                      wheelStep: Self.wheelStep(x, offset: offset),
                                                      antialias: Self.antialias)
                let b: Int = Self.byte(c)
                return SIMD3<Int>(b, b, b)
            }
            XCTAssertLessThanOrEqual(error, Self.toleranceBytes, name)
            worst = max(worst, error)
        }
        print("PROBE hue-clue \(worst)")
    }

    /// The sweep reaches every hue step on both frames, so the parity frames exercise all 12 clues.
    func testParitySweepCoversEveryStep() {
        for offset in Self.offsets {
            var seen: Set<Int> = []
            for x in 0..<Self.grid {
                if let step = HueGlyphClue.step(wheelStep: Self.wheelStep(x, offset: offset)) {
                    seen.insert(step.rawValue)
                }
            }
            XCTAssertEqual(seen.count, 12, "offset \(offset)")
        }
    }

    // MARK: - Codes

    /// One frame: for every column of the sweep −13.97 … 13.59, vc_hueClueStep equals HueGlyphClue.step(wheelStep:),
    /// and vc_hueClueShape and vc_hueCluePattern equal HueGlyphClue(step:)'s shape and pattern rawValues (encoded
    /// as step ÷ 11, shape ÷ 3 and pattern ÷ 3; neighbouring codes are 23 or more bytes apart). The include is
    /// included twice, so its guard is exercised.
    func testHueClueCodesMatchTwin() throws {
        var steps: Set<Int> = []
        var pairs: Set<Int> = []
        for x in 0..<Self.grid {
            guard let step = HueGlyphClue.step(wheelStep: Self.codeStep(x)) else {
                XCTFail("column \(x): no step")
                continue
            }
            let clue: HueGlyphClue = HueGlyphClue(step: step)
            steps.insert(step.rawValue)
            pairs.insert(clue.shape.rawValue * 4 + clue.pattern.rawValue)
        }
        XCTAssertEqual(steps.count, 12, "the code sweep reaches every step")
        XCTAssertEqual(pairs.count, 12, "12 distinct (shape, pattern) pairs")
        let error: Int = try maxError(fragment: Self.codeFragment(), name: "hue-clue-codes") { x, _ in
            guard let step = HueGlyphClue.step(wheelStep: Self.codeStep(x)) else { return SIMD3<Int>(-999, -999, -999) }
            let clue: HueGlyphClue = HueGlyphClue(step: step)
            return SIMD3<Int>(Self.byte(Double(step.rawValue) / 11), Self.byte(Double(clue.shape.rawValue) / 3),
                              Self.byte(Double(clue.pattern.rawValue) / 3))
        }
        XCTAssertLessThanOrEqual(error, Self.toleranceBytes, "step, shape and pattern codes")
    }
}
