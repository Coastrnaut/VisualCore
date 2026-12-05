// ColorAlchemySpiresLookParityTests — feature R03-G05-05 T-R03G0505-014 (agent F) (FR-R03G0505-001, 002, 003, 005,
// 006, 007; SC-R03G0505-001, SC-R03G0505-004, SC-R03G0505-007; US1; research D3; contracts/look.md). The GLSL
// shading functions of `ColorAlchemySpiresShaders.shadingFunction` equal their CPU twins within 2/255 per channel:
//   - `cas_shade` equals `SpireShading.color` on a 64 × 64 grid per case at the tier-0 look: the stone; the glass of
//     kinds with turns 1, 4, 7 and 11; the tip; the rock; the beam held and dim at hues 0, 3, 6 and 9 and beats 0 and
//     120; the emitter and the receiver, each held and dim. Cell (x, y): normal angle a = π/2 · x/63, view angle
//     b = π/2 · y/63, n = (sin a, 0, cos a), v = (0, sin b, cos b), arc fraction s = (x + y) ÷ 126 (0 … 1, so the
//     travelling pulse of a held beam passes four pulse lengths of 0.25); the shader derives the cell from
//     `gl_FragCoord` exactly like the CPU loop.
//   - `cas_backdrop` equals `SpireShading.backdropColor` on the same grid with q = 1.5 · s (0 … 1.5, past the
//     gradient's radius 1, so the clamp is exercised).
//   Every cell is compared; each grid prints `PROBE look-parity <case> <maxError>`. One host draws every grid (each
//   scene replaces the previous one) and is destroyed with 0 leaked GPU objects.
//   - the look-table digest is 64 lowercase hex digits, stable across reads, printed as `PROBE look-digest <hex>` (the
//     lead pins it, T-R03G0505-022; look-27 and look-26 must print the same value).
// `FullScreenShaderScene` binds only float `u_<name>` parameters, and the look uniforms are vec3, so the grid is drawn
// by a small full-screen scene of this file that compiles the same way (`FullScreenShaderScene.vertexSource`, the
// VisualCore include library) and binds the look with `ColorAlchemySpiresShaders.setLookUniforms` (the pattern of
// Harmonic Archipelago's parity test). The class, hue, beat and held flag are literals of the test fragment, so the
// per-draw uniforms of the lit drawing are not needed here. Explicit types, plain loops.
#if os(iOS)
import CVisualCoreGL
import ColorAlchemySpiresScene
import Foundation
import Testing
import UIKit
import VisualCoreMath
import VisualCoreRendering
import VisualCoreShaderSource
@testable import ColorAlchemySpiresExperience

/// A full-screen pass of one fragment with the look uniforms and `u_resolution` bound (test only).
@MainActor final class ColorAlchemySpiresLookParityScene: RenderScene {
    let fragment: String
    let name: String
    let look: SpireLook
    private(set) var errorMessage: String?
    private var program: ShaderProgram?
    private var size: SIMD2<Float> = SIMD2<Float>(1, 1)

    init(fragment: String, name: String, look: SpireLook) {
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
        ColorAlchemySpiresShaders.setLookUniforms(program, look: look)
        vcglDrawArrays(GLenum(GL_TRIANGLES), 0, 3)
    }

    func teardown(_ context: RenderContext) {
        if let program { context.resources.release(program) }
        program = nil
    }
}

@Suite(.serialized) @MainActor struct ColorAlchemySpiresLookParityTests {
    /// Cells per side.
    static let grid: Int = 64
    /// The largest allowed difference between a GPU byte and round(twin × 255).
    static let toleranceBytes: Int = 2
    /// The arc fraction of cell (x, y) is (x + y) ÷ `arcDivisor` (0 … 1).
    static let arcDivisor: Double = 126
    /// The backdrop's q of cell (x, y) is `backdropReach` × the arc fraction (0 … 1.5).
    static let backdropReach: Double = 1.5
    /// The raw value of the backdrop "class" in the seen-class set (one past the seven part classes).
    static let backdropSlot: Int = 7

    /// One parity case: a printed name, the part class (nil for the backdrop), the hue step (the glass kind's turn,
    /// the beam segment's, the emitter's source or the receiver's target), the beat and the held flag.
    struct ParityCase: Sendable {
        let name: String
        let partClass: SpirePartClass?
        let hue: Int
        let beat: Int
        let held: Bool
    }

