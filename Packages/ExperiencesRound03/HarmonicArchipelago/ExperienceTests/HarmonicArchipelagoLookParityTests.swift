// HarmonicArchipelagoLookParityTests — feature R03-G04-05 T-R03G0405-013 (agent F) (FR-R03G0405-001, 002, 006;
// SC-R03G0405-001; US1 AC2; research D3, D4; contracts/look.md). The GLSL shading function `ha_shade` of
// `HarmonicArchipelagoShaders.shadingFunction` equals its CPU twin `ArchipelagoShading.color` within 2/255 per
// channel:
//   - a 64 × 64 grid per case at the tier-0 look: the island rock (uv.x = 0) and crown (uv.x = 1); the held membrane
//     at interference values v = −1, 0 and 1 (uv.x = (v + 1) ÷ 2) and beats 0 and 60; the ghost membrane (v = 0,
//     beat 0); the stone; the storm. Cell (x, y): normal angle a = π/2 · x/63, view angle b = π/2 · y/63,
//     n = (sin a, 0, cos a), v = (0, sin b, cos b), arc fraction uv.y = (x + y) ÷ 126 (0 … 1, four shimmer lengths
//     at 0.25, so the travelling wave is exercised); the shader derives the cell from `gl_FragCoord` exactly like
//     the CPU loop. Every cell is compared; each grid prints `PROBE look-parity <class> <maxError>`. One host draws
//     every grid (each scene replaces the previous one) and is destroyed with 0 leaked GPU objects.
//   - `ArchipelagoColorRole.linear` equals `HarmonicArchipelagoGeometryDrawing.color(_:)` for every role (1e-12).
//   - the look-table digest is 64 lowercase hex digits, stable across reads, printed as `PROBE look-digest <hex>`
//     (the lead pins it, T-R03G0405-022; look-27 and look-26 must print the same value).
// `FullScreenShaderScene` binds only float `u_<name>` parameters, and the look uniforms are vec3, so the grid is drawn
// by a small full-screen scene of this file that compiles the same way (FullScreenShaderScene.vertexSource, the
// VisualCore include library) and binds the look with `HarmonicArchipelagoShaders.setLookUniforms` (the pattern of
// Prism Symphony's and Harmonic Helix's parity tests). The class, role, uv, beat and held flag are literals of the
// test fragment, so the per-draw uniforms of the lit drawing are not needed here.
#if os(iOS)
import CVisualCoreGL
import Foundation
import HarmonicArchipelagoScene
import Testing
import UIKit
import VisualCoreMath
import VisualCoreRendering
@testable import HarmonicArchipelagoExperience

/// A full-screen pass of one fragment with the look uniforms and `u_resolution` bound (test only).
@MainActor final class HarmonicArchipelagoLookParityScene: RenderScene {
    let fragment: String
    let name: String
    let look: ArchipelagoLook
    let partClass: ArchipelagoPartClass
    private(set) var errorMessage: String?
    private var program: ShaderProgram?
    private var size: SIMD2<Float> = SIMD2<Float>(1, 1)

    init(fragment: String, name: String, look: ArchipelagoLook, partClass: ArchipelagoPartClass) {
        self.fragment = fragment
        self.name = name
        self.look = look
        self.partClass = partClass
    }

    func setup(_ context: RenderContext) throws {
        size = SIMD2<Float>(Float(max(1, context.pixelWidth)), Float(max(1, context.pixelHeight)))
        do {
            program = try context.resources.program(vertex: FullScreenShaderScene.vertexSource, fragment: fragment,
                                                    library: ShaderBundle.visualCoreIncludes,
                                                    vertexName: "fullscreen.vert", fragmentName: name)
            errorMessage = nil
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
        HarmonicArchipelagoShaders.setLookUniforms(program, look: look, partClass: partClass)
        vcglDrawArrays(GLenum(GL_TRIANGLES), 0, 3)
    }

    func teardown(_ context: RenderContext) {
        if let program { context.resources.release(program) }
        program = nil
    }
}

@Suite(.serialized) @MainActor struct HarmonicArchipelagoLookParityTests {
    /// Cells per side.
    static let grid: Int = 64
    /// The largest allowed difference between a GPU byte and round(twin × 255).
    static let toleranceBytes: Int = 2
    /// The arc fraction of cell (x, y) is (x + y) ÷ `uvyDivisor` (0 … 1).
    static let uvyDivisor: Double = 126

    /// One parity case: a printed name, the part class, its role colour (linear RGB), the uv.x (crown flag or
    /// (v + 1) ÷ 2), the beat and the membrane's held flag.
    struct ParityCase: Sendable {
        let name: String
        let partClass: ArchipelagoPartClass
        let role: SIMD3<Double>
        let uvx: Double
        let beat: Int
        let held: Bool
    }

