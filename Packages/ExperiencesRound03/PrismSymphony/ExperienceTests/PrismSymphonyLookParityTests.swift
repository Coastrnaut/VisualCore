// PrismSymphonyLookParityTests — feature R03-G03-05 T-R03G0305-015 (agent G) (FR-R03G0305-001, FR-R03G0305-006;
// SC-R03G0305-001; US1 AC2; research D4; contracts/look.md). The GLSL shading function `ps_shade` of
// `PrismSymphonyShaders.shadingFunction` equals its CPU twin `PrismShading.shade` within 2/255 per channel:
//   - a 64 × 64 grid per case at the tier-0 look: the voice at fractional hue steps 0, 3.5 and 7 (uv.x = step ÷ 12)
//     and beats 0 and 30; the prism glass; the ring sounded with a chord colour and unsounded; the link; plus the prism
//     at the tier-3 look (iridescence off). Cell (x, y): normal angle a = π/2 · x/63, view angle b = π/2 · y/63,
//     n = (sin a, 0, cos a), v = (0, sin b, cos b), world x = 0.075 · (x + y) (0 … 9.45, about four wave lengths, so
//     the travelling wave is exercised); the shader derives the cell from `gl_FragCoord` exactly like the CPU loop.
//     Every cell is compared; each grid prints `PROBE look-parity <class> <maxError>` and leaves 0 leaked GPU objects
//     after destroy.
//   - `PrismColorRole.linear` equals `PrismSymphonyGeometryDrawing.color(_:)` for every role (within 1e-12).
//   - highlightMatchesTheTwinOnEveryCell (R03-G03-06 T-R03G0306-022, agent F; FR-R03G0306-006; SC-R03G0306-007;
//     research D5): the same grid for the highlighted prism (tiers 0 and 3) and the highlighted ring, sounded and
//     unsounded, with h = `PrismSymphonyInputSettings.standard.highlightGain` (0.5) passed as the tenth argument of
//     `ps_shade`, within 2/255 of `PrismShading.shade(…, highlight: 0.5)`; the twin's highlight changes some cells of
//     every case. Each grid prints `PROBE look-parity <name> <maxError>`. The eleven R03-G03-05 cases are unchanged:
//     they still call the nine-argument `ps_shade` (h = 0.0) and compare with the twin at its default highlight 0.
// `FullScreenShaderScene` binds only float `u_<name>` parameters, and the look uniforms are vec3, so the grid is drawn
// by a small full-screen scene of this file that compiles the same way (FullScreenShaderScene.vertexSource, the
// VisualCore include library) and binds the look with `PrismSymphonyShaders.setLookUniforms` (the pattern of Ripple
// Clockwork's parity test, R03-G02-05). The beat, sounded flag and chord colour are literals of the test fragment, so
// the per-draw uniforms of the lit drawing are not needed here.
//   - parityGridsMatchTheTwinAtEveryTier (R03-G03-09 T-R03G0309-016, agent H; FR-R03G0309-005; SC-R03G0309-003;
//     analysis amendment A4): 16 grids, the voice (uv.x = 3.5 ÷ 12), the prism, the sounded ring (chord `chord`) and
//     the link, each at beat 0 and at the tier-0 … 3 looks of `PrismLookTable.standard`, 64 × 64 cells; every cell is
//     compared with the shared `ParityGrid.worstError` and stays within `toleranceBytes` (2/255). One host draws all
//     16 grids (each scene replaces the previous one), then is destroyed with no leaked GPU object. Each grid prints
//     `PROBE parity-grid <class> t<tier> <worst>`. The unsounded ring stays in the R03-G03-05 cases above (A4).
#if os(iOS)
import CVisualCoreGL
import Foundation
import PrismSymphonyScene
import Testing
import UIKit
import VisualCoreMath
import VisualCoreParameters
import VisualCoreRendering
import VisualCoreTestSupport
@testable import PrismSymphonyExperience

/// A full-screen pass of one fragment with the look uniforms and `u_resolution` bound (test only).
@MainActor final class PrismSymphonyLookParityScene: RenderScene {
    let fragment: String
    let name: String
    let look: PrismLook
    let partClass: PrismPartClass
    private(set) var errorMessage: String?
    private var program: ShaderProgram?
    private var size: SIMD2<Float> = SIMD2<Float>(1, 1)

