// LightingParityTests — feature R03-G02-05 T-R03G0205-006 (FR-R03G0205-001, FR-R03G0205-004; research D6;
// contracts/look.md): vc/lighting.glsl equals the CPU twin LitShading. Following SurfaceShaderParityTests, a 64 × 64
// grid of cells derives each cell's inputs from its (x, y) by a formula shared by the shader and the twin: the normal
// is (sin a, 0, cos a) with a = π/2 · x/63 and the view (0, sin b, cos b) with b = π/2 · y/63. Four frames are drawn
// through FullScreenShaderScene: the base term, the specular term, the encoded lit colour (role · base + specular,
// luminance-capped at 0.25 from row 32) and the zero guards (normal zero for x < 32, view zero for y < 32). Every GPU
// byte is compared with round(twin × 255) within 2 per channel, no GPU object is left after destroy, and the test
// prints one `PROBE lighting-parity <maxError>` line with the largest error over the four frames.
import XCTest
import VisualCoreShaderSource
@testable import VisualCoreRendering

@MainActor
final class LightingParityTests: XCTestCase {
    /// Cells per side.
    static let grid: Int = 64
    /// The largest allowed difference between the GPU byte and the rounded CPU value.
    static let toleranceBytes: Int = 2
    /// The surface colour of the lit frames (linear RGB).
    static let role: SIMD3<Double> = SIMD3<Double>(0.9, 0.4, 0.2)
    /// The luminance cap of the capped rows.
    static let cap: Double = 0.25

    /// The light of every frame: a tilted key, a dim blue hemisphere and a medium highlight. The base stays below 1
    /// (ambient ≤ 0.18 plus key ≤ 0.6), so the base frame is compared without clamping.
    static func light() throws -> LitLight {
        try LitLight(keyLight: SIMD3<Double>(0.3, 0.2, 0.9), keyIntensity: 0.6,
                     ambientSky: SIMD3<Double>(0.10, 0.12, 0.18), ambientGround: SIMD3<Double>(0.03, 0.03, 0.05),
                     specularPower: 16, specularIntensity: 0.8)
    }

    /// The normal of column x: (sin a, 0, cos a), a = π/2 · x/63.
    static func normal(_ x: Int) -> SIMD3<Double> {
        let a: Double = Double.pi / 2 * Double(x) / 63
        return SIMD3<Double>(sin(a), 0, cos(a))
    }

    /// The view direction of row y: (0, sin b, cos b), b = π/2 · y/63.
    static func view(_ y: Int) -> SIMD3<Double> {
        let b: Double = Double.pi / 2 * Double(y) / 63
        return SIMD3<Double>(0, sin(b), cos(b))
    }

    /// A GLSL `vec3(…)` literal of `v`.
    static func glsl(_ v: SIMD3<Double>) -> String {
        "vec3(\(v.x), \(v.y), \(v.z))"
    }