    /// The eleven grids (see the file header).
    static let cases: [ParityCase] = {
        var out: [ParityCase] = []
        let island: SIMD3<Double> = ArchipelagoColorRole.island.linear
        let membrane: SIMD3<Double> = ArchipelagoColorRole.membrane.linear
        out.append(ParityCase(name: "island-rock", partClass: .island, role: island, uvx: 0, beat: 0, held: false))
        out.append(ParityCase(name: "island-crown", partClass: .island, role: island, uvx: 1, beat: 0, held: false))
        for value in [-1.0, 0.0, 1.0] {
            for beat in [0, 60] {
                out.append(ParityCase(name: "membrane-held-v\(value)-b\(beat)", partClass: .membrane, role: membrane,
                                      uvx: (value + 1) / 2, beat: beat, held: true))
            }
        }
        out.append(ParityCase(name: "membrane-ghost", partClass: .membrane, role: membrane, uvx: 0.5, beat: 0,
                              held: false))
        out.append(ParityCase(name: "stone", partClass: .stone, role: ArchipelagoColorRole.stone.linear, uvx: 0,
                              beat: 0, held: false))
        out.append(ParityCase(name: "storm", partClass: .storm, role: ArchipelagoColorRole.storm.linear, uvx: 0,
                              beat: 0, held: false))
        return out
    }()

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

    /// A finite `value` as a GLSL float literal with a decimal point.
    static func literal(_ value: Double) -> String {
        let text: String = "\(value)"
        return text.contains(".") || text.contains("e") ? text : text + ".0"
    }

    /// `value` as a GLSL vec3 literal.
    static func vec3Literal(_ value: SIMD3<Double>) -> String {
        "vec3(\(literal(value.x)), \(literal(value.y)), \(literal(value.z)))"
    }

    /// The parity fragment of `parityCase`: the shared header and shading function, then a main that derives the
    /// cell from `gl_FragCoord` and writes `ha_shade` of the class, role, the cell's normal, view and arc fraction,
    /// the case's uv.x, beat and held flag.
    static func fragment(_ parityCase: ParityCase) -> String {
        let halfPi: String = literal(Double.pi / 2)
        let arguments: String = "\(parityCase.partClass.rawValue), \(vec3Literal(parityCase.role)), n, v, "
            + "\(literal(parityCase.uvx)), s, \(literal(Double(parityCase.beat))), "
            + "\(parityCase.held ? "1.0" : "0.0")"
        let main: String = """
        uniform vec2 u_resolution;
        out vec4 color;
        void main() {
            vec2 cell = floor(gl_FragCoord.xy * \(literal(Double(grid))) / u_resolution);
            float a = \(halfPi) * cell.x / 63.0;
            float b = \(halfPi) * cell.y / 63.0;
            vec3 n = vec3(sin(a), 0.0, cos(a));
            vec3 v = vec3(0.0, sin(b), cos(b));
            float s = (cell.x + cell.y) / \(literal(uvyDivisor));
            vec3 o = ha_shade(\(arguments));
            color = vec4(clamp(o, 0.0, 1.0), 1.0);
        }
        """
        return HarmonicArchipelagoShaders.header + "\n" + HarmonicArchipelagoShaders.shadingFunction + "\n" + main
    }

    /// The expected bytes of every cell, row-major from cell row 0 (the bottom row, as `gl_FragCoord`).
    static func expectedTable(_ parityCase: ParityCase, look: ArchipelagoLook) -> [SIMD3<Int>] {
        var table: [SIMD3<Int>] = [SIMD3<Int>](repeating: .zero, count: grid * grid)
        for cy in 0..<grid {
            let v: SIMD3<Double> = toViewer(cy)
            for cx in 0..<grid {
                let s: Double = Double(cx + cy) / uvyDivisor
                let shaded: SIMD3<Double> = ArchipelagoShading.color(parityCase.partClass, role: parityCase.role,
                                                                     normal: normal(cx), toViewer: v, look: look,
                                                                     uvx: parityCase.uvx, uvy: s,
                                                                     beat: parityCase.beat, held: parityCase.held)
                var bytes: SIMD3<Int> = .zero
                for c in 0..<3 { bytes[c] = Int((min(max(shaded[c], 0), 1) * 255).rounded()) }
                table[cy * grid + cx] = bytes
            }
        }
        return table
    }