    init(fragment: String, name: String, look: PrismLook, partClass: PrismPartClass) {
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
        PrismSymphonyShaders.setLookUniforms(program, look: look, partClass: partClass)
        vcglDrawArrays(GLenum(GL_TRIANGLES), 0, 3)
    }

    func teardown(_ context: RenderContext) {
        if let program { context.resources.release(program) }
        program = nil
    }
}

@Suite(.serialized) @MainActor struct PrismSymphonyLookParityTests {
    /// Cells per side.
    static let grid: Int = 64
    /// The largest allowed difference between a GPU byte and round(twin × 255).
    static let toleranceBytes: Int = 2
    /// The world x of cell (x, y) is `xStep` · (x + y).
    static let xStep: Double = 0.075

    /// One parity case: a printed name, the part class, its role colour (linear RGB), the voice's uv.x (fractional
    /// hue step ÷ 12), the beat, the ring's sounded flag and chord colour (linear RGB), the look tier and the selection
    /// highlight h (R03-G03-06; 0 for the R03-G03-05 cases, whose fragment then calls the nine-argument `ps_shade`).
    struct ParityCase: Sendable {
        let name: String
        let partClass: PrismPartClass
        let role: SIMD3<Double>
        let uvx: Double
        let beat: Int
        let sounded: Bool
        let chord: SIMD3<Double>
        let tier: Int
        var highlight: Double = 0
    }

    /// The sounded ring's chord colour: the OKLab mean of the hue-wheel colours of steps 0, 4 and 7 (a major triad),
    /// computed with the shared `PerceptualColor` so the case uses a real chord colour.
    static let chord: SIMD3<Double> = {
        let wheel: HueWheel = HueWheel.z12
        var sum: SIMD3<Double> = .zero
        for step in [0.0, 4.0, 7.0] {
            sum += PerceptualColor.oklab(fromLinear: wheel.linear(step: step))
        }
        return PerceptualColor.linear(fromOklab: sum / 3)
    }()

    /// The eleven grids (see the file header).
    static let cases: [ParityCase] = {
        var out: [ParityCase] = []
        let voiceRole: SIMD3<Double> = PrismColorRole.voiceA.linear
        for step in [0.0, 3.5, 7.0] {
            for beat in [0, 30] {
                out.append(ParityCase(name: "voice-h\(step)-b\(beat)", partClass: .voice, role: voiceRole,
                                      uvx: step / 12, beat: beat, sounded: false, chord: .zero, tier: 0))
            }
        }
        out.append(ParityCase(name: "prism", partClass: .prism, role: PrismColorRole.prism.linear, uvx: 0, beat: 0,
                              sounded: false, chord: .zero, tier: 0))
        out.append(ParityCase(name: "ring-sounded", partClass: .ring, role: PrismColorRole.ring.linear, uvx: 0,
                              beat: 30, sounded: true, chord: chord, tier: 0))
        out.append(ParityCase(name: "ring-unsounded", partClass: .ring, role: PrismColorRole.ring.linear, uvx: 0,
                              beat: 30, sounded: false, chord: chord, tier: 0))
        out.append(ParityCase(name: "link", partClass: .link, role: PrismColorRole.link.linear, uvx: 0, beat: 0,
                              sounded: false, chord: .zero, tier: 0))
        out.append(ParityCase(name: "prism-tier3", partClass: .prism, role: PrismColorRole.prism.linear, uvx: 0,
                              beat: 0, sounded: false, chord: .zero, tier: 3))
        return out
    }()

