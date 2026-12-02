// SurfaceShaderParityTests — feature R03-F05 T-R03F05-005, T-R03F05-006, T-R03F05-007, T-R03F05-009 (US1–US4;
// SC-R03F05-001…005): vc/surface.glsl equals the CPU twin SurfaceShading. Following SpectralShaderTests, a 64 × 64
// grid of cells derives each cell's inputs from its (x, y) by a formula shared by the shader and the twin; each GPU
// byte is compared with round(twin × 255) within 2 per channel and no GPU object is left after destroy. The variant
// test compiles every combination of VC_RIM, VC_IRIDESCENCE and VC_GHOST ∈ {0, 1} through FullScreenShaderScene and
// checks the refusal paths of VariantSwitch.
import XCTest
import VisualCoreShaderSource
@testable import VisualCoreRendering

@MainActor
final class SurfaceShaderParityTests: XCTestCase {
    /// Cells per side.
    static let grid: Int = 64
    /// The largest allowed difference between the GPU byte and the rounded CPU value.
    static let toleranceBytes: Int = 2
    /// The film index of the thin-film grid.
    static let filmIndex: Double = 1.33

    /// A fragment that computes `cell` (the pixel's cell, 0…63 per axis), runs `body` (which assigns `vec3 o`) and
    /// writes `o` clamped to 0…1.
    static func fragment(_ body: String) -> String {
        """
        precision highp float;
        #include "vc/surface.glsl"
        uniform vec2 u_resolution;
        out vec4 color;
        void main() {
            vec2 cell = floor(gl_FragCoord.xy * \(Double(grid)) / u_resolution);
            vec3 o = vec3(0.0);
        \(body)
            color = vec4(clamp(o, 0.0, 1.0), 1.0);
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
    func maxError(fragment: String, name: String,
                  expected: (Int, Int) throws -> SIMD3<Double>) throws -> Int {
        let (pixels, w, h) = try render(fragment, name: name)
        guard w > 0, h > 0, pixels.count == w * h * 4 else { return Int.max }
        var table: [SIMD3<Int>] = [SIMD3<Int>](repeating: .zero, count: Self.grid * Self.grid)
        for cy in 0..<Self.grid {
            for cx in 0..<Self.grid {
                let v: SIMD3<Double> = try expected(cx, cy)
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
        print("SurfaceShaderParityTests \(name): max error \(worst)/255")
        return worst
    }

    // MARK: - T-R03F05-005 rim emission

    /// Rim: angle = π/2 · x/63 around the y axis, normal (sin a, 0, cos a), view (0, 0, 1); power 2 for rows below 32
    /// and 4 from row 32; intensity 1 → vec3(rim).
    func testRimEmissionMatchesTwin() throws {
        let body: String = """
            float a = \(Double.pi / 2) * cell.x / 63.0;
            float power = cell.y < 32.0 ? 2.0 : 4.0;
            float r = vc_rimEmission(vec3(sin(a), 0.0, cos(a)), vec3(0.0, 0.0, 1.0), power, 1.0);
            o = vec3(r);
        """
        let error: Int = try maxError(fragment: Self.fragment(body), name: "rim") { x, y in
            let a: Double = Double.pi / 2 * Double(x) / 63
            let power: Double = y < 32 ? 2 : 4
            let r: Double = try SurfaceShading.rimEmission(normal: SIMD3<Double>(sin(a), 0, cos(a)),
                                                           toViewer: SIMD3<Double>(0, 0, 1),
                                                           power: power, intensity: 1)
            return SIMD3<Double>(r, r, r)
        }
        XCTAssertLessThanOrEqual(error, Self.toleranceBytes, "rim emission")
    }

    // MARK: - T-R03F05-006 thin film

    /// Thin film: cosθ = (x + 0.5)/64, thickness = 100 + 900 · y/63 nm, index 1.33 → rgb reflectance.
    func testThinFilmMatchesTwin() throws {
        let body: String = """
            float cosTheta = (cell.x + 0.5) / \(Double(Self.grid));
            float thickness = 100.0 + 900.0 * cell.y / 63.0;
            o = vc_thinFilm(cosTheta, thickness, \(Self.filmIndex));
        """
        let error: Int = try maxError(fragment: Self.fragment(body), name: "thin-film") { x, y in
            let cosTheta: Double = (Double(x) + 0.5) / Double(Self.grid)
            let thickness: Double = 100 + 900 * Double(y) / 63
            return try SurfaceShading.thinFilm(cosTheta: cosTheta, thicknessNm: thickness, filmIndex: Self.filmIndex)
        }
        XCTAssertLessThanOrEqual(error, Self.toleranceBytes, "thin film")
    }

    // MARK: - T-R03F05-007 ghost fade

    /// Ghost: age = x/63, life 1, curve = 0.5 + 3.5 · y/63 → vec3(fade).
    func testGhostFadeMatchesTwin() throws {
        let body: String = """
            float age = cell.x / 63.0;
            float curve = 0.5 + 3.5 * cell.y / 63.0;
            o = vec3(vc_ghostFade(age, 1.0, curve));
        """
        let error: Int = try maxError(fragment: Self.fragment(body), name: "ghost") { x, y in
            let age: Double = Double(x) / 63
            let curve: Double = 0.5 + 3.5 * Double(y) / 63
            let fade: Double = try SurfaceShading.ghostFade(age: age, life: 1, curve: curve)
            return SIMD3<Double>(fade, fade, fade)
        }
        XCTAssertLessThanOrEqual(error, Self.toleranceBytes, "ghost fade")
    }

    // MARK: - T-R03F05-009 variants

    /// The rim angle of the variant shader (radians).
    static let variantRimAngle: Double = 1.0
    /// The thin-film inputs of the variant shader: cosθ, thickness (nm).
    static let variantCosTheta: Double = 0.5
    static let variantThicknessNm: Double = 400
    /// The ghost inputs of the variant shader: age, curve (life 1).
    static let variantAge: Double = 0.25
    static let variantCurve: Double = 2

    /// The variant test source: a constant base colour plus one channel per enabled branch (rim → red, iridescence →
    /// green channel of the thin film, ghost → blue). `defineLines` are inserted after the precision line, because
    /// FullScreenShaderScene takes no defines; the expander keeps them in place ahead of the include.
    static func variantFragment(defineLines: [String]) -> String {
        var lines: [String] = ["precision highp float;"]
        for line in defineLines { lines.append(line) }
        lines.append("""
        #include "vc/surface.glsl"
        out vec4 color;
        void main() {
            vec3 o = vec3(0.0);
        #if VC_RIM
            float a = \(variantRimAngle);
            o.r = vc_rimEmission(vec3(sin(a), 0.0, cos(a)), vec3(0.0, 0.0, 1.0), 2.0, 1.0);
        #endif
        #if VC_IRIDESCENCE
            o.g = vc_thinFilm(\(variantCosTheta), \(variantThicknessNm), \(filmIndex)).g;
        #endif
        #if VC_GHOST
            o.b = vc_ghostFade(\(variantAge), 1.0, \(variantCurve));
        #endif
            color = vec4(clamp(o, 0.0, 1.0), 1.0);
        }
        """)
        return lines.joined(separator: "\n")
    }

    /// The three switches VC_RIM, VC_IRIDESCENCE and VC_GHOST ∈ {"0", "1"} give 8 combinations; each combination's
    /// DefineSet expands, compiles and links through FullScreenShaderScene with no error message, and every pixel
    /// equals the twin's value for the enabled branches (0 for disabled ones) within 2 per byte.
    func testEightVariantCombinationsCompileAndMatchTwin() throws {
        let set: ShaderVariantSet = try ShaderVariantSet([
            VariantSwitch(name: "VC_RIM", values: ["0", "1"]),
            VariantSwitch(name: "VC_IRIDESCENCE", values: ["0", "1"]),
            VariantSwitch(name: "VC_GHOST", values: ["0", "1"]),
        ])
        XCTAssertEqual(set.combinations.count, 8)
        var keys: Set<String> = []
        for combination in set.combinations { keys.insert(combination.key) }
        XCTAssertEqual(keys.count, 8, "combination keys are unique")

        let a: Double = Self.variantRimAngle
        let rim: Double = try SurfaceShading.rimEmission(normal: SIMD3<Double>(sin(a), 0, cos(a)),
                                                         toViewer: SIMD3<Double>(0, 0, 1), power: 2, intensity: 1)
        let film: SIMD3<Double> = try SurfaceShading.thinFilm(cosTheta: Self.variantCosTheta,
                                                              thicknessNm: Self.variantThicknessNm,
                                                              filmIndex: Self.filmIndex)
        let ghost: Double = try SurfaceShading.ghostFade(age: Self.variantAge, life: 1, curve: Self.variantCurve)

        for combination in set.combinations {
            let defines: [String: String] = combination.defines.defines
            XCTAssertEqual(combination.defines.lines.count, 3, combination.key)
            let rimOn: Bool = defines["VC_RIM"] == "1"
            let filmOn: Bool = defines["VC_IRIDESCENCE"] == "1"
            let ghostOn: Bool = defines["VC_GHOST"] == "1"
            let want: SIMD3<Double> = SIMD3<Double>(rimOn ? rim : 0, filmOn ? film.y : 0, ghostOn ? ghost : 0)
            let source: String = Self.variantFragment(defineLines: combination.defines.lines)
            let error: Int = try maxError(fragment: source, name: "variant-\(combination.key)") { _, _ in want }
            XCTAssertLessThanOrEqual(error, Self.toleranceBytes, combination.key)
        }
    }

    /// Refusal before compilation. VariantSwitch validates each value only as a single-line define value of at most
    /// 256 characters, so the token "2" itself is accepted; the closed list is what keeps it out: a set built with
    /// {"0", "1"} never yields `VC_RIM=2`. The refusals that exist are checked: a duplicated value, a value with a
    /// line break, a reserved name, an empty value list and a duplicated switch.
    func testVariantSwitchRefusesInvalidValuesBeforeCompilation() throws {
        let set: ShaderVariantSet = try ShaderVariantSet([
            VariantSwitch(name: "VC_RIM", values: ["0", "1"]),
            VariantSwitch(name: "VC_IRIDESCENCE", values: ["0", "1"]),
            VariantSwitch(name: "VC_GHOST", values: ["0", "1"]),
        ])
        for combination in set.combinations {
            XCTAssertNotEqual(combination.defines.defines["VC_RIM"], "2", combination.key)
            XCTAssertFalse(combination.key.contains("VC_RIM=2"), combination.key)
        }

        XCTAssertEqual(refusal { _ = try VariantSwitch(name: "VC_RIM", values: ["0", "2", "2"]) },
                       .duplicateValue("VC_RIM", "2"))
        XCTAssertEqual(refusal { _ = try VariantSwitch(name: "VC_RIM", values: ["0", "2\n#define VC_GHOST 1"]) },
                       .define(.invalidValue("VC_RIM")))
        XCTAssertEqual(refusal { _ = try VariantSwitch(name: "GL_VC_RIM", values: ["0", "1"]) },
                       .define(.reservedName("GL_VC_RIM")))
        XCTAssertEqual(refusal { _ = try VariantSwitch(name: "VC_RIM", values: []) }, .noValues("VC_RIM"))
        let duplicated: VariantError? = refusal {
            _ = try ShaderVariantSet([
                VariantSwitch(name: "VC_RIM", values: ["0", "1"]),
                VariantSwitch(name: "VC_RIM", values: ["0", "2"]),
            ])
        }
        XCTAssertEqual(duplicated, .duplicateSwitch("VC_RIM"))
    }

    /// The VariantError thrown by `body`, or nil when it does not throw.
    /// The `VariantError` thrown by `body`, or nil when it throws nothing or another error type.
    func refusal(_ body: () throws -> Void) -> VariantError? {
        do {
            try body()
            return nil
        } catch {
            return error as? VariantError
        }
    }
}