    /// The largest byte difference of `pixels` from `table` and the number of distinct cells compared (pixel
    /// (x, y) falls in cell ⌊(y + 0.5) · grid / h⌋ · grid + ⌊(x + 0.5) · grid / w⌋).
    static func worstError(_ pixels: [UInt8], width w: Int, height h: Int,
                           table: [SIMD3<Int>]) -> (worst: Int, cells: Int) {
        var worst: Int = 0
        var cellsSeen: Set<Int> = []
        for y in 0..<h {
            let cy: Int = Int(((Double(y) + 0.5) * Double(grid) / Double(h)).rounded(.down))
            for x in 0..<w {
                let cx: Int = Int(((Double(x) + 0.5) * Double(grid) / Double(w)).rounded(.down))
                let cell: Int = cy * grid + cx
                let i: Int = (y * w + x) * 4
                guard cell >= 0, cell < table.count, i + 2 < pixels.count else { continue }
                cellsSeen.insert(cell)
                let want: SIMD3<Int> = table[cell]
                for c in 0..<3 { worst = max(worst, abs(Int(pixels[i + c]) - want[c])) }
            }
        }
        return (worst, cellsSeen.count)
    }

    // MARK: - T-R03G0405-013

    @Test func shadingMatchesTheTwinOnEveryCell() throws {
        let look: ArchipelagoLook = try ArchipelagoLookTable.standard.look(tier: 0)
        var host: RenderHost?
        var grids: Int = 0
        var seenClasses: Set<Int> = []
        do {
            for parityCase in Self.cases {
                let name: String = parityCase.name
                let scene: HarmonicArchipelagoLookParityScene = HarmonicArchipelagoLookParityScene(
                    fragment: Self.fragment(parityCase), name: "ha-parity-\(name).frag", look: look,
                    partClass: parityCase.partClass)
                if let live = host {
                    live.replaceScene(scene)
                } else {
                    let created: RenderHost = try RenderHost(scene: scene)
                    created.view.frame = CGRect(x: 0, y: 0, width: Self.grid, height: Self.grid)
                    created.view.layoutIfNeeded()
                    host = created
                }
                guard let live = host else { continue }
                let drawn: Bool = live.renderOneFrame(present: false)
                #expect(drawn, "\(name): frame drawn")
                #expect(scene.errorMessage == nil, "\(name): \(scene.errorMessage ?? "")")
                #expect(live.lastError == nil, "\(name): \(String(describing: live.lastError))")
                let pixels: [UInt8] = live.readPixels()
                let size: (width: Int, height: Int) = live.pixelSize
                let covered: Bool = size.width * size.height >= Self.grid * Self.grid
                    && pixels.count == size.width * size.height * 4
                #expect(covered, "\(name): \(size.width) × \(size.height) pixels, \(pixels.count) bytes")
                guard covered else { continue }
                let table: [SIMD3<Int>] = Self.expectedTable(parityCase, look: look)
                let result: (worst: Int, cells: Int) = Self.worstError(pixels, width: size.width,
                                                                       height: size.height, table: table)
                grids += 1
                seenClasses.insert(parityCase.partClass.rawValue)
                print("PROBE look-parity \(name) \(result.worst)")
                #expect(result.cells == Self.grid * Self.grid, "\(name): every cell is compared")
                #expect(result.worst <= Self.toleranceBytes, "\(name): max error \(result.worst)/255")
            }
        } catch {
            host?.destroy()
            throw error
        }
        if let host {
            host.destroy()
            #expect(host.resources.stats.leaked == 0, "parity grids: leaked GPU objects")
        }
        #expect(grids == Self.cases.count, "\(grids) parity grids compared, not \(Self.cases.count)")
        #expect(seenClasses == [0, 1, 2, 3], "every part class has a grid: \(seenClasses.sorted())")
    }

    @Test func colourRolesEqualTheUnlitDrawing() {
        for role in ArchipelagoColorRole.allCases {
            let linear: SIMD3<Double> = role.linear
            let drawn: Vec4 = HarmonicArchipelagoGeometryDrawing.color(role)
            let delta: Double = max(abs(linear.x - drawn.x), max(abs(linear.y - drawn.y), abs(linear.z - drawn.z)))
            #expect(delta <= 1e-12, "\(role): linear \(linear) vs drawing (\(drawn.x), \(drawn.y), \(drawn.z))")
        }
    }

    @Test func lookDigestIsPrinted() {
        let digest: String = ArchipelagoLookTable.standard.digest
        print("PROBE look-digest \(digest)")
        let hex: Set<Character> = Set("0123456789abcdef")
        var allHex: Bool = true
        for character in digest where !hex.contains(character) { allHex = false }
        #expect(digest.count == 64 && allHex, "the digest is 64 lowercase hex digits: \(digest)")
        #expect(ArchipelagoLookTable.standard.digest == digest, "the digest is stable across reads")
        #expect(ArchipelagoLookTable.standard.tiers.count == 4, "the standard table has 4 tiers")
    }
}
#endif