    /// The highlighted grids of R03-G03-06 (see the file header): h = the standard highlight gain.
    static let highlightCases: [ParityCase] = {
        let h: Double = PrismSymphonyInputSettings.standard.highlightGain
        let glass: SIMD3<Double> = PrismColorRole.prism.linear
        let ring: SIMD3<Double> = PrismColorRole.ring.linear
        return [
            ParityCase(name: "prism-highlight", partClass: .prism, role: glass, uvx: 0, beat: 0, sounded: false,
                       chord: .zero, tier: 0, highlight: h),
            ParityCase(name: "prism-highlight-tier3", partClass: .prism, role: glass, uvx: 0, beat: 0,
                       sounded: false, chord: .zero, tier: 3, highlight: h),
            ParityCase(name: "ring-sounded-highlight", partClass: .ring, role: ring, uvx: 0, beat: 30, sounded: true,
                       chord: chord, tier: 0, highlight: h),
            ParityCase(name: "ring-unsounded-highlight", partClass: .ring, role: ring, uvx: 0, beat: 30,
                       sounded: false, chord: chord, tier: 0, highlight: h),
        ]
    }()

    /// The `PS_CLASS` code of `partClass` (research D4): 0 voice, 1 prism, 2 ring, 3 link.
    static func classCode(_ partClass: PrismPartClass) -> Int {
        switch partClass {
        case .voice: return 0
        case .prism: return 1
        case .ring: return 2
        case .link: return 3
        }
    }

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
    /// cell from `gl_FragCoord` and writes `ps_shade` of the class, role, the cell's normal, view and world x, the
    /// case's uv.x, beat, sounded flag and chord colour, plus the highlight as a tenth argument when it is not 0.
    static func fragment(_ parityCase: ParityCase) -> String {
        let halfPi: String = literal(Double.pi / 2)
        var arguments: String = "\(classCode(parityCase.partClass)), \(vec3Literal(parityCase.role)), n, v, "
            + "\(literal(parityCase.uvx)), x, \(literal(Double(parityCase.beat))), "
            + "\(parityCase.sounded ? "1.0" : "0.0"), \(vec3Literal(parityCase.chord))"
        if parityCase.highlight != 0 { arguments += ", \(literal(parityCase.highlight))" }
        let main: String = """
        uniform vec2 u_resolution;
        out vec4 color;
        void main() {
            vec2 cell = floor(gl_FragCoord.xy * \(literal(Double(grid))) / u_resolution);
            float a = \(halfPi) * cell.x / 63.0;
            float b = \(halfPi) * cell.y / 63.0;
            vec3 n = vec3(sin(a), 0.0, cos(a));
            vec3 v = vec3(0.0, sin(b), cos(b));
            float x = \(literal(xStep)) * (cell.x + cell.y);
            vec3 o = ps_shade(\(arguments));
            color = vec4(clamp(o, 0.0, 1.0), 1.0);
        }
        """
        return PrismSymphonyShaders.header + "\n" + PrismSymphonyShaders.shadingFunction + "\n" + main
    }

