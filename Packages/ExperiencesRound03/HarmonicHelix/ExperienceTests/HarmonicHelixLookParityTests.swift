// HarmonicHelixLookParityTests — feature R03-G01-05 T-R03G0105-007 (agent D) (FR-R03G0105-001, FR-R03G0105-003;
// SC-R03G0105-001; US1 AC2; research D6; contracts/look.md). The GLSL shading function `hh_shade` of
// `HarmonicHelixShaders.shadingFunction` equals its CPU twin `HelixShading.shade` within 2/255 per channel:
//   - a 64 × 64 grid per part class (spiral with role spiral(0), ring with role ring, matte with role volume) at
//     the tier-0 look, plus the ring at the tier-3 look (iridescence off). Cell (x, y): normal angle a = π/2 · x/63,
//     view angle b = π/2 · y/63, n = (sin a, 0, cos a), v = (0, sin b, cos b); the shader derives the cell from
//     `gl_FragCoord` exactly like the CPU loop. Every cell is compared; each grid prints
//     `PROBE look-parity <class> <maxError>` and leaves 0 leaked GPU objects after destroy.
//   - `HelixColorRole.linear` equals `HarmonicHelixGeometryDrawing.color(_:)` for every role (within 1e-12).
// `FullScreenShaderScene` binds only float `u_<name>` parameters, and the look uniforms are vec2/vec3, so the grid is
// drawn by a small full-screen scene of this file that compiles the same way (FullScreenShaderScene.vertexSource,
// the VisualCore include library) and binds the look with `HarmonicHelixShaders.setLookUniforms`.
#if os(iOS)
import CVisualCoreGL
import Foundation
import HarmonicHelixScene
import Testing
import UIKit
import VisualCoreMath
import VisualCoreRendering
@testable import HarmonicHelixExperience

/// A full-screen pass of one fragment with the look uniforms and `u_resolution` bound (test only).
@MainActor final class HarmonicHelixLookParityScene: RenderScene {
    let fragment: String
    let name: String
    let look: HelixLook
    private(set) var errorMessage: String?
    private var program: ShaderProgram?
    private var size: SIMD2<Float> = SIMD2<Float>(1, 1)

    init(fragment: String, name: String, look: HelixLook) {
        self.fragment = fragment
        self.name = name
        self.look = look
    }

    func setup(_ context: RenderContext) throws {
        size = SIMD2<Float>(Float(max(1, context.pixelWidth)), Float(max(1, context.pixelHeight)))
        do {
            program = try context.resources.program(vertex: FullScreenShaderScene.vertexSource, fragment: fragment,
                                                    library: ShaderBundle.visualCoreIncludes,
                                                    vertexName: "fullscreen.vert", fragmentName: name)
            errorMessage = nil
        } catch let ShaderError.compile(diagnostics) {
            errorMessage = diagnostics.first.map { "\($0.file):\($0.line): \($0.message)" } ?? "\(name): compile"
        } catch {
            errorMessage = "\(name): \(error)"
        }
    }

    func resize(_ context: RenderContext) {
        size = SIMD2<Float>(Float(max(1, context.pixelWidth)), Float(max(1, context.pixelHeight)))
    }

    func render(_ context: RenderContext, frame: FrameInfo) throws {
        guard let program else {
            vcglClearColor(0, 0, 0, 1)
            vcglClear(GLbitfield(GL_COLOR_BUFFER_BIT))
            return
        }
        program.use()
        program.set("u_resolution", size)
        HarmonicHelixShaders.setLookUniforms(program, look: look)
        vcglDrawArrays(GLenum(GL_TRIANGLES), 0, 3)
    }

    func teardown(_ context: RenderContext) {
        if let program { context.resources.release(program) }
        program = nil
    }
}

@Suite(.serialized) @MainActor struct HarmonicHelixLookParityTests {
    /// Cells per side.
    static let grid: Int = 64
    /// The largest allowed difference between a GPU byte and round(twin × 255).
    static let toleranceBytes: Int = 2

    /// One parity case: a printed name, the part class, its role colour (linear RGB) and the look tier.
    struct ParityCase: Sendable {
        let name: String
        let partClass: HelixPartClass
        let role: SIMD3<Double>
        let tier: Int
    }

    /// The four grids: each class at tier 0, and the ring at tier 3 (iridescence off).
    static let cases: [ParityCase] = [
        ParityCase(name: "spiral", partClass: .spiral, role: HelixColorRole.spiral(0).linear, tier: 0),
        ParityCase(name: "ring", partClass: .ring, role: HelixColorRole.ring.linear, tier: 0),
        ParityCase(name: "matte", partClass: .matte, role: HelixColorRole.volume.linear, tier: 0),
        ParityCase(name: "ring-tier3", partClass: .ring, role: HelixColorRole.ring.linear, tier: 3),
    ]

    /// The normal of grid column `x`: angle π/2 · x/63 about the y axis.
    static func normal(_ x: Int) -> SIMD3<Double> {
        let a: Double = Double.pi / 2 * Double(x) / 63
        return SIMD3<Double>(sin(a), 0, cos(a))
    }

    /// The direction to the viewer of grid row `y`: angle π/2 · y/63 about the x axis.
    static func toViewer(_ y: Int) -> SIMD3<Double> {
        let b: Double = Double.pi / 2 * Double(y) / 63
        return SIMD3<Double>(0, sin(b), cos(b))
    }