    /// A fragment that computes `cell`, the grid normal `n`, the grid view `v` and the light constants, runs `body`
    /// (which assigns `vec3 o`) and writes `o` clamped to 0…1.
    static func fragment(_ body: String, light: LitLight) -> String {
        """
        precision highp float;
        #include "vc/color.glsl"
        #include "vc/lighting.glsl"
        uniform vec2 u_resolution;
        out vec4 color;
        void main() {
            vec2 cell = floor(gl_FragCoord.xy * \(Double(grid)) / u_resolution);
            float a = \(Double.pi / 2) * cell.x / 63.0;
            float b = \(Double.pi / 2) * cell.y / 63.0;
            vec3 n = vec3(sin(a), 0.0, cos(a));
            vec3 v = vec3(0.0, sin(b), cos(b));
            vec3 keyLight = \(glsl(light.keyLight));
            float keyIntensity = \(light.keyIntensity);
            vec3 sky = \(glsl(light.ambientSky));
            vec3 ground = \(glsl(light.ambientGround));
            float specPower = \(light.specularPower);
            float specIntensity = \(light.specularIntensity);
            vec3 role = \(glsl(role));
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
        print("LightingParityTests \(name): max error \(worst)/255")
        return worst
    }

    /// The four frames equal the twin within 2/255; prints `PROBE lighting-parity <maxError>`.
    func testLightingMatchesTwin() throws {
        let light: LitLight = try Self.light()
        let role: SIMD3<Double> = Self.role
        let cap: Double = Self.cap
        var worst: Int = 0

        // Base: linear, below 1 on the whole grid.
        let baseBody: String = "    o = vc_litBase(n, v, keyLight, keyIntensity, sky, ground);"
        let base: Int = try maxError(fragment: Self.fragment(baseBody, light: light), name: "lighting-base") { x, y in
            LitShading.base(normal: Self.normal(x), toViewer: Self.view(y), light: light)
        }
        XCTAssertLessThanOrEqual(base, Self.toleranceBytes, "base")
        worst = max(worst, base)

        // Specular: one channel value in every channel.
        let specBody: String = "    o = vec3(vc_litSpecular(n, v, keyLight, specPower, specIntensity));"
        let specFragment: String = Self.fragment(specBody, light: light)
        let spec: Int = try maxError(fragment: specFragment, name: "lighting-specular") { x, y in
            let s: Double = LitShading.specular(normal: Self.normal(x), toViewer: Self.view(y), light: light)
            return SIMD3<Double>(s, s, s)
        }
        XCTAssertLessThanOrEqual(spec, Self.toleranceBytes, "specular")
        worst = max(worst, spec)

        // Lit colour: role · base + specular, capped from row 32, then encoded.
        let litBody: String = """
            vec3 c = role * vc_litBase(n, v, keyLight, keyIntensity, sky, ground)
                + vec3(vc_litSpecular(n, v, keyLight, specPower, specIntensity));
            if (cell.y >= 32.0) { c = vc_capLuminance(c, \(cap)); }
            o = vc_srgbEncode(c);
        """
        let lit: Int = try maxError(fragment: Self.fragment(litBody, light: light), name: "lighting-lit") { x, y in
            let n: SIMD3<Double> = Self.normal(x)
            let v: SIMD3<Double> = Self.view(y)
            var c: SIMD3<Double> = role * LitShading.base(normal: n, toViewer: v, light: light)
            c += SIMD3<Double>(repeating: LitShading.specular(normal: n, toViewer: v, light: light))
            if y >= 32 { c = LitShading.capLuminance(c, cap: cap) }
            return LitShading.encode(c)
        }
        XCTAssertLessThanOrEqual(lit, Self.toleranceBytes, "lit")
        worst = max(worst, lit)

        // Zero guards: the normal is zero for x < 32 and the view zero for y < 32; no NaN reaches the frame.
        let zeroBody: String = """
            vec3 zn = cell.x < 32.0 ? vec3(0.0) : n;
            vec3 zv = cell.y < 32.0 ? vec3(0.0) : v;
            vec3 c = role * vc_litBase(zn, zv, keyLight, keyIntensity, sky, ground)
                + vec3(vc_litSpecular(zn, zv, keyLight, specPower, specIntensity));
            o = vc_srgbEncode(c);
        """
        let zero: Int = try maxError(fragment: Self.fragment(zeroBody, light: light), name: "lighting-zero") { x, y in
            let n: SIMD3<Double> = x < 32 ? .zero : Self.normal(x)
            let v: SIMD3<Double> = y < 32 ? .zero : Self.view(y)
            var c: SIMD3<Double> = role * LitShading.base(normal: n, toViewer: v, light: light)
            c += SIMD3<Double>(repeating: LitShading.specular(normal: n, toViewer: v, light: light))
            return LitShading.encode(c)
        }
        XCTAssertLessThanOrEqual(zero, Self.toleranceBytes, "zero guards")
        worst = max(worst, zero)

        print("PROBE lighting-parity \(worst)")
    }

    /// The include is part of the VisualCore library and compiles alone through FullScreenShaderScene.
    func testLightingIncludeIsBundled() throws {
        XCTAssertTrue(ShaderBundle.visualCoreIncludes.contains("vc/lighting.glsl"))
        let source: String = """
        precision highp float;
        #include "vc/lighting.glsl"
        #include "vc/lighting.glsl"
        out vec4 color;
        void main() {
            vec3 c = vc_capLuminance(vc_litBase(vec3(0.0, 0.0, 1.0), vec3(0.0, 0.0, 1.0), vec3(0.0, 0.0, 1.0), 0.5,
                                                vec3(0.2), vec3(0.1)), 0.25);
            color = vec4(c + vec3(vc_litSpecular(vec3(0.0), vec3(0.0), vec3(0.0, 0.0, 1.0), 8.0, 1.0)), 1.0);
        }
        """
        _ = try render(source, name: "lighting-include")
    }
}