    /// Draws `scene` into a 64 × 64 point view; returns the RGBA8 pixels (bottom row first) and the pixel size,
    /// after checking for no host error and no leaked GPU object.
    static func render(_ scene: PrismSymphonyLookParityScene,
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
    static func expectedTable(_ parityCase: ParityCase, look: PrismLook) -> [SIMD3<Int>] {
        var table: [SIMD3<Int>] = [SIMD3<Int>](repeating: .zero, count: grid * grid)
        for cy in 0..<grid {
            let v: SIMD3<Double> = toViewer(cy)
            for cx in 0..<grid {
                let x: Double = xStep * Double(cx + cy)
                let shaded: SIMD3<Double> = PrismShading.shade(parityCase.partClass, role: parityCase.role,
                                                               normal: normal(cx), toViewer: v, look: look,
                                                               uvx: parityCase.uvx, x: x, beat: parityCase.beat,
                                                               sounded: parityCase.sounded,
                                                               chord: parityCase.chord,
                                                               highlight: parityCase.highlight)
                var bytes: SIMD3<Int> = .zero
                for c in 0..<3 { bytes[c] = Int((min(max(shaded[c], 0), 1) * 255).rounded()) }
                table[cy * grid + cx] = bytes
            }
        }
        return table
    }

    /// Draws the grid of `parityCase` and compares every cell with the twin: prints `PROBE look-parity <name>
    /// <maxError>` and expects at most `toleranceBytes`.
    static func compare(_ parityCase: ParityCase) throws {
        let look: PrismLook = try PrismLookTable.standard.tier(parityCase.tier)
        let scene: PrismSymphonyLookParityScene = PrismSymphonyLookParityScene(
            fragment: fragment(parityCase), name: "ps-parity-\(parityCase.name).frag", look: look,
            partClass: parityCase.partClass)
        let (pixels, w, h) = try render(scene, name: parityCase.name)
        let covered: Bool = w * h >= grid * grid && pixels.count == w * h * 4
        #expect(covered, "\(parityCase.name): \(w) × \(h) pixels, \(pixels.count) bytes")
        guard covered else { return }
        let table: [SIMD3<Int>] = expectedTable(parityCase, look: look)
        var worst: Int = 0
        var cellsSeen: Set<Int> = []
        for y in 0..<h {
            let cy: Int = Int(((Double(y) + 0.5) * Double(grid) / Double(h)).rounded(.down))
            for x in 0..<w {
                let cx: Int = Int(((Double(x) + 0.5) * Double(grid) / Double(w)).rounded(.down))
                let cell: Int = cy * grid + cx
                cellsSeen.insert(cell)
                let want: SIMD3<Int> = table[cell]
                let i: Int = (y * w + x) * 4
                for c in 0..<3 { worst = max(worst, abs(Int(pixels[i + c]) - want[c])) }
            }
        }
        print("PROBE look-parity \(parityCase.name) \(worst)")
        #expect(cellsSeen.count == grid * grid, "\(parityCase.name): every cell is compared")
        #expect(worst <= toleranceBytes, "\(parityCase.name): max error \(worst)/255")
    }

    /// The cells of `parityCase` whose twin output differs from the same case without a highlight.
    static func raisedCells(_ parityCase: ParityCase, look: PrismLook) -> Int {
        var raised: Int = 0
        for cy in 0..<grid {
            let v: SIMD3<Double> = toViewer(cy)
            for cx in 0..<grid {
                let x: Double = xStep * Double(cx + cy)
                let lit: SIMD3<Double> = PrismShading.shade(parityCase.partClass, role: parityCase.role,
                                                            normal: normal(cx), toViewer: v, look: look,
                                                            uvx: parityCase.uvx, x: x, beat: parityCase.beat,
                                                            sounded: parityCase.sounded, chord: parityCase.chord,
                                                            highlight: parityCase.highlight)
                let plain: SIMD3<Double> = PrismShading.shade(parityCase.partClass, role: parityCase.role,
                                                              normal: normal(cx), toViewer: v, look: look,
                                                              uvx: parityCase.uvx, x: x, beat: parityCase.beat,
                                                              sounded: parityCase.sounded, chord: parityCase.chord)
                if lit != plain { raised += 1 }
            }
        }
        return raised
    }

    // MARK: - T-R03G0305-015

    @Test func shadingMatchesTheTwinOnEveryCell() throws {
        for parityCase in Self.cases {
            #expect(parityCase.highlight == 0, "\(parityCase.name): the R03-G03-05 cases carry no highlight")
            try Self.compare(parityCase)
        }
    }

    // MARK: - T-R03G0306-022 highlight parity (SC-R03G0306-007)

    @Test func highlightMatchesTheTwinOnEveryCell() throws {
        let gain: Double = PrismSymphonyInputSettings.standard.highlightGain
        #expect(gain == 0.5, "the standard highlight gain is 0.5: \(gain)")
        let uniform: String = PrismSymphonyShaders.highlightUniform
        #expect(PrismSymphonyShaders.shadingFunction.contains("uniform float \(uniform);"),
                "the shading function declares \(uniform)")
        for partClass in [PrismPartClass.prism, PrismPartClass.ring] {
            #expect(PrismSymphonyShaders.fragment(partClass: partClass).contains(uniform),
                    "the \(partClass) program passes \(uniform)")
        }
        for parityCase in Self.highlightCases {
            let look: PrismLook = try PrismLookTable.standard.tier(parityCase.tier)
            let raised: Int = Self.raisedCells(parityCase, look: look)
            print("PROBE look-parity-raised \(parityCase.name) \(raised)")
            #expect(raised > 0, "\(parityCase.name): the twin's highlight changes some cells")
            try Self.compare(parityCase)
        }
    }

    @Test func colourRolesEqualTheUnlitDrawing() {
        for role in PrismColorRole.allCases {
            let linear: SIMD3<Double> = role.linear
            let drawn: Vec4 = PrismSymphonyGeometryDrawing.color(role)
            let delta: Double = max(abs(linear.x - drawn.x), max(abs(linear.y - drawn.y), abs(linear.z - drawn.z)))
            #expect(delta <= 1e-12, "\(role): linear \(linear) vs drawing (\(drawn.x), \(drawn.y), \(drawn.z))")
        }
    }

    // MARK: - T-R03G0309-016 the 16 parity grids (FR-R03G0309-005; A4)

    /// The parity classes of the 16 grids: printed name and the case at a tier (beat 0; the ring sounded, A4).
    static let gridClasses: [String] = ["voice", "prism", "ring-sounded", "link"]

    /// The grid case of class `name` at `tier`: the voice at hue step 3.5, the prism glass, the sounded ring with the
    /// chord colour and the link, every one at beat 0 and without a highlight.
    static func gridCase(_ name: String, tier: Int) -> ParityCase? {
        let label: String = "\(name) t\(tier)"
        switch name {
        case "voice":
            return ParityCase(name: label, partClass: .voice, role: PrismColorRole.voiceA.linear, uvx: 3.5 / 12,
                              beat: 0, sounded: false, chord: .zero, tier: tier)
        case "prism":
            return ParityCase(name: label, partClass: .prism, role: PrismColorRole.prism.linear, uvx: 0, beat: 0,
                              sounded: false, chord: .zero, tier: tier)
        case "ring-sounded":
            return ParityCase(name: label, partClass: .ring, role: PrismColorRole.ring.linear, uvx: 0, beat: 0,
                              sounded: true, chord: chord, tier: tier)
        case "link":
            return ParityCase(name: label, partClass: .link, role: PrismColorRole.link.linear, uvx: 0, beat: 0,
                              sounded: false, chord: .zero, tier: tier)
        default:
            return nil
        }
    }

    @Test func parityGridsMatchTheTwinAtEveryTier() throws {
        let tiers: Int = PrismLookTable.standard.tiers.count
        #expect(tiers == 4, "the standard look table has \(tiers) tiers, not 4")
        var host: RenderHost?
        var grids: Int = 0
        do {
            for tier in 0..<tiers {
                let look: PrismLook = try PrismLookTable.standard.tier(tier)
                for className in Self.gridClasses {
                    guard let parityCase = Self.gridCase(className, tier: tier) else {
                        Issue.record("\(className): no parity case")
                        continue
                    }
                    let name: String = parityCase.name
                    let scene: PrismSymphonyLookParityScene = PrismSymphonyLookParityScene(
                        fragment: Self.fragment(parityCase), name: "ps-parity-grid-\(className)-t\(tier).frag",
                        look: look, partClass: parityCase.partClass)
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
                    let covered: Bool = ParityGrid.covers(pixels: pixels, width: size.width, height: size.height,
                                                          grid: Self.grid)
                    #expect(covered, "\(name): \(size.width) × \(size.height) pixels, \(pixels.count) bytes")
                    guard covered else { continue }
                    let table: [SIMD3<Int>] = Self.expectedTable(parityCase, look: look)
                    let result: (worst: Int, cells: Int) = ParityGrid.worstError(
                        pixels: pixels, width: size.width, height: size.height, grid: Self.grid, expected: table)
                    grids += 1
                    print("PROBE parity-grid \(className) t\(tier) \(result.worst)")
                    #expect(result.cells == Self.grid * Self.grid, "\(name): every cell is compared")
                    #expect(result.worst <= Self.toleranceBytes, "\(name): max error \(result.worst)/255")
                }
            }
        } catch {
            host?.destroy()
            throw error
        }
        if let host {
            host.destroy()
            #expect(host.resources.stats.leaked == 0, "parity grids: leaked GPU objects")
        }
        #expect(grids == 16, "\(grids) parity grids compared, not 16")
    }
}
#endif