    /// The 28 grids (see the file header).
    static let cases: [ParityCase] = {
        var out: [ParityCase] = []
        out.append(ParityCase(name: "stone", partClass: .stone, hue: 0, beat: 0, held: true))
        for turn in [1, 4, 7, 11] {
            out.append(ParityCase(name: "glass-h\(turn)", partClass: .glass, hue: turn, beat: 0, held: true))
        }
        out.append(ParityCase(name: "tip", partClass: .tip, hue: 0, beat: 0, held: true))
        out.append(ParityCase(name: "rock", partClass: .rock, hue: 0, beat: 0, held: true))
        for held in [true, false] {
            for hue in [0, 3, 6, 9] {
                for beat in [0, 120] {
                    let state: String = held ? "held" : "dim"
                    out.append(ParityCase(name: "beam-\(state)-h\(hue)-b\(beat)", partClass: .beam, hue: hue,
                                          beat: beat, held: held))
                }
            }
        }
        out.append(ParityCase(name: "emitter-held", partClass: .emitter, hue: 2, beat: 0, held: true))
        out.append(ParityCase(name: "emitter-dim", partClass: .emitter, hue: 5, beat: 0, held: false))
        out.append(ParityCase(name: "receiver-held", partClass: .receiver, hue: 8, beat: 120, held: true))
        out.append(ParityCase(name: "receiver-dim", partClass: .receiver, hue: 11, beat: 0, held: false))
        out.append(ParityCase(name: "backdrop", partClass: nil, hue: 0, beat: 0, held: true))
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

    /// The parity fragment of `parityCase`: the shared header and shading function, then a main that derives the
    /// cell from `gl_FragCoord` and writes `cas_shade` of the class, the cell's normal, view and arc fraction and the
    /// case's hue, beat and held flag, or `cas_backdrop` of the cell's q.
    static func fragment(_ parityCase: ParityCase) -> String {
        let halfPi: String = GLSLLiteral.float(Double.pi / 2)
        let call: String
        if let partClass = parityCase.partClass {
            call = "cas_shade(\(partClass.rawValue), n, v, \(GLSLLiteral.float(Double(parityCase.hue))), s, "
                + "\(GLSLLiteral.float(Double(parityCase.beat))), \(parityCase.held ? "1.0" : "0.0"))"
        } else {
            call = "cas_backdrop(\(GLSLLiteral.float(backdropReach)) * s)"
        }
        let main: String = """
        uniform vec2 u_resolution;
        out vec4 color;
        void main() {
            vec2 cell = floor(gl_FragCoord.xy * \(GLSLLiteral.float(Double(grid))) / u_resolution);
            float a = \(halfPi) * cell.x / 63.0;
            float b = \(halfPi) * cell.y / 63.0;
            vec3 n = vec3(sin(a), 0.0, cos(a));
            vec3 v = vec3(0.0, sin(b), cos(b));
            float s = (cell.x + cell.y) / \(GLSLLiteral.float(arcDivisor));
            vec3 o = \(call);
            color = vec4(clamp(o, 0.0, 1.0), 1.0);
        }
        """
        return ColorAlchemySpiresShaders.header + "\n" + ColorAlchemySpiresShaders.shadingFunction + "\n" + main
    }

    /// The expected bytes of every cell, row-major from cell row 0 (the bottom row, as `gl_FragCoord`).
    static func expectedTable(_ parityCase: ParityCase, look: SpireLook) -> [SIMD3<Int>] {
        var table: [SIMD3<Int>] = [SIMD3<Int>](repeating: .zero, count: grid * grid)
        for cy in 0..<grid {
            let v: SIMD3<Double> = toViewer(cy)
            for cx in 0..<grid {
                let s: Double = Double(cx + cy) / arcDivisor
                let shaded: SIMD3<Double>
                if let partClass = parityCase.partClass {
                    shaded = SpireShading.color(partClass, normal: normal(cx), toViewer: v, look: look,
                                                hue: parityCase.hue, arc: s, beat: parityCase.beat,
                                                held: parityCase.held)
                } else {
                    shaded = SpireShading.backdropColor(q: backdropReach * s, look: look)
                }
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

    // MARK: - T-R03G0505-014

    @Test func shadingMatchesTheTwinOnEveryCell() throws {
        let look: SpireLook = try SpireLookTable.standard.look(tier: 0)
        var host: RenderHost?
        var grids: Int = 0
        var seenClasses: Set<Int> = []
        do {
            for parityCase in Self.cases {
                let name: String = parityCase.name
                let scene: ColorAlchemySpiresLookParityScene = ColorAlchemySpiresLookParityScene(
                    fragment: Self.fragment(parityCase), name: "cas-parity-\(name).frag", look: look)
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
                seenClasses.insert(parityCase.partClass?.rawValue ?? Self.backdropSlot)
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
        var everyClass: Set<Int> = [Self.backdropSlot]
        for partClass in SpirePartClass.allCases { everyClass.insert(partClass.rawValue) }
        #expect(seenClasses == everyClass, "every class and the backdrop have a grid: \(seenClasses.sorted())")
    }

    @Test func lookDigestIsPrinted() {
        let digest: String = SpireLookTable.standard.digest
        print("PROBE look-digest \(digest)")
        let hex: Set<Character> = Set("0123456789abcdef")
        var allHex: Bool = true
        for character in digest where !hex.contains(character) { allHex = false }
        #expect(digest.count == 64 && allHex, "the digest is 64 lowercase hex digits: \(digest)")
        #expect(SpireLookTable.standard.digest == digest, "the digest is stable across reads")
        #expect(SpireLookTable.standard.tiers.count == 4, "the standard table has 4 tiers")
    }
}
#endif
