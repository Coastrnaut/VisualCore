// HarmonicArchipelagoLookParityTests — feature R03-G04-05 T-R03G0405-013 (agent F) (FR-R03G0405-001, 002, 006;
// SC-R03G0405-001; US1 AC2; research D3, D4; contracts/look.md), extended by R03-G04-06 T-R03G0406-022 (agent F)
// (FR-R03G0406-006; SC-R03G0406-007; research D5; contracts/interaction.md). The GLSL shading function `ha_shade` of
// `HarmonicArchipelagoShaders.shadingFunction` equals its CPU twin `ArchipelagoShading.color` within 2/255 per
// channel:
//   - a 64 × 64 grid per case at the tier-0 look: the island rock (uv.x = 0) and crown (uv.x = 1); the held membrane
//     at interference values v = −1, 0 and 1 (uv.x = (v + 1) ÷ 2) and beats 0 and 60; the ghost membrane (v = 0,
//     beat 0); the stone; the storm. Cell (x, y): normal angle a = π/2 · x/63, view angle b = π/2 · y/63,
//     n = (sin a, 0, cos a), v = (0, sin b, cos b), arc fraction uv.y = (x + y) ÷ 126 (0 … 1, four shimmer lengths
//     at 0.25, so the travelling wave is exercised); the shader derives the cell from `gl_FragCoord` exactly like
//     the CPU loop. Every cell is compared; each grid prints `PROBE look-parity <class> <maxError>`. One host draws
//     every grid (each scene replaces the previous one) and is destroyed with 0 leaked GPU objects.
//   - selectionMatchesTheTwinOnEveryCell (R03-G04-06): the same grid for the selected island rock and crown, the
//     selected held membrane (v = 0, beats 0 and 60), the selected ghost membrane and the selected stone, with
//     select = `ArchipelagoInputSettings.standard.highlightGain` (0.5) passed as the ninth argument `sel` of
//     `ha_shade`, within 2/255 of `ArchipelagoShading.color(…, select: 0.5)`; the twin's selection changes some cells
//     of every grid (`PROBE look-parity-raised <case> <cells>`). The R03-G04-05 cases above keep their grids and pass
//     sel = 0.0, which the twin's default select 0 matches bit for bit. The shading function declares
//     `uniform float u_select;` and the island, membrane and stone programs pass it.
//   - selectionLiftKeepsTheRoleHue (SC-R03G0406-007, "in the shading twin"): for every selected case the mean linear
//     lift of the twin over the grid (`ArchipelagoShading.linear(…, select: 0.5)` minus `linear(…)`) has an HSV hue
//     within 15° of the case's role colour (the membrane role for the ghost membrane: the lift adds select · role).
//   - `ArchipelagoColorRole.linear` equals `HarmonicArchipelagoGeometryDrawing.color(_:)` for every role (1e-12).
//   - the look-table digest is 64 lowercase hex digits, stable across reads, printed as `PROBE look-digest <hex>`
//     (the lead pins it, T-R03G0405-022; look-27 and look-26 must print the same value).
// `FullScreenShaderScene` binds only float `u_<name>` parameters, and the look uniforms are vec3, so the grid is drawn
// by a small full-screen scene of this file that compiles the same way (FullScreenShaderScene.vertexSource, the
// VisualCore include library) and binds the look with `HarmonicArchipelagoShaders.setLookUniforms` (the pattern of
// Prism Symphony's and Harmonic Helix's parity tests). The class, role, uv, beat, held flag and selection are
// literals of the test fragment, so the per-draw uniforms of the lit drawing (`u_select` included) are not needed
// here; the declared but unused `u_select` keeps its default 0.
#if os(iOS)
import CVisualCoreGL
import Foundation
import HarmonicArchipelagoScene
import Testing
import UIKit
import VisualCoreMath
import VisualCoreRendering
import VisualCoreShaderSource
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
    /// The selection uniform the shading function declares and the island, membrane and stone programs pass
    /// (R03-G04-06 research D5; agent E's `HarmonicArchipelagoShaders`).
    static let selectUniform: String = "u_select"
    /// The largest hue distance of the twin's selection lift from the role hue, degrees (SC-R03G0406-007).
    static let hueTolerance: Double = 15

    /// One parity case: a printed name, the part class, its role colour (linear RGB), the uv.x (crown flag or
    /// (v + 1) ÷ 2), the beat, the membrane's held flag and the selection strength (R03-G04-06; 0 for the
    /// R03-G04-05 cases).
    struct ParityCase: Sendable {
        let name: String
        let partClass: ArchipelagoPartClass
        let role: SIMD3<Double>
        let uvx: Double
        let beat: Int
        let held: Bool
        var select: Double = 0
    }

    /// The eleven grids of R03-G04-05 (see the file header), all unselected.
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

    /// The six selected grids of R03-G04-06 (see the file header): select = the standard highlight gain.
    static let selectionCases: [ParityCase] = {
        let gain: Double = ArchipelagoInputSettings.standard.highlightGain
        let island: SIMD3<Double> = ArchipelagoColorRole.island.linear
        let membrane: SIMD3<Double> = ArchipelagoColorRole.membrane.linear
        let stone: SIMD3<Double> = ArchipelagoColorRole.stone.linear
        var out: [ParityCase] = []
        out.append(ParityCase(name: "island-rock-selected", partClass: .island, role: island, uvx: 0, beat: 0,
                              held: false, select: gain))
        out.append(ParityCase(name: "island-crown-selected", partClass: .island, role: island, uvx: 1, beat: 0,
                              held: false, select: gain))
        for beat in [0, 60] {
            out.append(ParityCase(name: "membrane-held-v0.0-b\(beat)-selected", partClass: .membrane, role: membrane,
                                  uvx: 0.5, beat: beat, held: true, select: gain))
        }
        out.append(ParityCase(name: "membrane-ghost-selected", partClass: .membrane, role: membrane, uvx: 0.5,
                              beat: 0, held: false, select: gain))
        out.append(ParityCase(name: "stone-selected", partClass: .stone, role: stone, uvx: 0, beat: 0, held: false,
                              select: gain))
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

    /// The `ha_shade` call of `parityCase` (the only place that spells the GLSL signature): class, role, n, v, the
    /// case's uv.x, s, beat and held flag, then the selection strength as the ninth argument `sel` (0.0 for the
    /// R03-G04-05 cases; R03-G04-06 agent E's signature `ha_shade(int cls, vec3 role, vec3 n, vec3 v, float uvx,
    /// float uvy, float b, float held, float sel)`).
    static func shadeCall(_ parityCase: ParityCase) -> String {
        "ha_shade(\(parityCase.partClass.rawValue), \(GLSLLiteral.vec3(parityCase.role)), n, v, "
            + "\(GLSLLiteral.float(parityCase.uvx)), s, \(GLSLLiteral.float(Double(parityCase.beat))), "
            + "\(parityCase.held ? "1.0" : "0.0"), \(GLSLLiteral.float(parityCase.select)))"
    }

    /// The parity fragment of `parityCase`: the shared header and shading function, then a main that derives the
    /// cell from `gl_FragCoord` and writes `ha_shade` of the class, role, the cell's normal, view and arc fraction,
    /// the case's uv.x, beat, held flag and selection.
    static func fragment(_ parityCase: ParityCase) -> String {
        let halfPi: String = GLSLLiteral.float(Double.pi / 2)
        let main: String = """
        uniform vec2 u_resolution;
        out vec4 color;
        void main() {
            vec2 cell = floor(gl_FragCoord.xy * \(GLSLLiteral.float(Double(grid))) / u_resolution);
            float a = \(halfPi) * cell.x / 63.0;
            float b = \(halfPi) * cell.y / 63.0;
            vec3 n = vec3(sin(a), 0.0, cos(a));
            vec3 v = vec3(0.0, sin(b), cos(b));
            float s = (cell.x + cell.y) / \(GLSLLiteral.float(uvyDivisor));
            vec3 o = \(shadeCall(parityCase));
            color = vec4(clamp(o, 0.0, 1.0), 1.0);
        }
        """
        return HarmonicArchipelagoShaders.header + "\n" + HarmonicArchipelagoShaders.shadingFunction + "\n" + main
    }

    /// The twin's sRGB-encoded colour of `parityCase` at cell (`cx`, `cy`), with the case's selection when `selected`.
    static func twin(_ parityCase: ParityCase, cx: Int, cy: Int, look: ArchipelagoLook,
                     selected: Bool = true) -> SIMD3<Double> {
        let s: Double = Double(cx + cy) / uvyDivisor
        return ArchipelagoShading.color(parityCase.partClass, role: parityCase.role, normal: normal(cx),
                                        toViewer: toViewer(cy), look: look, uvx: parityCase.uvx, uvy: s,
                                        beat: parityCase.beat, held: parityCase.held,
                                        select: selected ? parityCase.select : 0)
    }

    /// The expected bytes of every cell, row-major from cell row 0 (the bottom row, as `gl_FragCoord`).
    static func expectedTable(_ parityCase: ParityCase, look: ArchipelagoLook) -> [SIMD3<Int>] {
        var table: [SIMD3<Int>] = [SIMD3<Int>](repeating: .zero, count: grid * grid)
        for cy in 0..<grid {
            for cx in 0..<grid {
                let shaded: SIMD3<Double> = twin(parityCase, cx: cx, cy: cy, look: look)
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

    /// Draws the grid of every case of `list` on one host and compares each with its twin table; returns the number
    /// of grids compared and the part classes seen. The host is destroyed with no leaked GPU object.
    static func compareGrids(_ list: [ParityCase], look: ArchipelagoLook,
                             label: String) throws -> (grids: Int, classes: Set<Int>) {
        var host: RenderHost?
        var grids: Int = 0
        var seenClasses: Set<Int> = []
        do {
            for parityCase in list {
                let name: String = parityCase.name
                let scene: HarmonicArchipelagoLookParityScene = HarmonicArchipelagoLookParityScene(
                    fragment: fragment(parityCase), name: "ha-parity-\(name).frag", look: look,
                    partClass: parityCase.partClass)
                if let live = host {
                    live.replaceScene(scene)
                } else {
                    let created: RenderHost = try RenderHost(scene: scene)
                    created.view.frame = CGRect(x: 0, y: 0, width: grid, height: grid)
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
                let covered: Bool = size.width * size.height >= grid * grid
                    && pixels.count == size.width * size.height * 4
                #expect(covered, "\(name): \(size.width) × \(size.height) pixels, \(pixels.count) bytes")
                guard covered else { continue }
                let table: [SIMD3<Int>] = expectedTable(parityCase, look: look)
                let result: (worst: Int, cells: Int) = worstError(pixels, width: size.width, height: size.height,
                                                                  table: table)
                grids += 1
                seenClasses.insert(parityCase.partClass.rawValue)
                print("PROBE look-parity \(name) \(result.worst)")
                #expect(result.cells == grid * grid, "\(name): every cell is compared")
                #expect(result.worst <= toleranceBytes, "\(name): max error \(result.worst)/255")
            }
        } catch {
            host?.destroy()
            throw error
        }
        if let host {
            host.destroy()
            #expect(host.resources.stats.leaked == 0, "\(label): leaked GPU objects")
        }
        return (grids, seenClasses)
    }

    /// The cells of `parityCase` whose twin output differs from the same case without a selection.
    static func raisedCells(_ parityCase: ParityCase, look: ArchipelagoLook) -> Int {
        var raised: Int = 0
        for cy in 0..<grid {
            for cx in 0..<grid {
                let lit: SIMD3<Double> = twin(parityCase, cx: cx, cy: cy, look: look)
                let plain: SIMD3<Double> = twin(parityCase, cx: cx, cy: cy, look: look, selected: false)
                if lit != plain { raised += 1 }
            }
        }
        return raised
    }

    /// The mean linear lift of the twin's selection over the grid of `parityCase`: `ArchipelagoShading.linear` with
    /// the case's selection minus without it, averaged over every cell.
    static func meanLift(_ parityCase: ParityCase, look: ArchipelagoLook) -> SIMD3<Double> {
        var sum: SIMD3<Double> = .zero
        for cy in 0..<grid {
            let v: SIMD3<Double> = toViewer(cy)
            for cx in 0..<grid {
                let s: Double = Double(cx + cy) / uvyDivisor
                let on: SIMD3<Double> = ArchipelagoShading.linear(parityCase.partClass, role: parityCase.role,
                                                                  normal: normal(cx), toViewer: v, look: look,
                                                                  uvx: parityCase.uvx, uvy: s, beat: parityCase.beat,
                                                                  held: parityCase.held, select: parityCase.select)
                let off: SIMD3<Double> = ArchipelagoShading.linear(parityCase.partClass, role: parityCase.role,
                                                                   normal: normal(cx), toViewer: v, look: look,
                                                                   uvx: parityCase.uvx, uvy: s,
                                                                   beat: parityCase.beat, held: parityCase.held)
                sum += on - off
            }
        }
        return sum / Double(grid * grid)
    }

    /// The HSV hue in degrees of `c`, or nil for a grey.
    static func hue(_ c: SIMD3<Double>) -> Double? {
        let high: Double = max(c.x, max(c.y, c.z))
        let low: Double = min(c.x, min(c.y, c.z))
        let d: Double = high - low
        guard d > 1e-9 else { return nil }
        var h: Double
        if high == c.x {
            h = (c.y - c.z) / d
        } else if high == c.y {
            h = 2 + (c.z - c.x) / d
        } else {
            h = 4 + (c.x - c.y) / d
        }
        h *= 60
        if h < 0 { h += 360 }
        return h
    }

    /// The circular distance of two hues, degrees.
    static func hueDistance(_ a: Double, _ b: Double) -> Double {
        let d: Double = abs(a - b).truncatingRemainder(dividingBy: 360)
        return min(d, 360 - d)
    }

    // MARK: - T-R03G0405-013

    @Test func shadingMatchesTheTwinOnEveryCell() throws {
        let look: ArchipelagoLook = try ArchipelagoLookTable.standard.look(tier: 0)
        for parityCase in Self.cases {
            #expect(parityCase.select == 0, "\(parityCase.name): the R03-G04-05 cases carry no selection")
        }
        let result: (grids: Int, classes: Set<Int>) = try Self.compareGrids(Self.cases, look: look,
                                                                             label: "parity grids")
        #expect(result.grids == Self.cases.count, "\(result.grids) parity grids compared, not \(Self.cases.count)")
        #expect(result.classes == [0, 1, 2, 3], "every part class has a grid: \(result.classes.sorted())")
    }

    // MARK: - T-R03G0406-022 selection parity (SC-R03G0406-007)

    @Test func selectionMatchesTheTwinOnEveryCell() throws {
        let gain: Double = ArchipelagoInputSettings.standard.highlightGain
        #expect(gain == 0.5, "the standard highlight gain is 0.5: \(gain)")
        let uniform: String = Self.selectUniform
        #expect(HarmonicArchipelagoShaders.shadingFunction.contains("uniform float \(uniform);"),
                "the shading function declares \(uniform)")
        for partClass in [ArchipelagoPartClass.island, ArchipelagoPartClass.membrane, ArchipelagoPartClass.stone] {
            #expect(HarmonicArchipelagoShaders.fragment(partClass: partClass).contains(uniform),
                    "the \(partClass) program passes \(uniform)")
        }
        let look: ArchipelagoLook = try ArchipelagoLookTable.standard.look(tier: 0)
        for parityCase in Self.selectionCases {
            let raised: Int = Self.raisedCells(parityCase, look: look)
            print("PROBE look-parity-raised \(parityCase.name) \(raised)")
            #expect(raised > 0, "\(parityCase.name): the twin's selection changes some cells")
        }
        let result: (grids: Int, classes: Set<Int>) = try Self.compareGrids(Self.selectionCases, look: look,
                                                                             label: "selection grids")
        #expect(result.grids == Self.selectionCases.count,
                "\(result.grids) selection grids compared, not \(Self.selectionCases.count)")
        let classes: [Int] = result.classes.sorted()
        #expect(result.classes == [0, 1, 2], "island, membrane and stone have selected grids: \(classes)")
    }

    @Test func selectionLiftKeepsTheRoleHue() throws {
        let look: ArchipelagoLook = try ArchipelagoLookTable.standard.look(tier: 0)
        for parityCase in Self.selectionCases {
            let lift: SIMD3<Double> = Self.meanLift(parityCase, look: look)
            let measured: Double? = Self.hue(lift)
            let wanted: Double? = Self.hue(parityCase.role)
            var distance: Double = 360
            if let measured, let wanted { distance = Self.hueDistance(measured, wanted) }
            print("PROBE look-selection-hue \(parityCase.name) \(String(format: "%.2f", distance))")
            #expect(measured != nil && wanted != nil, "\(parityCase.name): the lift \(lift) has a hue")
            #expect(distance <= Self.hueTolerance, "\(parityCase.name): the lift is \(distance)° from the role hue")
        }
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