    /// The parity fragment of `parityCase`: the shared header and shading function, then a main that derives the
    /// cell from `gl_FragCoord` and writes `hh_shade` of the class, role and the cell's normal and view.
    static func fragment(_ parityCase: ParityCase) -> String {
        let role: SIMD3<Double> = parityCase.role
        let roleLiteral: String = "vec3(\(role.x), \(role.y), \(role.z))"
        let halfPi: Double = Double.pi / 2
        let main: String = """
        uniform vec2 u_resolution;
        out vec4 color;
        void main() {
            vec2 cell = floor(gl_FragCoord.xy * \(Double(grid)) / u_resolution);
            float a = \(halfPi) * cell.x / 63.0;
            float b = \(halfPi) * cell.y / 63.0;
            vec3 n = vec3(sin(a), 0.0, cos(a));
            vec3 v = vec3(0.0, sin(b), cos(b));
            vec3 o = hh_shade(\(parityCase.partClass.rawValue), \(roleLiteral), n, v);
            color = vec4(clamp(o, 0.0, 1.0), 1.0);
        }
        """
        return HarmonicHelixShaders.header + "\n" + HarmonicHelixShaders.shadingFunction + "\n" + main
    }

    /// Draws `scene` into a 64 × 64 point view; returns the RGBA8 pixels (bottom row first) and the pixel size,
    /// after checking for no host error and no leaked GPU object.
    static func render(_ scene: HarmonicHelixLookParityScene,
                       name: String) throws -> (pixels: [UInt8], width: Int, height: Int) {
        let host: RenderHost = try RenderHost(scene: scene)
        host.view.frame = CGRect(x: 0, y: 0, width: grid, height: grid)
        host.view.layoutIfNeeded()
        let drawn: Bool = host.renderOneFrame(present: false)
        #expect(drawn, "\(name): frame drawn")
        #expect(scene.errorMessage == nil, "\(name): \(scene.errorMessage ?? "")")
        let pixels: [UInt8] = host.readPixels()
        let size: (width: Int, height: Int) = host.pixelSize
        host.destroy()
        #expect(host.resources.stats.leaked == 0, "\(name): leaked GPU objects")
        return (pixels, size.width, size.height)
    }

    /// The expected bytes of every cell, row-major from cell row 0 (the bottom row, as `gl_FragCoord`).
    static func expectedTable(_ parityCase: ParityCase, look: HelixLook) -> [SIMD3<Int>] {
        var table: [SIMD3<Int>] = [SIMD3<Int>](repeating: .zero, count: grid * grid)
        for cy in 0..<grid {
            let v: SIMD3<Double> = toViewer(cy)
            for cx in 0..<grid {
                let shaded: SIMD3<Double> = HelixShading.shade(parityCase.partClass, role: parityCase.role,
                                                               normal: normal(cx), toViewer: v, look: look)
                var bytes: SIMD3<Int> = .zero
                for c in 0..<3 { bytes[c] = Int((min(max(shaded[c], 0), 1) * 255).rounded()) }
                table[cy * grid + cx] = bytes
            }
        }
        return table
    }

    // MARK: - T-R03G0105-007

    @Test func shadingMatchesTheTwinOnEveryCell() throws {
        for parityCase in Self.cases {
            let look: HelixLook = try HelixLookTable.standard.look(tier: parityCase.tier)
            let scene: HarmonicHelixLookParityScene = HarmonicHelixLookParityScene(
                fragment: Self.fragment(parityCase), name: "hh-parity-\(parityCase.name).frag", look: look)
            let (pixels, w, h) = try Self.render(scene, name: parityCase.name)
            let covered: Bool = w * h >= Self.grid * Self.grid && pixels.count == w * h * 4
            #expect(covered, "\(parityCase.name): \(w) × \(h) pixels, \(pixels.count) bytes")
            guard covered else { continue }
            let table: [SIMD3<Int>] = Self.expectedTable(parityCase, look: look)
            var worst: Int = 0
            var cellsSeen: Set<Int> = []
            for y in 0..<h {
                let cy: Int = Int(((Double(y) + 0.5) * Double(Self.grid) / Double(h)).rounded(.down))
                for x in 0..<w {
                    let cx: Int = Int(((Double(x) + 0.5) * Double(Self.grid) / Double(w)).rounded(.down))
                    let cell: Int = cy * Self.grid + cx
                    cellsSeen.insert(cell)
                    let want: SIMD3<Int> = table[cell]
                    let i: Int = (y * w + x) * 4
                    for c in 0..<3 { worst = max(worst, abs(Int(pixels[i + c]) - want[c])) }
                }
            }
            print("PROBE look-parity \(parityCase.name) \(worst)")
            #expect(cellsSeen.count == Self.grid * Self.grid, "\(parityCase.name): every cell is compared")
            #expect(worst <= Self.toleranceBytes, "\(parityCase.name): max error \(worst)/255")
        }
    }

    @Test func colourRolesEqualTheUnlitDrawing() {
        let roles: [HelixColorRole] = [.spiral(0), .spiral(1), .spiral(2), .ring, .volume, .marker]
        for role in roles {
            let linear: SIMD3<Double> = role.linear
            let drawn: Vec4 = HarmonicHelixGeometryDrawing.color(role)
            let delta: Double = max(abs(linear.x - drawn.x), max(abs(linear.y - drawn.y), abs(linear.z - drawn.z)))
            #expect(delta <= 1e-12, "\(role): linear \(linear) vs drawing (\(drawn.x), \(drawn.y), \(drawn.z))")
        }
    }
}
#endif
